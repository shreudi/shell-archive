pragma ComponentBehavior: Bound

import "../../../../assets/emojis.js" as EmojiDB
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Drawers.Launcher.Components

// Emoji/symbol search view — copies the selected entry to the clipboard.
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
        emojiList.decrementCurrentIndex()
    }

    function selectDown() {
        emojiList.incrementCurrentIndex()
    }

    function activateCurrent() {
        if (emojiList.currentIndex >= 0 && emojiList.currentIndex < emojiList.count) {
            const entry = filteredEmojis[emojiList.currentIndex]
            if (!entry)
                return
            Quickshell.clipboardText = entry.u
            MatusLogger.log("Emoji", "Copied " + entry.n)
            closeRequested()
        }
    }

    function updateFilteredEmojis() {
        const query = filterText.toLowerCase().trim()

        if (query.length === 0) {
            filteredEmojis = EmojiDB.data.slice(0, root.maxResults)
        } else {
            // Early-bailout loop — cap results to keep filtering off the QML thread.
            const results = []
            const source = EmojiDB.data
            for (let i = 0; i < source.length; i++) {
                if (source[i].s.indexOf(query) !== -1) {
                    results.push(source[i])
                    if (results.length >= maxResults)
                        break
                }
            }
            filteredEmojis = results
        }

        emojiList.currentIndex = filteredEmojis.length > 0 ? 0 : -1
        emojiList.positionViewAtIndex(0, ListView.Beginning)
    }

    function refresh() {
        updateFilteredEmojis()
    }

    function dismiss() {
        searchDebounce.stop()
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

            readonly property bool _selected: emojiDelegate.index === emojiList.currentIndex
            readonly property bool _accentSelected: _selected && MatusConfig.launcher.style !== "simple"

            width: ListView.view.width
            height: emojiList.rowHeight

            LauncherRowBackground {
                index: emojiDelegate.index
                currentIndex: emojiList.currentIndex
                hovered: emojiMouseArea.containsMouse
                pressed: emojiMouseArea.pressed
                groupFirst: emojiDelegate.index === 0
                groupLast: emojiDelegate.index === emojiList.count - 1
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theming.spacingMd
                anchors.rightMargin: Theming.spacingMd
                spacing: Theming.spacingMd

                Item {
                    Layout.preferredWidth: Theming.iconSizeXXl * 1.5
                    Layout.fillHeight: true

                    MatusText {
                        anchors.centerIn: parent
                        text: emojiDelegate.modelData ? emojiDelegate.modelData.u : ""
                        color: emojiDelegate._accentSelected ? Theming.primaryOn : Theming.surfaceOn
                        font.family: {
                            if (!emojiDelegate.modelData)
                                return Theming.fontFamily
                            if (emojiDelegate.modelData.type === 'emoji')
                                return "Noto Color Emoji"
                            return Theming.fontFamily
                        }
                        font.pixelSize: {
                            if (!emojiDelegate.modelData)
                                return Theming.iconSizeXXl
                            if (emojiDelegate.modelData.type === 'symbol' && emojiDelegate.modelData.u.length > 2)
                                return Theming.fontSizeLarger
                            return Theming.iconSizeXXl
                        }
                        horizontalAlignment: Text.AlignHCenter
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    MatusText {
                        text: emojiDelegate.modelData ? emojiDelegate.modelData.n : ""
                        color: emojiDelegate._accentSelected ? Theming.primaryOn : Theming.surfaceOn
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.DemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    MatusText {
                        text: emojiDelegate.modelData && emojiDelegate.modelData.t ? emojiDelegate.modelData.t.join(", ") : ""
                        color: emojiDelegate._accentSelected ? Theming.withAlpha(Theming.primaryOn, Theming.opacitySecondary) : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        size: Theming.fontSizeSmallie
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
                    emojiList.currentIndex = emojiDelegate.index
                    root.activateCurrent()
                }
                onPositionChanged: function (mouse) {
                    var globalPos = mapToGlobal(mouse.x, mouse.y)
                    if (globalPos.x === root.lastCursorPos.x && globalPos.y === root.lastCursorPos.y)
                        return
                    root.lastCursorPos = globalPos
                    if (emojiList.currentIndex !== emojiDelegate.index)
                        emojiList.currentIndex = emojiDelegate.index
                }
            }
        }
    }

    // Empty state label — shown while the emoji DB loads or on no matches.
    MatusText {
        id: emptyText

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: emojiList.rowHeight
        visible: root.filteredEmojis.length === 0
        text: EmojiDB.data.length === 0 ? "Loading emojis..." : "No emojis found"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        size: Theming.fontSizeLarger
        horizontalAlignment: Text.AlignHCenter
    }
}
