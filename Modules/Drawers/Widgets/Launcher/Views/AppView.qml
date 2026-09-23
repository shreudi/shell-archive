pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Drawers.Widgets.Launcher
import qs.Modules.Drawers.Widgets.Launcher.Components

// Apps view: application search results plus ">command" suggestions.
Item {
    id: root

    // --- Public API ---
    property string filterText: ""
    property int maxVisibleItems: 8

    // --- Local State ---
    property point lastCursorPos: Qt.point(-1, -1)
    property var foundEntries: DesktopEntries.applications.values
    property var filteredCommands: []

    readonly property bool commandMode: filterText.length > 0 && filterText.charAt(0) === '>'

    signal closeRequested
    signal commandActivated(var cmd)

    // --- Selection ---
    function selectUp() {
        if (commandMode)
            commandList.decrementCurrentIndex();
        else
            entriesList.decrementCurrentIndex();
    }

    function selectDown() {
        if (commandMode)
            commandList.incrementCurrentIndex();
        else
            entriesList.incrementCurrentIndex();
    }

    function activateCurrent() {
        if (commandMode) {
            if (commandList.currentIndex >= 0 && commandList.currentIndex < filteredCommands.length)
                commandActivated(filteredCommands[commandList.currentIndex]);
        } else if (entriesList.currentIndex >= 0 && entriesList.currentIndex < foundEntries.length) {
            const entry = foundEntries[entriesList.currentIndex];
            if (entry) {
                // Explicit cwd — same fix as MatusTaskbarService.launchApp
                Quickshell.execDetached({
                    command: entry.command,
                    workingDirectory: entry.workingDirectory || Quickshell.env("HOME")
                });
                MatusLogger.log("Launcher", "Launched: " + entry.name);
                closeRequested();
            }
        }
    }

    // --- Search ---
    function updateFoundEntries() {
        const query = filterText.toLowerCase().trim();
        if (query.length === 0) {
            foundEntries = DesktopEntries.applications.values;
        } else {
            // Early-bailout loop — cap results to keep filtering off the QML thread.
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

    function updateCommandSuggestions() {
        const query = commandMode ? filterText.substring(1).toLowerCase().trim() : "";
        filteredCommands = LauncherCommands.commands.filter(function (c) {
            const nameMatch = c.name.toLowerCase().indexOf(query) !== -1;
            const shorthandMatch = (c.shorthands || []).some(function (s) {
                return s.toLowerCase().indexOf(query) !== -1;
            });
            return nameMatch || shorthandMatch;
        });
        commandList.currentIndex = filteredCommands.length > 0 ? 0 : -1;
        commandList.positionViewAtIndex(0, ListView.Beginning);
    }

    // View contract entry point — re-filter from the current filterText.
    function refresh() {
        if (commandMode)
            updateCommandSuggestions();
        else
            updateFoundEntries();
    }

    onFilterTextChanged: searchDebounceTimer.restart()
    implicitHeight: {
        let h = 0;
        if (commandMode) {
            if (filteredCommands.length > 0)
                h = commandList.height;
        } else {
            if (foundEntries.length > 0)
                h = entriesList.height;
            else if (filterText.length > 0)
                h = noResultsText.height;
        }
        return h;
    }

    // Debounces keystrokes before re-filtering.
    Timer {
        id: searchDebounceTimer

        interval: 60
        onTriggered: root.refresh()
    }

    // Application search results.
    LauncherList {
        id: entriesList

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        maxVisibleItems: root.maxVisibleItems
        model: root.commandMode ? [] : root.foundEntries
        delegate: ResultRow {
            list: entriesList
            iconSource: modelData ? Quickshell.iconPath(modelData.icon, true) : ""
            subtitleText: modelData ? (modelData.genericName || "") : ""
        }
    }

    // Empty state when a query matches nothing.
    Text {
        id: noResultsText

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: Theming.rowHeightTall
        visible: !root.commandMode && root.foundEntries.length === 0 && root.filterText.length > 0
        text: "No applications found"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesDemiBold
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    // ">command" suggestions.
    LauncherList {
        id: commandList

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        maxVisibleItems: root.maxVisibleItems
        model: root.commandMode ? root.filteredCommands : []
        delegate: ResultRow {
            list: commandList
            iconText: modelData ? modelData.icon : ""
            subtitleText: modelData ? (modelData.description || "") : ""
        }
    }

    // Shared result row: app icon or command symbol, name, subtitle, and the
    // selection/hover tint. Activation routes through root.activateCurrent().
    component ResultRow: Item {
        id: row

        required property int index
        required property var modelData
        property LauncherList list
        property url iconSource: ""
        property string iconText: ""
        property string subtitleText: ""

        width: row.list ? row.list.width : 0
        height: Theming.rowHeightTall

        // Selection / hover / press tint.
        Rectangle {
            anchors.fill: parent
            anchors.margins: 1
            radius: Theming.radiusSm
            color: {
                if (rowMouse.pressed)
                    return Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress);
                if (row.list && row.index === row.list.currentIndex)
                    return Theming.withAlpha(Theming.primary, Theming.opacityHover);
                if (rowMouse.containsMouse)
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

            // App icon or command symbol
            Image {
                source: row.iconSource
                sourceSize.width: Theming.iconSizeXl
                sourceSize.height: Theming.iconSizeXl
                asynchronous: true
                visible: source !== ""
                Layout.alignment: Qt.AlignVCenter
            }

            MatusIcon {
                text: row.iconText
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                font.pixelSize: Theming.iconSizeLg
                visible: text !== ""
                Layout.alignment: Qt.AlignVCenter
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                // Name and subtitle
                Text {
                    text: row.modelData ? row.modelData.name : ""
                    color: row.list && row.index === row.list.currentIndex ? Theming.primary : Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                    font.variableAxes: Theming.fontAxesDemiBold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Text {
                    text: row.subtitleText
                    color: row.list && row.index === row.list.currentIndex ? Theming.secondary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    elide: Text.ElideRight
                    visible: text.length > 0
                    Layout.fillWidth: true
                }
            }
        }

        MouseArea {
            id: rowMouse

            anchors.fill: parent
            hoverEnabled: true
            onClicked: {
                if (row.list)
                    row.list.currentIndex = row.index;
                root.activateCurrent();
            }
            onPositionChanged: function (mouse) {
                var globalPos = mapToGlobal(mouse.x, mouse.y);
                if (globalPos.x === root.lastCursorPos.x && globalPos.y === root.lastCursorPos.y)
                    return;
                root.lastCursorPos = globalPos;
                if (row.list && row.list.currentIndex !== row.index)
                    row.list.currentIndex = row.index;
            }
        }
    }
}
