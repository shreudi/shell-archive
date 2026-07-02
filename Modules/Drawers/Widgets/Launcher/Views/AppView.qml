pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Modules.Drawers.Widgets.Launcher.Components

Item {
    id: root

    property string filterText: ""
    property bool isPopulating: false
    property var launcherContent: null
    property int maxVisibleItems: 8

    property var foundEntries: DesktopEntries.applications.values
    property var filteredCommands: []

    readonly property bool _isCommandMode: filterText.length > 0 && filterText.charAt(0) === '>'

    signal closeRequested
    signal commandActivated(var cmd)

    function selectUp() {
        if (_isCommandMode) {
            commandList.decrementCurrentIndex();
        } else {
            entriesList.decrementCurrentIndex();
        }
    }

    function selectDown() {
        if (_isCommandMode) {
            commandList.incrementCurrentIndex();
        } else {
            entriesList.incrementCurrentIndex();
        }
    }

    function activateCurrent() {
        if (_isCommandMode) {
            if (commandList.currentIndex >= 0 && commandList.currentIndex < filteredCommands.length) {
                commandActivated(filteredCommands[commandList.currentIndex]);
            }
        } else {
            if (entriesList.currentIndex >= 0 && entriesList.currentIndex < foundEntries.length) {
                const entry = foundEntries[entriesList.currentIndex];
                if (entry) {
                    entry.execute();
                    MatusLogger.log("Launcher", "Launched: " + entry.name);
                    closeRequested();
                }
            }
        }
    }

    function _updateFoundEntries() {
        var query = filterText.toLowerCase().trim();
        if (query.length === 0) {
            foundEntries = DesktopEntries.applications.values;
        } else {
            const results = [];
            const source = DesktopEntries.applications.values;
            for (let i = 0; i < source.length; i++) {
                const e = source[i];
                const name = e.name.toLowerCase();
                const genericName = (e.genericName || "").toLowerCase();
                const keywords = (e.keywords || []).join(" ").toLowerCase();
                if (name.indexOf(query) !== -1 || genericName.indexOf(query) !== -1 || keywords.indexOf(query) !== -1) {
                    results.push(e);
                    if (results.length >= 50)
                        break;
                }
            }
            foundEntries = results;
        }
        entriesList.currentIndex = foundEntries.length > 0 ? 0 : -1;
        entriesList.positionViewAtIndex(0, ListView.Beginning);
    }

    function _updateCommandSuggestions() {
        var query = filterText.length > 0 && filterText.charAt(0) === '>' ? filterText.substring(1).toLowerCase().trim() : "";
        if (!launcherContent || !launcherContent.commands)
            return;
        filteredCommands = launcherContent.commands.filter(function (c) {
            var nameMatch = c.name.toLowerCase().indexOf(query) !== -1;
            var shorthandMatch = (c.shorthands || []).some(function (s) {
                return s.toLowerCase().indexOf(query) !== -1;
            });
            return nameMatch || shorthandMatch;
        });
        commandList.currentIndex = filteredCommands.length > 0 ? 0 : -1;
        commandList.positionViewAtIndex(0, ListView.Beginning);
    }

    onFilterTextChanged: searchDebounceTimer.restart()
    implicitHeight: {
        var h = 0;
        if (_isCommandMode) {
            if (!isPopulating && filteredCommands.length > 0)
                h = commandList.height;
        } else {
            if (!isPopulating && foundEntries.length > 0)
                h = entriesList.height;
            else if (!isPopulating && filterText.length > 0)
                h = noResultsText.height;
        }
        return h;
    }

    Timer {
        id: searchDebounceTimer

        interval: 60
        onTriggered: {
            if (root._isCommandMode) {
                root._updateCommandSuggestions();
            } else {
                root._updateFoundEntries();
            }
        }
    }

    LauncherList {
        id: entriesList

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        maxVisibleItems: root.maxVisibleItems
        model: (root.isPopulating || root._isCommandMode) ? [] : root.foundEntries
        delegate: Item {
            id: entryDelegate

            required property int index
            required property DesktopEntry modelData

            width: ListView.view.width
            height: Theming.rowHeightTall

            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: Theming.radiusSm
                color: {
                    if (entryMouseArea.pressed)
                        return Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress);
                    if (entryDelegate.index === entriesList.currentIndex)
                        return Theming.withAlpha(Theming.primary, Theming.opacityHover);
                    if (entryMouseArea.containsMouse)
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

                Image {
                    source: entryDelegate.modelData ? Quickshell.iconPath(entryDelegate.modelData.icon, true) : ""
                    sourceSize.width: Theming.iconSizeXl
                    sourceSize.height: Theming.iconSizeXl
                    visible: source !== ""
                    Layout.alignment: Qt.AlignVCenter
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    Text {
                        text: entryDelegate.modelData ? entryDelegate.modelData.name : ""
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesDemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Text {
                        text: entryDelegate.modelData ? (entryDelegate.modelData.genericName || "") : ""
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        elide: Text.ElideRight
                        visible: text.length > 0
                        Layout.fillWidth: true
                    }
                }
            }

            MouseArea {
                id: entryMouseArea

                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    entriesList.currentIndex = entryDelegate.index;
                    root.activateCurrent();
                }
                onEntered: entriesList.currentIndex = entryDelegate.index
            }
        }
    }

    Text {
        id: noResultsText

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Theming.rowHeightTall
        visible: !root.isPopulating && !root._isCommandMode && root.foundEntries.length === 0 && root.filterText.length > 0
        text: "No applications found"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesDemiBold
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    LauncherList {
        id: commandList

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        maxVisibleItems: root.maxVisibleItems
        model: (root.isPopulating || !root._isCommandMode) ? [] : root.filteredCommands
        delegate: Item {
            id: cmdDelegate

            required property int index
            required property var modelData

            width: ListView.view.width
            height: Theming.rowHeightTall

            Rectangle {
                anchors.fill: parent
                anchors.margins: 1
                radius: Theming.radiusSm
                color: {
                    if (cmdMouseArea.pressed)
                        return Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress);
                    if (cmdDelegate.index === commandList.currentIndex)
                        return Theming.withAlpha(Theming.primary, Theming.opacityHover);
                    if (cmdMouseArea.containsMouse)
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

                Text {
                    text: cmdDelegate.modelData ? cmdDelegate.modelData.icon : ""
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.iconSizeLg
                    Layout.alignment: Qt.AlignVCenter
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 0

                    Text {
                        text: cmdDelegate.modelData ? cmdDelegate.modelData.name : ""
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesDemiBold
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }

                    Text {
                        text: cmdDelegate.modelData ? (cmdDelegate.modelData.description || "") : ""
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        elide: Text.ElideRight
                        visible: text.length > 0
                        Layout.fillWidth: true
                    }
                }
            }

            MouseArea {
                id: cmdMouseArea

                anchors.fill: parent
                hoverEnabled: true
                onClicked: {
                    commandList.currentIndex = cmdDelegate.index;
                    root.activateCurrent();
                }
                onEntered: commandList.currentIndex = cmdDelegate.index
            }
        }
    }
}
