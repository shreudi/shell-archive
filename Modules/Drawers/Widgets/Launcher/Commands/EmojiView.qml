pragma ComponentBehavior: Bound

import "../../../../../assets/emojis.js" as EmojiDB
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core

/**
 * Emoji picker integrated with the launcher.
 *
 * Keyboard shortcuts:
 * - Up/Down: Navigate through emojis
 * - Enter: Copy selected emoji to clipboard and close
 * - Escape: Return to apps mode
 */
Item {
    id: root

    // Max results to collect — far more than maxVisibleItems but still a hard ceiling
    // that avoids scanning the entire database for broad queries (e.g. "a").
    readonly property int _maxResults: 50

    property string filterText: ""
    // Bound from LauncherContent.commandLoader.onLoaded — suppresses height
    // animation during launcher open. See docs/ui/motion-and-shapes.md section 5.6
    property bool animateHeight: true
    property int maxVisibleItems: 8
    // property var keeps this as a raw JS array — avoids the per-element type-conversion
    // overhead that list<var> incurs when assigning large datasets.
    property var _filteredEmojis: []

    signal closeRequested()

    function refresh() {
        _updateFilteredEmojis()
    }

    function selectUp() {
        if (emojiList.count > 0) {
            emojiList.decrementCurrentIndex()
            emojiList.positionViewAtIndex(emojiList.currentIndex, ListView.Contain)
        }
    }

    function selectDown() {
        if (emojiList.count > 0) {
            emojiList.incrementCurrentIndex()
            emojiList.positionViewAtIndex(emojiList.currentIndex, ListView.Contain)
        }
    }

    function activateCurrent() {
        if (emojiList.currentIndex >= 0 && emojiList.currentIndex < emojiList.count) {
            var entry = _filteredEmojis[emojiList.currentIndex]
            if (!entry)
                return

            copyProc.command = ["wl-copy", entry.u]
            copyProc.running = true
            MatusLogger.log("Emoji", "Copied " + entry.n)
            closeRequested()
        }
    }

    function _updateFilteredEmojis() {
        var query = filterText.toLowerCase().trim()

        if (query.length === 0) {
            // No query — show the full database.
            // property var assignment is O(1) and ListView only creates visible delegates.
            _filteredEmojis = EmojiDB.data
            emojiList.currentIndex = _filteredEmojis.length > 0 ? 0 : -1
            emojiList.positionViewAtIndex(0, ListView.Beginning)
            return
        }

        // Always scan the full database. With the early-bailout loop this is at most
        // ~3500 string.indexOf() calls — a few microseconds — so incremental filtering
        // is not needed and would only risk missing results (e.g. "skull" after "s").
        var results = []
        var source = EmojiDB.data
        for (var i = 0; i < source.length; i++) {
            if (source[i].s.indexOf(query) !== -1) {
                results.push(source[i])
                if (results.length >= _maxResults)
                    break
            }
        }

        _filteredEmojis = results
        emojiList.currentIndex = results.length > 0 ? 0 : -1
        emojiList.positionViewAtIndex(0, ListView.Beginning)
    }

    // Debounce: run the search only after the user pauses typing for 60ms.
    // Intermediate keystrokes (e.g. typing "emoji" quickly) are coalesced into
    // a single filter call, keeping the QML thread well within the 8ms frame budget.
    onFilterTextChanged: {
        emojiList.currentIndex = -1
        searchDebounce.restart()
    }

    Component.onCompleted: {
        root._updateFilteredEmojis()
    }

    implicitHeight: {
        if (_filteredEmojis.length === 0) {
            return emptyText.height
        }
        return emojiListRect.height
    }

    // Debounce timer — coalesces rapid keystrokes before filtering the emoji DB.
    Timer {
        id: searchDebounce

        interval: 60
        repeat: false
        onTriggered: root._updateFilteredEmojis()
    }

    // wl-copy process — copies selected emoji to Wayland clipboard.
    Process {
        id: copyProc

        running: false

        onExited: function(exitCode) {
            if (exitCode !== 0)
                MatusLogger.error("Emoji", "wl-copy failed with code " + exitCode)
        }
    }

    // Emoji results container — clips the ListView of matching emojis.
    Rectangle {
        id: emojiListRect

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: _filteredEmojis.length > 0 ? Math.min(maxVisibleItems * Theming.rowHeightTall, emojiList.contentHeight) : 0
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

        // Scrollable list of emoji results.
        ListView {
            id: emojiList

            anchors.fill: parent
            model: _filteredEmojis
            currentIndex: -1
            clip: true
            spacing: 0
            highlightMoveDuration: Theming.plainDurationShort2
            highlightMoveVelocity: -1

            // Single emoji row — glyph, name, tags.
            delegate: Item {
                id: emojiDelegate

                required property int index
                required property var modelData

                width: ListView.view.width
                height: Theming.rowHeightTall

                // Selection / hover background tint.
                Rectangle {
                    id: emojiBg

                    anchors.fill: parent
                    anchors.margins: 1
                    radius: Theming.radiusSm
                    color: {
                        if (emojiMouseArea.pressed)
                            return Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress)

                        if (emojiDelegate.index === emojiList.currentIndex)
                            return Theming.withAlpha(Theming.primary, Theming.opacityHover)

                        if (emojiMouseArea.containsMouse)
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
                    anchors.rightMargin: Theming.spacingMd
                    spacing: Theming.spacingMd

                    Item {
                        Layout.preferredWidth: Theming.iconSizeXl * 1.5
                        Layout.fillHeight: true

                        Text {
                            anchors.centerIn: parent
                            text: emojiDelegate.modelData ? emojiDelegate.modelData.u : ""
                            color: Theming.surfaceOn
                            font.family: {
                                if (!emojiDelegate.modelData)
                                    return Theming.fontFamily

                                if (emojiDelegate.modelData.type === 'emoji')
                                    return "Noto Color Emoji"

                                return Theming.fontFamily
                            }
                            font.pixelSize: {
                                if (!emojiDelegate.modelData)
                                    return Theming.iconSizeXl

                                if (emojiDelegate.modelData.type === 'symbol' && emojiDelegate.modelData.u.length > 2)
                                    return Theming.fontSizeLarger

                                return Theming.iconSizeXl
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
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeNormal
                            font.weight: Theming.fontWeightDemiBold
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: emojiDelegate.modelData && emojiDelegate.modelData.t ? emojiDelegate.modelData.t.join(", ") : ""
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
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
                        emojiList.currentIndex = emojiDelegate.index
                        root.activateCurrent()
                    }
                    onEntered: emojiList.currentIndex = emojiDelegate.index
                }
            }
        }
    }

    // Empty state label — shown while DB loads or when no emojis match.
    Text {
        id: emptyText

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Theming.rowHeightTall
        visible: _filteredEmojis.length === 0
        text: EmojiDB.data.length === 0 ? "Loading emojis..." : "No emojis found"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeLarger
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
