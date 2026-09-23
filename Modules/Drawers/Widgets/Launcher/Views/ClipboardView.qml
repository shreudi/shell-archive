pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Drawers.Widgets.Launcher.Components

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
            const entry = filteredEntries[clipList.currentIndex];
            if (!entry)
                return;

            MatusDaemonService.send("copy_clipboard_entry", {
                "id": entry.id,
                "isImage": entry.isImage,
                "imageType": entry.imageType || "image/png"
            });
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
        MatusDaemonService.send("wipe_clipboard");
        root.entries = [];
        root.filteredEntries = [];
        if (launcherContent)
            launcherContent.decodedImages = {};
        else
            localDecodedImages = {};
        queuedImages = {};
        MatusLogger.log("Clip", "Cleared all entries — image cache reset");
    }

    function deleteEntry(id) {
        MatusDaemonService.send("delete_clipboard_entry", {
            "id": id
        });
        root.entries = root.entries.filter(function (e) {
            return e.id !== id;
        });
        root.updateFilteredEntries();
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
            filteredEntries = entries.slice();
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

    // --- Cache Helpers ---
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

    function queueVisibleImageDecodes() {
        if (filteredEntries.length === 0)
            return;

        const firstIdx = Math.max(0, Math.floor(clipList.contentY / Theming.rowHeightTall) - 1);
        const lastIdx = Math.min(filteredEntries.length - 1, Math.ceil((clipList.contentY + clipList.height) / Theming.rowHeightTall) + 2);

        for (let i = firstIdx; i <= lastIdx; i++) {
            const item = filteredEntries[i];
            if (!item || !item.isImage)
                continue;

            const id = item.id;
            if (root.decodedImages[id] !== undefined || root.queuedImages[id])
                continue;

            root.markQueued(id);
            MatusDaemonService.send("decode_clipboard_image", {
                "id": id,
                "imageType": item.imageType || "image/png"
            });
        }
    }

    function refresh() {
        if (MatusDaemonService.isConnected)
            MatusDaemonService.send("get_clipboard_history");
    }

    onFilterTextChanged: searchDebounceTimer.restart()
    Component.onCompleted: root.refresh()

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

    // Listens for daemon clipboard responses and image decode broadcasts.
    Connections {
        function onClipboardReceived(data) {
            if (!data)
                return;

            root.entries = data.entries || [];
            if (data.decodedImages) {
                for (const idStr in data.decodedImages) {
                    const id = parseInt(idStr, 10);
                    root.markDecoded(id, data.decodedImages[idStr]);
                }
            }
            root.updateFilteredEntries();
            root.queueVisibleImageDecodes();
            MatusLogger.log("Clip", "Loaded " + root.entries.length + " entries from daemon");
        }

        function onClipboardImageDecoded(data) {
            if (!data || !data.id)
                return;
            root.markDecoded(data.id, data.ext || "png");
        }

        function onIsConnectedChanged() {
            if (MatusDaemonService.isConnected)
                root.refresh();
        }

        target: MatusDaemonService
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

        listView.onContentYChanged: root.queueVisibleImageDecodes()
        listView.onHeightChanged: root.queueVisibleImageDecodes()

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
                    source: visible ? ("file://" + root.clipImageDir + "/" + clipDelegate.modelData.id + "." + clipDelegate.imageExt) : ""
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false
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
