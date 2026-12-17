pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Drawers.Launcher.Components

// Clipboard history viewer integrated with the launcher.
// Enumeration, decoding, and actions are delegated to the Go daemon (matus)
// over the /tmp/matus.sock socket for zero-fork QML performance.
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

    // --- Local State ---
    readonly property string clipImageDir: (Quickshell.env("XDG_RUNTIME_DIR") ? Quickshell.env("XDG_RUNTIME_DIR") : "/tmp") + "/matushell/cliphist-image"
    property point lastCursorPos: Qt.point(-1, -1)
    property var entries: []
    property var filteredEntries: []
    // Reads transparently from the shared cache when available, falling back
    // to local maps if launcherContent is not yet wired.
    readonly property var decodedImages: launcherContent ? launcherContent.decodedImages : localDecodedImages
    property var queuedImages: ({})
    property var localDecodedImages: ({})

    signal closeRequested

    // --- Entry Actions ---
    function activateCurrent() {
        if (clipList.currentIndex >= 0 && clipList.currentIndex < clipList.count) {
            const entry = filteredEntries[clipList.currentIndex]
            if (!entry)
                return
            MatusDaemonService.send("copy_clipboard_entry", {
                "id": entry.id,
                "isImage": entry.isImage,
                "imageType": entry.imageType || "image/png"
            })
            MatusLogger.log("Clip", "Copied entry " + entry.id)
            closeRequested()
        }
    }

    function deleteCurrent() {
        if (clipList.currentIndex >= 0 && clipList.currentIndex < clipList.count) {
            const entry = filteredEntries[clipList.currentIndex]
            if (entry)
                deleteEntry(entry.id)
        }
    }

    function clearAll() {
        MatusDaemonService.send("wipe_clipboard")
        root.entries = []
        root.filteredEntries = []
        clipScriptModel.values = []
        clipList.currentIndex = -1
        if (launcherContent)
            launcherContent.decodedImages = {}
        else
            localDecodedImages = {}
        queuedImages = {}
        MatusLogger.log("Clip", "Cleared all entries — image cache reset")
    }

    function deleteEntry(id) {
        MatusDaemonService.send("delete_clipboard_entry", {
            "id": id
        })
        root.entries = root.entries.filter(function (e) {
            return e.id !== id
        })
        root.updateFilteredEntries()
        MatusLogger.log("Clip", "Deleted entry " + id)
    }

    // --- Selection & Search ---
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

    function updateFilteredEntries() {
        const query = filterText.toLowerCase().trim()
        if (query.length === 0) {
            filteredEntries = entries.slice()
        } else {
            const results = []
            for (let i = 0; i < entries.length; i++) {
                if (entries[i].isImage)
                    continue
                if (entries[i].content.toLowerCase().indexOf(query) !== -1) {
                    results.push(entries[i])
                    if (results.length >= 50)
                        break
                }
            }
            filteredEntries = results
        }
        clipScriptModel.values = filteredEntries
        clipList.currentIndex = filteredEntries.length > 0 ? 0 : -1
        clipList.positionViewAtIndex(0, ListView.Beginning)
    }

    // --- Cache Helpers ---
    function markDecodedBatch(map) {
        if (!map)
            return
        if (launcherContent) {
            const d = Object.assign({}, launcherContent.decodedImages)
            for (const idStr in map)
                d[parseInt(idStr, 10)] = map[idStr]
            launcherContent.decodedImages = d
        } else {
            const d2 = Object.assign({}, localDecodedImages)
            for (const idStr in map)
                d2[parseInt(idStr, 10)] = map[idStr]
            localDecodedImages = d2
        }
    }

    function markDecoded(id, ext) {
        if (launcherContent) {
            const d = Object.assign({}, launcherContent.decodedImages)
            d[id] = ext
            launcherContent.decodedImages = d
        } else {
            const d2 = Object.assign({}, localDecodedImages)
            d2[id] = ext
            localDecodedImages = d2
        }
    }

    function queueVisibleImageDecodes() {
        if (filteredEntries.length === 0)
            return
        const firstIdx = Math.max(0, Math.floor(clipList.contentY / Theming.rowHeightTall) - 1)
        const lastIdx = Math.min(filteredEntries.length - 1, Math.ceil((clipList.contentY + clipList.height) / Theming.rowHeightTall) + 2)

        let nextQueued = null
        for (let i = firstIdx; i <= lastIdx; i++) {
            const item = filteredEntries[i]
            if (!item || !item.isImage)
                continue
            const id = item.id
            if (root.decodedImages[id] !== undefined || root.queuedImages[id] || (nextQueued && nextQueued[id]))
                continue
            if (!nextQueued)
                nextQueued = Object.assign({}, queuedImages)
            nextQueued[id] = true
            MatusDaemonService.send("decode_clipboard_image", {
                "id": id,
                "imageType": item.imageType || "image/png"
            })
        }
        if (nextQueued)
            queuedImages = nextQueued
    }

    function refresh() {
        searchDebounceTimer.stop()
        if (MatusDaemonService.isConnected)
            MatusDaemonService.send("get_clipboard_history")
    }

    function dismiss() {
        searchDebounceTimer.stop()
    }

    onFilterTextChanged: searchDebounceTimer.restart()
    Component.onCompleted: root.refresh()

    implicitHeight: filteredEntries.length === 0 ? emptyText.height : clipList.height

    ScriptModel {
        id: clipScriptModel

        objectProp: "id"
        comparisonMode: ObjectComparison.Identity
    }

    // Debounces keystrokes before re-filtering.
    Timer {
        id: searchDebounceTimer

        interval: 60
        onTriggered: root.updateFilteredEntries()
    }

    // Listens for daemon clipboard responses and image decode broadcasts.
    Connections {
        function onClipboardReceived(data) {
            if (!data)
                return
            root.entries = data.entries || []
            if (data.decodedImages)
                root.markDecodedBatch(data.decodedImages)
            root.updateFilteredEntries()
            root.queueVisibleImageDecodes()
            MatusLogger.log("Clip", "Loaded " + root.entries.length + " entries from daemon")
        }

        function onClipboardImageDecoded(data) {
            if (!data || !data.id)
                return
            root.markDecoded(data.id, data.ext || "png")
        }

        function onIsConnectedChanged() {
            if (root.visible && MatusDaemonService.isConnected)
                root.refresh()
        }

        target: MatusDaemonService
    }

    // Clipboard entry list. No title row — the search field icon and
    // placeholder already identify the view, matching App/Emoji.
    LauncherList {
        id: clipList

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        maxVisibleItems: root.maxVisibleItems
        model: clipScriptModel

        listView.onContentYChanged: root.queueVisibleImageDecodes()
        listView.onHeightChanged: root.queueVisibleImageDecodes()

        // Single clipboard entry row — icon/image, text, delete button.
        delegate: Item {
            id: clipDelegate

            required property int index
            required property var modelData

            readonly property bool hasImage: root.decodedImages[modelData.id] !== undefined
            readonly property string imageExt: root.decodedImages[modelData.id] || "png"
            readonly property bool showImage: Boolean(modelData.isImage && clipDelegate.hasImage)

            width: ListView.view.width
            height: clipDelegate.showImage ? clipList.rowHeight * 3 : clipList.rowHeight

            ListView.onPooled: clipBg.animateTransitions = false
            ListView.onReused: clipBg.snap()

            // Selection / hover / press background.
            LauncherRowBackground {
                id: clipBg

                index: clipDelegate.index
                currentIndex: clipList.currentIndex
                hovered: clipMouseArea.containsMouse
                pressed: clipMouseArea.pressed
                groupFirst: clipDelegate.index === 0
                groupLast: clipDelegate.index === clipList.count - 1
            }

            MatusIcon {
                id: clipIcon

                anchors.left: parent.left
                anchors.leftMargin: Theming.spacingMd
                anchors.verticalCenter: parent.verticalCenter
                text: clipDelegate.modelData.isImage ? "image" : "content_paste"
                color: clipBg.iconColor
                font.pixelSize: Theming.iconSizeLg
                visible: !clipDelegate.showImage
            }

            Image {
                id: clipImage

                anchors.left: parent.left
                anchors.leftMargin: Theming.spacingMd
                anchors.right: deleteBtn.left
                anchors.rightMargin: Theming.spacingMd
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                anchors.topMargin: Theming.spacingMd
                anchors.bottomMargin: Theming.spacingMd
                visible: clipDelegate.showImage
                source: visible ? ("file://" + root.clipImageDir + "/" + clipDelegate.modelData.id + "." + clipDelegate.imageExt) : ""
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: false
                sourceSize.height: Math.round((clipList.rowHeight * 3 - Theming.spacingMd * 2) * Screen.devicePixelRatio)

                Rectangle {
                    anchors.fill: parent
                    color: Theming.withAlpha(Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)
                    radius: Theming.radiusSm
                    visible: clipImage.status === Image.Loading
                }
            }

            MatusText {
                anchors.left: clipIcon.right
                anchors.leftMargin: Theming.spacingMd
                anchors.right: deleteBtn.left
                anchors.rightMargin: Theming.spacingMd
                anchors.verticalCenter: parent.verticalCenter
                text: {
                    if (clipDelegate.modelData.isImage) {
                        if (clipDelegate.hasImage)
                            return ""

                        return "Image" + (clipDelegate.modelData.dimensions ? " (" + clipDelegate.modelData.dimensions + ")" : "")
                    }
                    return clipDelegate.modelData.content
                }
                visible: !clipDelegate.showImage && text.length > 0
                color: clipBg.primaryTextColor
                size: Theming.fontSizeNormal
                elide: Text.ElideRight
                wrapMode: Text.Wrap
                maximumLineCount: 2
            }

            MouseArea {
                id: clipMouseArea

                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    clipList.currentIndex = clipDelegate.index
                    root.activateCurrent()
                }
                onPositionChanged: function (mouse) {
                    var globalPos = mapToGlobal(mouse.x, mouse.y)
                    if (globalPos.x === root.lastCursorPos.x && globalPos.y === root.lastCursorPos.y)
                        return
                    root.lastCursorPos = globalPos
                    if (clipList.currentIndex !== clipDelegate.index)
                        clipList.currentIndex = clipDelegate.index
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
                    color: deleteMouse.containsMouse ? Theming.error : clipBg.secondaryTextColor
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
    MatusText {
        id: emptyText

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: clipList.rowHeight
        visible: filteredEntries.length === 0
        text: entries.length === 0 ? "No clipboard history" : "No matches found"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        size: Theming.fontSizeLarger
        horizontalAlignment: Text.AlignHCenter
    }
}
