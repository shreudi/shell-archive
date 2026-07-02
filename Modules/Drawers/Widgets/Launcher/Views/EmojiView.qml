pragma ComponentBehavior: Bound

import "../../../../../assets/emojis.js" as EmojiDB
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Modules.Drawers.Widgets.Launcher.Components

Item {
    id: root

    readonly property int _maxResults: 50

    property string filterText: ""
    property bool isPopulating: false
    property var launcherContent: null
    property int maxVisibleItems: 8
    property var _filteredEmojis: []

    signal closeRequested

    function refresh() {
        _updateFilteredEmojis();
    }

    function selectUp() {
        emojiList.decrementCurrentIndex();
    }

    function selectDown() {
        emojiList.incrementCurrentIndex();
    }

    function activateCurrent() {
        if (emojiList.currentIndex >= 0 && emojiList.currentIndex < emojiList.count) {
            var entry = _filteredEmojis[emojiList.currentIndex];
            if (!entry)
                return;
            copyProc.command = ["wl-copy", entry.u];
            copyProc.running = true;
            MatusLogger.log("Emoji", "Copied " + entry.n);
            closeRequested();
        }
    }

    function _updateFilteredEmojis() {
        var query = filterText.toLowerCase().trim();

        if (query.length === 0) {
            _filteredEmojis = EmojiDB.data;
            emojiList.currentIndex = _filteredEmojis.length > 0 ? 0 : -1;
            emojiList.positionViewAtIndex(0, ListView.Beginning);
            return;
        }

        var results = [];
        var source = EmojiDB.data;
        for (var i = 0; i < source.length; i++) {
            if (source[i].s.indexOf(query) !== -1) {
                results.push(source[i]);
                if (results.length >= _maxResults)
                    break;
            }
        }

        _filteredEmojis = results;
        emojiList.currentIndex = results.length > 0 ? 0 : -1;
        emojiList.positionViewAtIndex(0, ListView.Beginning);
    }

    onFilterTextChanged: searchDebounce.restart()

    implicitHeight: {
        if (!isPopulating && _filteredEmojis.length === 0) {
            return emptyText.height;
        }
        return emojiList.height;
    }

    Timer {
        id: searchDebounce

        interval: 60
        repeat: false
        onTriggered: root._updateFilteredEmojis()
    }

    Process {
        id: copyProc

        running: false
        onExited: function (exitCode) {
            if (exitCode !== 0)
                MatusLogger.error("Emoji", "wl-copy failed with code " + exitCode);
        }
    }

    LauncherList {
        id: emojiList

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        maxVisibleItems: root.maxVisibleItems
        model: root.isPopulating ? [] : root._filteredEmojis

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
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesDemiBold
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
                    emojiList.currentIndex = emojiDelegate.index;
                    root.activateCurrent();
                }
                onEntered: emojiList.currentIndex = emojiDelegate.index
            }
        }
    }

    Text {
        id: emptyText

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Theming.rowHeightTall
        visible: !root.isPopulating && root._filteredEmojis.length === 0
        text: EmojiDB.data.length === 0 ? "Loading emojis..." : "No emojis found"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeLarger
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
}
