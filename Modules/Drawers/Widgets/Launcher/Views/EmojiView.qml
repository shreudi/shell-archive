pragma ComponentBehavior: Bound

import "../../../../../assets/emojis.js" as EmojiDB
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.Core
import qs.Components.Animations
import qs.Modules.Drawers.Widgets.Launcher.Components

// Emoji/symbol search view — copies the selected entry with wl-copy.
Item {
    id: root

    // --- Public API ---
    property string filterText: ""
    property int maxVisibleItems: 8

    // --- Local State ---
    property point lastCursorPos: Qt.point(-1, -1)
    readonly property int maxResults: 50
    property var filteredEmojis: []

    signal closeRequested

    // --- Selection & Search ---
    function selectUp() {
        emojiList.decrementCurrentIndex();
    }

    function selectDown() {
        emojiList.incrementCurrentIndex();
    }

    function activateCurrent() {
        if (emojiList.currentIndex >= 0 && emojiList.currentIndex < emojiList.count) {
            const entry = filteredEmojis[emojiList.currentIndex];
            if (!entry)
                return;
            copyProc.command = ["wl-copy", entry.u];
            copyProc.running = true;
            MatusLogger.log("Emoji", "Copied " + entry.n);
            closeRequested();
        }
    }

    function updateFilteredEmojis() {
        const query = filterText.toLowerCase().trim();

        if (query.length === 0) {
            filteredEmojis = EmojiDB.data.slice(0, root.maxResults);
        } else {
            // Early-bailout loop — cap results to keep filtering off the QML thread.
            const results = [];
            const source = EmojiDB.data;
            for (let i = 0; i < source.length; i++) {
                if (source[i].s.indexOf(query) !== -1) {
                    results.push(source[i]);
                    if (results.length >= maxResults)
                        break;
                }
            }
            filteredEmojis = results;
        }

        emojiList.currentIndex = filteredEmojis.length > 0 ? 0 : -1;
        emojiList.positionViewAtIndex(0, ListView.Beginning);
    }

    function refresh() {
        updateFilteredEmojis();
    }

    onFilterTextChanged: searchDebounce.restart()

    implicitHeight: filteredEmojis.length === 0 ? emptyText.height : emojiList.height

    // Debounces keystrokes before re-filtering.
    Timer {
        id: searchDebounce

        interval: 60
        repeat: false
        onTriggered: root.updateFilteredEmojis()
    }

    Process {
        id: copyProc

        running: false
        onExited: function (exitCode) {
            if (exitCode !== 0)
                MatusLogger.error("Emoji", "wl-copy failed with code " + exitCode);
        }
    }

    // Emoji/symbol results list.
    LauncherList {
        id: emojiList

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        maxVisibleItems: root.maxVisibleItems
        model: root.filteredEmojis

        delegate: Item {
            id: emojiDelegate

            required property int index
            required property var modelData

            width: ListView.view.width
            height: Theming.rowHeightTall

            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: Theming.radiusSm
                color: {
                    if (emojiMouseArea.pressed)
                        return Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress);
                    if (emojiDelegate.index === emojiList.currentIndex)
                        return Theming.withAlpha(Theming.primary, Theming.opacityHover);
                    if (emojiMouseArea.containsMouse)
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
                anchors.rightMargin: Theming.spacingMd
                spacing: Theming.spacingMd

                Item {
                    Layout.preferredWidth: Theming.iconSizeXXl * 1.5
                    Layout.fillHeight: true

                    Text {
                        anchors.centerIn: parent
                        text: emojiDelegate.modelData ? emojiDelegate.modelData.u : ""
                        color: Theming.surfaceOn
                        font.family: {
                            if (!emojiDelegate.modelData)
                                return Theming.fontFamily;
                            if (emojiDelegate.modelData.type === 'emoji')
                                return "Noto Color Emoji";
                            return Theming.fontFamily;
                        }
                        font.pixelSize: {
                            if (!emojiDelegate.modelData)
                                return Theming.iconSizeXXl;
                            if (emojiDelegate.modelData.type === 'symbol' && emojiDelegate.modelData.u.length > 2)
                                return Theming.fontSizeLarger;
                            return Theming.iconSizeXXl;
                        }
                        horizontalAlignment: Text.AlignHCenter
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    Text {
                        text: emojiDelegate.modelData ? emojiDelegate.modelData.n : ""
                        color: emojiDelegate.index === emojiList.currentIndex ? Theming.primary : Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesDemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Text {
                        text: emojiDelegate.modelData && emojiDelegate.modelData.t ? emojiDelegate.modelData.t.join(", ") : ""
                        color: emojiDelegate.index === emojiList.currentIndex ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmallie
                        elide: Text.ElideRight
                        visible: text.length > 0
                        Layout.fillWidth: true
                    }
                }
            }

            MouseArea {
                id: emojiMouseArea

                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    emojiList.currentIndex = emojiDelegate.index;
                    root.activateCurrent();
                }
                onPositionChanged: function (mouse) {
                    var globalPos = mapToGlobal(mouse.x, mouse.y);
                    if (globalPos.x === root.lastCursorPos.x && globalPos.y === root.lastCursorPos.y)
                        return;
                    root.lastCursorPos = globalPos;
                    if (emojiList.currentIndex !== emojiDelegate.index)
                        emojiList.currentIndex = emojiDelegate.index;
                }
            }
        }
    }

    // Empty state label — shown while the emoji DB loads or on no matches.
    Text {
        id: emptyText

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Theming.rowHeightTall
        visible: root.filteredEmojis.length === 0
        text: EmojiDB.data.length === 0 ? "Loading emojis..." : "No emojis found"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeLarger
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
