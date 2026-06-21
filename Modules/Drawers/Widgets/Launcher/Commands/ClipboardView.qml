pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core

/**
 * Clipboard history viewer integrated with the launcher.
 *
 * External dependencies:
 * - cliphist: Wayland clipboard manager (stores history, decodes entries)
 * - wl-copy: Part of wl-clipboard, writes content to clipboard
 *
 * Keyboard shortcuts:
 * - Up/Down: Navigate through clipboard entries
 * - Enter: Copy selected entry to clipboard and close
 * - Right: Delete selected entry
 * - Escape: Return to apps mode
 *
 * External commands used:
 * - cliphist list: List all clipboard entries
 * - cliphist decode <id> | wl-copy [-t mime]: Decode and copy an entry to clipboard
 * - cliphist delete: Remove a specific entry from history
 * - cliphist wipe: Clear all clipboard history
 *
 * Images are decoded to /tmp/matushell/cliphist-image/* files and cleaned up when the launcher
 * is destroyed (see LauncherContent.Component.onDestruction).
 */
Item {
    id: root

    property string filterText: ""
    // Bound from LauncherContent.commandLoader.onLoaded — suppresses height
    // animation during launcher open. See docs/ui/motion-and-shapes.md section 5.6
    property bool animateHeight: true
    // Set from LauncherContent.commandLoader.onLoaded — reference to the persistent
    // LauncherContent instance, used to read/write the shared image cache maps so
    // decoded file paths survive view recycling (commandLoader unload/reload).
    property var launcherContent: null
    property int maxVisibleItems: 8
    property list<var> _entries: []
    property list<var> _filteredEntries: []

    // Accessors that transparently read from the shared cache when available,
    // falling back to local maps if launcherContent is not yet wired.
    readonly property var _decodedImages: launcherContent ? launcherContent.decodedImages : _localDecodedImages
    property var _queuedImages: ({})
    property var _localDecodedImages: ({})
    // ponytail: populated by lsTmpProc at load; lets queueAll skip re-decoding already-present /tmp files
    property var _existingTmpFiles: ({})

    signal closeRequested()

    // Write helpers — route writes to the shared LauncherContent cache when
    // available, otherwise fall back to local maps for standalone usage.
    function _markQueued(id) {
        var q = Object.assign({}, _queuedImages)
        q[id] = true
        _queuedImages = q
    }

    function _markDecoded(id, ext) {
        if (launcherContent) {
            var d = Object.assign({}, launcherContent.decodedImages)
            d[id] = ext
            launcherContent.decodedImages = d
        } else {
            var d2 = Object.assign({}, _localDecodedImages)
            d2[id] = ext
            _localDecodedImages = d2
        }
    }

    function refresh() {
        fetchProc.running = true
    }

    function selectUp() {
        if (clipList.count > 0) {
            clipList.decrementCurrentIndex()
            clipList.positionViewAtIndex(clipList.currentIndex, ListView.Contain)
        }
    }

    function selectDown() {
        if (clipList.count > 0) {
            clipList.incrementCurrentIndex()
            clipList.positionViewAtIndex(clipList.currentIndex, ListView.Contain)
        }
    }

    function activateCurrent() {
        if (clipList.currentIndex >= 0 && clipList.currentIndex < clipList.count) {
            var entry = _filteredEntries[clipList.currentIndex]
            if (!entry)
                return ;

            if (entry.isImage) {
                var type = entry.imageType || "image/png"
                actionProc.command = ["sh", "-c", "cliphist decode " + entry.id + " | wl-copy -t " + type]
            } else {
                actionProc.command = ["sh", "-c", "cliphist decode " + entry.id + " | wl-copy"]
            }
            actionProc.running = true
            MatusLogger.log("Clip", "Copied entry " + entry.id)
            closeRequested()
        }
    }

    function deleteCurrent() {
        if (clipList.currentIndex >= 0 && clipList.currentIndex < clipList.count) {
            var entry = _filteredEntries[clipList.currentIndex]
            if (entry)
                _deleteEntry(entry.id)
        }
    }

    function clearAll() {
        actionProc.command = ["cliphist", "wipe"]
        actionProc._pendingAction = "wipe"
        actionProc.running = true
        imageDecodeProc._queue = []
        Quickshell.execDetached(["sh", "-c", "rm -f /tmp/matushell/cliphist-image/*"])
        // Reset image caches so re-populated entries aren't falsely skipped.
        if (launcherContent) {
            launcherContent.decodedImages = {}
        } else {
            _localDecodedImages = {}
        }
        _queuedImages = {}
        _existingTmpFiles = {}
        MatusLogger.log("Clip", "Cleared all entries — image cache reset")
    }

    function _deleteEntry(id) {
        actionProc.command = ["sh", "-c", "cliphist list | awk -F'\\t' '$1==\"" + id + "\"' | cliphist delete"]
        actionProc._pendingAction = "delete"
        actionProc.running = true
        Quickshell.execDetached(["sh", "-c", "rm -f /tmp/matushell/cliphist-image/" + id + ".*"])
        MatusLogger.log("Clip", "Deleted entry " + id)
    }

    function _updateFilteredEntries() {
        var query = filterText.toLowerCase().trim()
        if (query.length === 0) {
            _filteredEntries = _entries.slice() // ponytail: no need to slice to 50, QML ListView lazily instantiates items
        } else {
            var results = []
            for (var i = 0; i < _entries.length; i++) {
                var e = _entries[i]
                if (e.isImage)
                    continue
                if (e.content.toLowerCase().indexOf(query) !== -1) {
                    results.push(e)
                    if (results.length >= 50) break
                }
            }
            _filteredEntries = results
        }
        clipList.currentIndex = _filteredEntries.length > 0 ? 0 : -1
        clipList.positionViewAtIndex(0, ListView.Beginning)
    }

    function _extForMime(mime) {
        if (!mime)
            return "png"
        if (mime.indexOf("jpeg") !== -1)
            return "jpg"
        if (mime.indexOf("webp") !== -1)
            return "webp"
        if (mime.indexOf("gif") !== -1)
            return "gif"
        return "png"
    }

    onFilterTextChanged: searchDebounceTimer.restart()
    Component.onCompleted: lsTmpProc.running = true

    Timer {
        id: searchDebounceTimer

        interval: 60
        onTriggered: root._updateFilteredEntries()
    }

    implicitHeight: {
        if (_filteredEntries.length === 0) {
            return headerRow.height + Theming.spacingMd + emptyText.height
        }
        return headerRow.height + Theming.spacingMd + clipListRect.height
    }

    // Fetches clipboard history from cliphist list.
    Process {
        id: fetchProc

        command: ["cliphist", "list"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                var lines = text.split('\n').filter(function(line) {
                    return line.trim() !== ""
                })
                var parsed = []
                for (var i = 0; i < lines.length; i++) {
                    var tabIdx = lines[i].indexOf('\t')
                    if (tabIdx === -1)
                        continue

                    var id = parseInt(lines[i].substring(0, tabIdx), 10)
                    var content = lines[i].substring(tabIdx + 1)
                    var isImage = content.indexOf('%%binary:') === 0 || /\[\[.*binary data.*\d+x\d+.*\]\]/.test(content)
                    var imageType = ""
                    var dimensions = ""
                    if (isImage) {
                        if (content.indexOf('%%binary:') === 0) {
                            var meta = content.substring(9).split(':')
                            if (meta.length >= 2) {
                                dimensions = meta[0] || ""
                                imageType = meta[1] || ""
                            }
                        } else {
                            var dimMatch = content.match(/(\d+)x(\d+)/)
                            if (dimMatch)
                                dimensions = dimMatch[0]

                            var typeMatch = content.match(/\b(png|jpg|jpeg|gif|webp)\b/i)
                            if (typeMatch)
                                imageType = "image/" + typeMatch[1].toLowerCase()
                            else
                                imageType = "image/png"
                        }
                    }
                    parsed.push({
                        "id": id,
                        "content": isImage ? "" : content,
                        "isImage": isImage,
                        "imageType": imageType,
                        "dimensions": dimensions
                    })
                }
                root._entries = parsed
                root._updateFilteredEntries()
                imageDecodeProc.queueAll(parsed)
                MatusLogger.log("Clip", "Loaded " + parsed.length + " entries")
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    MatusLogger.error("Clip", "cliphist list failed: " + text.trim())
            }
        }

        onExited: function(exitCode) {
            if (exitCode !== 0)
                MatusLogger.error("Clip", "cliphist list exited with code " + exitCode)
        }
    }

    // Action process — copies, deletes, or wipes clipboard entries via cliphist.
    Process {
        id: actionProc

        property string _pendingAction: ""

        running: false

        onExited: function(exitCode) {
            if (exitCode !== 0) {
                MatusLogger.error("Clip", "Action failed with code " + exitCode)
            }
            if (_pendingAction === "delete" || _pendingAction === "wipe") {
                _pendingAction = ""
                fetchProc.running = true
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    MatusLogger.error("Clip", "Action stderr: " + text.trim())
            }
        }
    }

    // Lazy image decoder — decodes visible image entries to /tmp on demand.
    Process {
        id: imageDecodeProc

        property var _queue: []

        function _startNext() {
            var e = _queue[0]
            command = ["sh", "-c", "cliphist decode " + e.id + " > /tmp/matushell/cliphist-image/" + e.id + "." + e.ext + " || rm -f /tmp/matushell/cliphist-image/" + e.id + "." + e.ext]
            running = true
        }

        function queueAll(entries) {
            var firstIdx = Math.floor(clipList.contentY / Theming.rowHeightTall)
            var lastIdx = Math.ceil((clipList.contentY + clipList.height) / Theming.rowHeightTall) + 2
            for (var i = 0; i < entries.length; i++) {
                if (!entries[i].isImage)
                    continue
                if (i < firstIdx || i > lastIdx)
                    continue
                if (root._decodedImages[entries[i].id] !== undefined || root._queuedImages[entries[i].id])
                    continue
                var ext = root._extForMime(entries[i].imageType)
                // If the file was decoded in a previous shell session, mark it decoded now — no re-decode needed.
                if (root._existingTmpFiles[entries[i].id] !== undefined) {
                    root._markDecoded(entries[i].id, root._existingTmpFiles[entries[i].id])
                    continue
                }
                _queue.push({
                    "id": entries[i].id,
                    "ext": ext
                })
                root._markQueued(entries[i].id)
            }
            if (!running && _queue.length > 0)
                _startNext()
        }

        running: false

        onExited: function(exitCode) {
            if (exitCode === 0 && _queue.length > 0) {
                var item = _queue[0]
                root._markDecoded(item.id, item.ext)
            } else if (exitCode !== 0 && _queue.length > 0) {
                MatusLogger.error("Clip", "Decode failed for entry " + _queue[0].id + " with code " + exitCode)
            }
            if (_queue.length > 0)
                _queue.shift()
            if (_queue.length > 0)
                _startNext()
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    MatusLogger.error("Clip", "Decode stderr: " + text.trim())
            }
        }
    }

    // Scans existing /tmp/matushell/cliphist-image/* files at load so images copied before
    // this shell session are marked decoded immediately — no re-decode needed.
    Process {
        id: lsTmpProc

        command: ["sh", "-c", "mkdir -p /tmp/matushell/cliphist-image && ls /tmp/matushell/cliphist-image/ 2>/dev/null"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                var map = {}
                var lines = text.split('\n')
                for (var i = 0; i < lines.length; i++) {
                    var m = lines[i].match(/^(\d+)\.(\w+)$/)
                    if (m)
                        map[parseInt(m[1], 10)] = m[2]
                }
                root._existingTmpFiles = map
                MatusLogger.log("Clip", "Found " + Object.keys(map).length + " pre-decoded images in /tmp")
            }
        }
    }

    // Header row — title and clear-all action.
    RowLayout {
        id: headerRow

        anchors.left: parent.left
        anchors.right: parent.right
        height: Theming.fontSizeLarger + Theming.spacingMd
        spacing: Theming.spacingMd

        Text {
            text: "Clipboard"
            color: Theming.surfaceOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeLarger
            font.weight: Theming.fontWeightMedium
            Layout.alignment: Qt.AlignVCenter
        }

        Item {
            Layout.fillWidth: true
        }

        // Clear All button — wipes entire clipboard history (destructive).
        Text {
            id: clearAllBtn

            text: "Clear All"
            color: Theming.withAlpha(Theming.error, Theming.opacitySecondary)
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSmallie
            Layout.alignment: Qt.AlignVCenter

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.clearAll()
                onEntered: clearAllBtn.color = Theming.error
                onExited: clearAllBtn.color = Theming.withAlpha(Theming.error, Theming.opacitySecondary)
            }
        }
    }

    // Clipboard list container — clips the ListView of entries.
    Rectangle {
        id: clipListRect

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: headerRow.bottom
        anchors.topMargin: Theming.spacingMd
        height: _filteredEntries.length > 0 ? Math.min(maxVisibleItems * Theming.rowHeightTall, clipList.contentHeight) : 0
        visible: height > 0
        radius: Theming.radius
        color: "transparent"
        clip: true

        Behavior on height {
            enabled: root.animateHeight

            NumberAnimation {
                duration: Theming.motionDurationDefaultSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
            }
        }

        // Scrollable list of clipboard entries.
        ListView {
            id: clipList

            anchors.fill: parent
            model: _filteredEntries
            currentIndex: -1
            clip: true
            spacing: 0
            highlightMoveDuration: Theming.plainDurationShort2
            highlightMoveVelocity: -1

            onContentYChanged: imageDecodeProc.queueAll(_filteredEntries)
            onHeightChanged: imageDecodeProc.queueAll(_filteredEntries)

            // Single clipboard entry row — icon/image, text, delete button.
            delegate: Item {
                id: clipDelegate

                required property int index
                required property var modelData

                readonly property bool _hasImage: root._decodedImages[modelData.id] !== undefined
                readonly property string _imageExt: root._decodedImages[modelData.id] || "png"

                width: ListView.view.width
                height: modelData.isImage && clipDelegate._hasImage ? Theming.rowHeightTall * 3 : Theming.rowHeightTall

                // Selection / hover background tint.
                Rectangle {
                    id: clipBg

                    anchors.fill: parent
                    anchors.margins: 1
                    radius: Theming.radiusSm
                    color: {
                        if (clipMouseArea.pressed)
                            return Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress)

                        if (clipDelegate.index === clipList.currentIndex)
                            return Theming.withAlpha(Theming.primary, Theming.opacityHover)

                        if (clipMouseArea.containsMouse)
                            return Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover)

                        return "transparent"
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Theming.plainDurationShort2
                        }
                    }
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theming.spacingMd
                    anchors.rightMargin: Theming.spacingMd + deleteBtn.width + Theming.spacingMd
                    spacing: Theming.spacingMd

                    Text {
                        text: clipDelegate.modelData.isImage ? "image" : "content_paste"
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        font.family: Theming.fontFamilyIcon
                        font.pixelSize: Theming.iconSizeLg
                        visible: !(clipDelegate.modelData.isImage && clipDelegate._hasImage)
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Image {
                        visible: clipDelegate.modelData.isImage && clipDelegate._hasImage
                        source: visible ? "file:///tmp/matushell/cliphist-image/" + clipDelegate.modelData.id + "." + clipDelegate._imageExt : ""
                        fillMode: Image.PreserveAspectFit
                        Layout.fillWidth: true
                        Layout.preferredHeight: visible ? parent.height - Theming.spacingMd * 2 : 0
                        Layout.alignment: Qt.AlignVCenter

                        Rectangle {
                            anchors.fill: parent
                            color: Theming.surfaceContainerHighest
                            radius: Theming.radiusSm
                            visible: parent.status === Image.Loading
                        }
                    }

                    Text {
                        text: {
                            if (clipDelegate.modelData.isImage) {
                                if (clipDelegate._hasImage)
                                    return ""

                                return "Image" + (clipDelegate.modelData.dimensions ? " (" + clipDelegate.modelData.dimensions + ")" : "")
                            }
                            return clipDelegate.modelData.content
                        }
                        visible: text.length > 0
                        color: clipDelegate.modelData.isImage ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint) : Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        elide: Text.ElideRight
                        wrapMode: Text.Wrap
                        maximumLineCount: 2
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                    }
                }

                MouseArea {
                    id: clipMouseArea

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: {
                        clipList.currentIndex = clipDelegate.index
                        root.activateCurrent()
                    }
                    onEntered: clipList.currentIndex = clipDelegate.index
                }

                // Per-entry delete button — removes a single entry from history.
                Rectangle {
                    id: deleteBtn

                    anchors.right: parent.right
                    anchors.rightMargin: Theming.spacingMd
                    anchors.verticalCenter: parent.verticalCenter
                    width: Theming.iconSizeXl
                    height: width
                    radius: Theming.radiusSm
                    color: deleteMouse.containsMouse ? Theming.withAlpha(Theming.error, Theming.opacityHover) : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "delete"
                        color: deleteMouse.containsMouse ? Theming.error : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        font.family: Theming.fontFamilyIcon
                        font.pixelSize: Theming.iconSize

                        Behavior on color {
                            ColorAnimation {
                                duration: Theming.plainDurationShort2
                            }
                        }
                    }

                    MouseArea {
                        id: deleteMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root._deleteEntry(clipDelegate.modelData.id)
                        onEntered: clipList.currentIndex = clipDelegate.index
                    }
                }
            }
        }
    }

    // Empty state label — shown when no history or no search matches.
    Text {
        id: emptyText

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: headerRow.bottom
        anchors.topMargin: Theming.spacingMd
        height: Theming.rowHeightTall
        visible: _filteredEntries.length === 0
        text: _entries.length === 0 ? "No clipboard history" : "No matches found"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeLarger
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
