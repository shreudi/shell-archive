pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core
import "../../../assets/emojis.js" as EmojiDB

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

    property string filterText: ""
    property int maxVisibleItems: 8
    property list<var> _emojis: []
    property list<var> _filteredEmojis: []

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

            copyProc.command = ["sh", "-c", "printf '%s' '" + entry.u + "' | wl-copy"]
            copyProc.running = true
            MatusLogger.log("Emoji", "Copied " + entry.n)
            closeRequested()
        }
    }

    function _updateFilteredEmojis() {
        var query = filterText.toLowerCase().trim()
        if (query.length === 0) {
            _filteredEmojis = _emojis
        } else {
            _filteredEmojis = _emojis.filter(function(e) {
                if (e.n.indexOf(query) !== -1)
                    return true

                for (var i = 0; i < e.t.length; i++) {
                    if (e.t[i].indexOf(query) !== -1)
                        return true
                }
                return false
            })
        }
        emojiList.currentIndex = _filteredEmojis.length > 0 ? 0 : -1
        emojiList.positionViewAtIndex(0, ListView.Beginning)
    }

    onFilterTextChanged: _updateFilteredEmojis()

    Component.onCompleted: {
        root._emojis = EmojiDB.data
        root._updateFilteredEmojis()
    }

    implicitHeight: {
        if (_filteredEmojis.length === 0) {
            return emptyText.height
        }
        return emojiListRect.height
    }

    Process {
        id: copyProc

        running: false

        onExited: function(exitCode) {
            if (exitCode !== 0)
                MatusLogger.error("Emoji", "wl-copy failed with code " + exitCode)
        }
    }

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
            NumberAnimation {
                duration: Theming.motionDurationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
            }
        }

        ListView {
            id: emojiList

            anchors.fill: parent
            model: _filteredEmojis
            currentIndex: -1
            clip: true
            spacing: 0
            highlightMoveDuration: Theming.plainDurationShort2
            highlightMoveVelocity: -1

            delegate: Item {
                id: emojiDelegate

                required property int index
                required property var modelData

                width: ListView.view.width
                height: Theming.rowHeightTall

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
                                    return Theming.fontSizeMd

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
                            font.pixelSize: Theming.fontSize
                            font.bold: true
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: emojiDelegate.modelData && emojiDelegate.modelData.t ? emojiDelegate.modelData.t.join(", ") : ""
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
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

    Text {
        id: emptyText

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Theming.rowHeightTall
        visible: _filteredEmojis.length === 0
        text: _emojis.length === 0 ? "Loading emojis..." : "No emojis found"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeMd
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
