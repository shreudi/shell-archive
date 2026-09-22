pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Drawers.Widgets.Launcher.Components

// Clipboard history viewer integrated with the launcher.
//
// External commands used:
// - cliphist list: list all clipboard entries
// - cliphist decode <id> | wl-copy [-t mime]: decode and copy an entry
// - cliphist delete: remove a specific entry from history
// - cliphist wipe: clear all clipboard history
//
// Images are decoded to /tmp/matushell/cliphist-image/* files and cleaned up
// when the launcher is destroyed (see LauncherContent.Component.onDestruction).
//
// Keyboard: Up/Down navigate, Enter copies and closes, Right deletes,
// Escape returns to apps mode.
Item {
    id: root

    // --- Public API ---
    property string filterText: ""
    // Set from LauncherContent.commandLoader.onLoaded — reference to the
    // persistent LauncherContent instance, used to read/write the shared image
    // cache maps so decoded file paths survive view recycling.
    property var launcherContent: null
    property int maxVisibleItems: 8

    signal closeRequested

    // --- Local State ---
    property point lastCursorPos: Qt.point(-1, -1)
    property var entries: []
    property var filteredEntries: []
    // Reads transparently from the shared cache when available, falling back
    // to local maps if launcherContent is not yet wired.
    readonly property var decodedImages: launcherContent ? launcherContent.decodedImages : localDecodedImages
    property var queuedImages: ({})
    property var localDecodedImages: ({})
    // ponytail: populated by lsTmpProc at load; lets queueAll skip re-decoding already-present /tmp files
    property var existingTmpFiles: ({})

    // --- Entry Actions ---
    function activateCurrent() {
        if (clipList.currentIndex >= 0 && clipList.currentIndex < clipList.count) {
            const entry = filteredEntries[clipList.currentIndex];
            if (!entry)
                return;

            if (entry.isImage) {
                const type = entry.imageType || "image/png";
                actionProc.command = ["sh", "-c", "cliphist decode " + entry.id + " | wl-copy -t " + type];
            } else {
                actionProc.command = ["sh", "-c", "cliphist decode " + entry.id + " | wl-copy"];
            }
            actionProc.running = true;
            MatusLogger.log("Clip", "Copied entry " + entry.id);
            closeRequested();
        }
    }

    function deleteCurrent() {
        if (clipList.currentIndex >= 0 && clipList.currentIndex < clipList.count) {
            const entry = filteredEntries[clipList.currentIndex];
            if (entry)
                deleteEntry(entry.id);
        }
    }

    function clearAll() {
        actionProc.command = ["cliphist", "wipe"];
        actionProc.pendingAction = "wipe";
        actionProc.running = true;
        imageDecodeProc.queue = [];
        Quickshell.execDetached(["sh", "-c", "rm -f /tmp/matushell/cliphist-image/*"]);
        // Reset image caches so re-populated entries aren't falsely skipped.
        if (launcherContent) {
            launcherContent.decodedImages = {};
        } else {
            localDecodedImages = {};
        }
        queuedImages = {};
        existingTmpFiles = {};
        MatusLogger.log("Clip", "Cleared all entries — image cache reset");
    }

    function deleteEntry(id) {
        actionProc.command = ["sh", "-c", "cliphist list | awk -F'\\t' '$1==\"" + id + "\"' | cliphist delete"];
        actionProc.pendingAction = "delete";
        actionProc.running = true;
        Quickshell.execDetached(["sh", "-c", "rm -f /tmp/matushell/cliphist-image/" + id + ".*"]);
        MatusLogger.log("Clip", "Deleted entry " + id);
    }

    // --- Selection & Search ---
    function selectUp() {
        if (clipList.count > 0) {
            clipList.decrementCurrentIndex();
            clipList.positionViewAtIndex(clipList.currentIndex, ListView.Contain);
        }
    }

    function selectDown() {
        if (clipList.count > 0) {
            clipList.incrementCurrentIndex();
            clipList.positionViewAtIndex(clipList.currentIndex, ListView.Contain);
        }
    }

    function updateFilteredEntries() {
        const query = filterText.toLowerCase().trim();
        if (query.length === 0) {
            filteredEntries = entries.slice(); // ponytail: no need to slice to 50, QML ListView lazily instantiates items
        } else {
            const results = [];
            for (let i = 0; i < entries.length; i++) {
                if (entries[i].isImage)
                    continue;
                if (entries[i].content.toLowerCase().indexOf(query) !== -1) {
                    results.push(entries[i]);
                    if (results.length >= 50)
                        break;
                }
            }
            filteredEntries = results;
        }
        clipList.currentIndex = filteredEntries.length > 0 ? 0 : -1;
        clipList.positionViewAtIndex(0, ListView.Beginning);
    }

    function extForMime(mime) {
        if (!mime)
            return "png";
        if (mime.indexOf("jpeg") !== -1)
            return "jpg";
        if (mime.indexOf("webp") !== -1)
            return "webp";
        if (mime.indexOf("gif") !== -1)
            return "gif";
        return "png";
    }

    // --- Cache Write Helpers ---
    // Route writes to the shared LauncherContent cache when available,
    // otherwise fall back to local maps for standalone usage.
    function markQueued(id) {
        const q = Object.assign({}, queuedImages);
        q[id] = true;
        queuedImages = q;
    }

    function markDecoded(id, ext) {
        if (launcherContent) {
            const d = Object.assign({}, launcherContent.decodedImages);
            d[id] = ext;
            launcherContent.decodedImages = d;
        } else {
            const d2 = Object.assign({}, localDecodedImages);
            d2[id] = ext;
            localDecodedImages = d2;
        }
    }

    function refresh() {
        fetchProc.running = true;
    }

    onFilterTextChanged: searchDebounceTimer.restart()
    Component.onCompleted: lsTmpProc.running = true

    implicitHeight: {
        if (filteredEntries.length === 0)
            return headerRow.height + Theming.spacingMd + emptyText.height;
        return headerRow.height + Theming.spacingMd + clipList.height;
    }

    // Debounces keystrokes before re-filtering.
    Timer {
        id: searchDebounceTimer

        interval: 60
        onTriggered: root.updateFilteredEntries()
    }

    // Fetches clipboard history from cliphist list.
    Process {
        id: fetchProc

        command: ["cliphist", "list"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split('\n').filter(function (line) {
                    return line.trim() !== "";
                });
                const parsed = [];
                for (let i = 0; i < lines.length; i++) {
                    const tabIdx = lines[i].indexOf('\t');
                    if (tabIdx === -1)
                        continue;
                    const id = parseInt(lines[i].substring(0, tabIdx), 10);
                    const content = lines[i].substring(tabIdx + 1);
                    const isImage = content.indexOf('%%binary:') === 0 || /\[\[.*binary data.*\d+x\d+.*\]\]/.test(content);
                    let imageType = "";
                    let dimensions = "";
                    if (isImage) {
                        if (content.indexOf('%%binary:') === 0) {
                            const meta = content.substring(9).split(':');
                            if (meta.length >= 2) {
                                dimensions = meta[0] || "";
                                imageType = meta[1] || "";
                            }
                        } else {
                            const dimMatch = content.match(/(\d+)x(\d+)/);
                            if (dimMatch)
                                dimensions = dimMatch[0];

                            const typeMatch = content.match(/\b(png|jpg|jpeg|gif|webp)\b/i);
                            if (typeMatch)
                                imageType = "image/" + typeMatch[1].toLowerCase();
                            else
                                imageType = "image/png";
                        }
                    }
                    parsed.push({
                        "id": id,
                        "content": isImage ? "" : content,
                        "isImage": isImage,
                        "imageType": imageType,
                        "dimensions": dimensions
                    });
                }
                root.entries = parsed;
                root.updateFilteredEntries();
                imageDecodeProc.queueAll(parsed);
                MatusLogger.log("Clip", "Loaded " + parsed.length + " entries");
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    MatusLogger.error("Clip", "cliphist list failed: " + text.trim());
            }
        }

        onExited: function (exitCode) {
            if (exitCode !== 0)
                MatusLogger.error("Clip", "cliphist list exited with code " + exitCode);
        }
    }

    // Action process — copies, deletes, or wipes clipboard entries via cliphist.
    Process {
        id: actionProc

        property string pendingAction: ""

        running: false

        onExited: function (exitCode) {
            if (exitCode !== 0) {
                MatusLogger.error("Clip", "Action failed with code " + exitCode);
            }
            if (pendingAction === "delete" || pendingAction === "wipe") {
                pendingAction = "";
                fetchProc.running = true;
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    MatusLogger.error("Clip", "Action stderr: " + text.trim());
            }
        }
    }

    // Lazy image decoder — decodes visible image entries to /tmp on demand.
    Process {
        id: imageDecodeProc

        property var queue: []

        function startNext() {
            const e = queue[0];
            command = ["sh", "-c", "cliphist decode " + e.id + " > /tmp/matushell/cliphist-image/" + e.id + "." + e.ext + " || rm -f /tmp/matushell/cliphist-image/" + e.id + "." + e.ext];
            running = true;
        }

        function queueAll(entries) {
            const firstIdx = Math.floor(clipList.contentY / Theming.rowHeightTall);
            const lastIdx = Math.ceil((clipList.contentY + clipList.height) / Theming.rowHeightTall) + 2;
            for (let i = 0; i < entries.length; i++) {
                if (!entries[i].isImage)
                    continue;
                if (i < firstIdx || i > lastIdx)
                    continue;
                if (root.decodedImages[entries[i].id] !== undefined || root.queuedImages[entries[i].id])
                    continue;
                const ext = root.extForMime(entries[i].imageType);
                // If the file was decoded in a previous shell session, mark it decoded now — no re-decode needed.
                if (root.existingTmpFiles[entries[i].id] !== undefined) {
                    root.markDecoded(entries[i].id, root.existingTmpFiles[entries[i].id]);
                    continue;
                }
                queue.push({
                    "id": entries[i].id,
                    "ext": ext
                });
                root.markQueued(entries[i].id);
            }
            if (!running && queue.length > 0)
                startNext();
        }

        running: false

        onExited: function (exitCode) {
            if (exitCode === 0 && queue.length > 0) {
                const item = queue[0];
                root.markDecoded(item.id, item.ext);
            } else if (exitCode !== 0 && queue.length > 0) {
                MatusLogger.error("Clip", "Decode failed for entry " + queue[0].id + " with code " + exitCode);
            }
            if (queue.length > 0)
                queue.shift();
            if (queue.length > 0)
                startNext();
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    MatusLogger.error("Clip", "Decode stderr: " + text.trim());
            }
        }
    }

    // Scans existing /tmp/matushell/cliphist-image/* files at load so images
    // copied before this shell session are marked decoded immediately.
    Process {
        id: lsTmpProc

        command: ["sh", "-c", "mkdir -p /tmp/matushell/cliphist-image && ls /tmp/matushell/cliphist-image/ 2>/dev/null"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const map = {};
                const lines = text.split('\n');
                for (let i = 0; i < lines.length; i++) {
                    const m = lines[i].match(/^(\d+)\.(\w+)$/);
                    if (m)
                        map[parseInt(m[1], 10)] = m[2];
                }
                root.existingTmpFiles = map;
                MatusLogger.log("Clip", "Found " + Object.keys(map).length + " pre-decoded images in /tmp");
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
            font.variableAxes: Theming.fontAxesMedium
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

    // Clipboard entry list.
    LauncherList {
        id: clipList

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: headerRow.bottom
        anchors.topMargin: Theming.spacingMd
        maxVisibleItems: root.maxVisibleItems
        model: root.filteredEntries

        listView.onContentYChanged: imageDecodeProc.queueAll(filteredEntries)
        listView.onHeightChanged: imageDecodeProc.queueAll(filteredEntries)

        // Single clipboard entry row — icon/image, text, delete button.
        delegate: Item {
            id: clipDelegate

            required property int index
            required property var modelData

            readonly property bool hasImage: root.decodedImages[modelData.id] !== undefined
            readonly property string imageExt: root.decodedImages[modelData.id] || "png"

            width: ListView.view.width
            height: modelData.isImage && clipDelegate.hasImage ? Theming.rowHeightTall * 3 : Theming.rowHeightTall

            // Selection / hover background tint.
            Rectangle {
                id: clipBg

                anchors.fill: parent
                anchors.margins: 1
                radius: Theming.radiusSm
                color: {
                    if (clipMouseArea.pressed)
                        return Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress);

                    if (clipDelegate.index === clipList.currentIndex)
                        return Theming.withAlpha(Theming.primary, Theming.opacityHover);

                    if (clipMouseArea.containsMouse)
                        return Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover);

                    return "transparent";
                }

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theming.spacingMd
                anchors.rightMargin: Theming.spacingMd + deleteBtn.width + Theming.spacingMd
                spacing: Theming.spacingMd

                MatusIcon {
                    text: clipDelegate.modelData.isImage ? "image" : "content_paste"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    font.pixelSize: Theming.iconSizeLg
                    visible: !(clipDelegate.modelData.isImage && clipDelegate.hasImage)
                    Layout.alignment: Qt.AlignVCenter
                }

                Image {
                    visible: clipDelegate.modelData.isImage && clipDelegate.hasImage
                    source: visible ? "file:///tmp/matushell/cliphist-image/" + clipDelegate.modelData.id + "." + clipDelegate.imageExt : ""
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    sourceSize.height: height * 2
                    Layout.fillWidth: true
                    Layout.preferredHeight: visible ? parent.height - Theming.spacingMd * 2 : 0
                    Layout.alignment: Qt.AlignVCenter

                    Rectangle {
                        anchors.fill: parent
                        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
                        radius: Theming.radiusSm
                        visible: parent.status === Image.Loading
                    }
                }

                Text {
                    text: {
                        if (clipDelegate.modelData.isImage) {
                            if (clipDelegate.hasImage)
                                return "";

                            return "Image" + (clipDelegate.modelData.dimensions ? " (" + clipDelegate.modelData.dimensions + ")" : "");
                        }
                        return clipDelegate.modelData.content;
                    }
                    visible: text.length > 0
                    color: clipDelegate.index === clipList.currentIndex ? Theming.primary : Theming.surfaceOn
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
                    clipList.currentIndex = clipDelegate.index;
                    root.activateCurrent();
                }
                onPositionChanged: function (mouse) {
                    var globalPos = mapToGlobal(mouse.x, mouse.y);
                    if (globalPos.x === root.lastCursorPos.x && globalPos.y === root.lastCursorPos.y)
                        return;
                    root.lastCursorPos = globalPos;
                    if (clipList.currentIndex !== clipDelegate.index)
                        clipList.currentIndex = clipDelegate.index;
                }
            }

            // Per-entry delete button — removes a single entry from history.
            Rectangle {
                id: deleteBtn

                anchors.right: parent.right
                anchors.rightMargin: Theming.spacingMd
                anchors.verticalCenter: parent.verticalCenter
                width: Theming.iconSizeXXl
                height: width
                radius: Theming.radiusSm
                color: deleteMouse.containsMouse ? Theming.withAlpha(Theming.error, Theming.opacityHover) : "transparent"

                MatusIcon {
                    anchors.centerIn: parent
                    text: "delete"
                    color: deleteMouse.containsMouse ? Theming.error : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.pixelSize: Theming.iconSize

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }

                MouseArea {
                    id: deleteMouse

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.deleteEntry(clipDelegate.modelData.id)
                    onEntered: clipList.currentIndex = clipDelegate.index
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
        visible: filteredEntries.length === 0
        text: entries.length === 0 ? "No clipboard history" : "No matches found"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeLarger
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
