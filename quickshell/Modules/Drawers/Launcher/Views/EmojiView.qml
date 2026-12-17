pragma ComponentBehavior: Bound

import "../../../../assets/emojis.js" as EmojiDB
import QtQuick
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
    property var _defaultEmojis: []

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
            if (_defaultEmojis.length === 0)
                _defaultEmojis = EmojiDB.data.slice(0, root.maxResults)
            filteredEmojis = _defaultEmojis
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

        emojiScriptModel.values = filteredEmojis
        emojiList.currentIndex = filteredEmojis.length > 0 ? 0 : -1
        emojiList.positionViewAtIndex(0, ListView.Beginning)
    }

    function refresh() {
        searchDebounce.stop()
        updateFilteredEmojis()
    }

    function dismiss() {
        searchDebounce.stop()
    }

    onFilterTextChanged: searchDebounce.restart()

    implicitHeight: filteredEmojis.length === 0 ? emptyText.height : emojiList.height

    ScriptModel {
        id: emojiScriptModel

        objectProp: "u"
        comparisonMode: ObjectComparison.Identity
    }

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
        model: emojiScriptModel

        delegate: Item {
            id: emojiDelegate

            required property int index
            required property var modelData

            readonly property bool isEmoji: Boolean(emojiDelegate.modelData && emojiDelegate.modelData.type === 'emoji')
            readonly property bool isLongSymbol: Boolean(emojiDelegate.modelData && emojiDelegate.modelData.type === 'symbol' && emojiDelegate.modelData.u.length > 2)

            width: ListView.view.width
            height: emojiList.rowHeight

            ListView.onPooled: emojiBg.animateTransitions = false
            ListView.onReused: emojiBg.snap()

            LauncherRowBackground {
                id: emojiBg

                index: emojiDelegate.index
                currentIndex: emojiList.currentIndex
                hovered: emojiMouseArea.containsMouse
                pressed: emojiMouseArea.pressed
                groupFirst: emojiDelegate.index === 0
                groupLast: emojiDelegate.index === emojiList.count - 1
            }

            Item {
                id: glyphSlot

                anchors.left: parent.left
                anchors.leftMargin: Theming.spacingMd
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Theming.iconSizeXXl * 1.5

                MatusText {
                    anchors.centerIn: parent
                    text: emojiDelegate.modelData ? emojiDelegate.modelData.u : ""
                    color: emojiBg.primaryTextColor
                    font.family: emojiDelegate.isEmoji ? "Noto Color Emoji" : Theming.fontFamily
                    font.pixelSize: emojiDelegate.isLongSymbol ? Theming.fontSizeLarger : Theming.iconSizeXXl
                    horizontalAlignment: Text.AlignHCenter
                }
            }

            Column {
                anchors.left: glyphSlot.right
                anchors.leftMargin: Theming.spacingMd
                anchors.right: parent.right
                anchors.rightMargin: Theming.spacingMd
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                MatusText {
                    width: parent.width
                    text: emojiDelegate.modelData ? emojiDelegate.modelData.n : ""
                    color: emojiBg.primaryTextColor
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.DemiBold
                    elide: Text.ElideRight
                }

                MatusText {
                    width: parent.width
                    text: emojiDelegate.modelData && emojiDelegate.modelData.t ? emojiDelegate.modelData.t.join(", ") : ""
                    color: emojiBg.secondaryTextColor
                    size: Theming.fontSizeSmallie
                    elide: Text.ElideRight
                    visible: text.length > 0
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
