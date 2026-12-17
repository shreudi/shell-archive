pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Drawers.Launcher
import qs.Modules.Drawers.Launcher.Components

// Apps view: one scrolling list of apps followed by commands.
Item {
    id: root

    // --- Public API ---
    property string filterText: ""
    property int maxVisibleItems: 8

    // --- Local State ---
    property point lastCursorPos: Qt.point(-1, -1)
    property var defaultAppModel: []
    property var foundEntries: []
    property var filteredCommands: []
    property var unifiedModel: []

    readonly property bool commandMode: filterText.length > 0 && filterText.charAt(0) === '>'

    signal closeRequested
    signal commandActivated(var cmd)

    // --- Selection ---
    function firstSelectable() {
        for (let i = 0; i < unifiedModel.length; i++) {
            if (!unifiedModel[i].header)
                return i
        }
        return -1
    }

    // Section headers are non-interactive — skip them in keyboard navigation.
    function stepSelectable(dir) {
        const count = unifiedModel.length
        if (count === 0)
            return
        let idx = list.currentIndex + dir
        while (idx >= 0 && idx < count) {
            if (!unifiedModel[idx].header) {
                list.currentIndex = idx
                list.positionViewAtIndex(idx, ListView.Contain)
                return
            }
            idx += dir
        }
    }

    function selectUp() {
        stepSelectable(-1)
    }

    function selectDown() {
        stepSelectable(1)
    }

    function activateCurrent() {
        const item = unifiedModel[list.currentIndex]
        if (!item || item.header)
            return
        if (item.kind === "cmd") {
            commandActivated(item.cmd)
            return
        }
        const entry = item.entry
        if (entry) {
            Quickshell.execDetached({
                command: entry.command,
                workingDirectory: entry.workingDirectory || Quickshell.env("HOME")
            })
            MatusTaskbarService.markLaunching(entry.id)
            MatusLogger.log("Launcher", "Launched: " + entry.name)
            closeRequested()
        }
    }

    // --- Search ---
    function buildDefaultAppModel() {
        const source = DesktopEntries.applications.values
        const m = []
        for (let i = 0; i < source.length; i++) {
            const e = source[i]
            m.push({
                "header": false,
                "kind": "app",
                "name": e.name,
                "subtitle": e.genericName || "",
                "entry": e
            })
        }
        defaultAppModel = m
    }

    function filterApps() {
        const query = filterText.toLowerCase().trim()
        const results = []
        const source = DesktopEntries.applications.values
        for (let i = 0; i < source.length; i++) {
            const e = source[i]
            const name = e.name.toLowerCase()
            const genericName = (e.genericName || "").toLowerCase()
            const keywords = (e.keywords || []).join(" ").toLowerCase()
            if (name.indexOf(query) !== -1 || genericName.indexOf(query) !== -1 || keywords.indexOf(query) !== -1) {
                results.push(e)
                if (results.length >= 50)
                    break
            }
        }
        foundEntries = results
    }

    function filterCommands() {
        const query = commandMode ? filterText.substring(1).toLowerCase().trim() : filterText.toLowerCase().trim()
        filteredCommands = LauncherCommands.commands.filter(function (c) {
            if (!LauncherCommands.isCommandAvailable(c))
                return false
            const nameMatch = c.name.toLowerCase().indexOf(query) !== -1
            const shorthandMatch = (c.shorthands || []).some(function (s) {
                return s.toLowerCase().indexOf(query) !== -1
            })
            return nameMatch || shorthandMatch
        })
    }

    // Flat model for the single categorized list: section headers interleaved
    // with their rows (header = { header, title, icon }; row = app/cmd item).
    function rebuildModel() {
        const m = []
        if (!commandMode && foundEntries.length > 0) {
            m.push({
                "header": true,
                "title": "Applications",
                "icon": "apps"
            })
            for (let i = 0; i < foundEntries.length; i++) {
                const e = foundEntries[i]
                m.push({
                    "header": false,
                    "kind": "app",
                    "name": e.name,
                    "subtitle": e.genericName || "",
                    "entry": e,
                    "groupFirst": i === 0,
                    "groupLast": i === foundEntries.length - 1
                })
            }
        }
        if (filteredCommands.length > 0) {
            m.push({
                "header": true,
                "title": "Commands",
                "icon": "terminal"
            })
            for (let i = 0; i < filteredCommands.length; i++) {
                const c = filteredCommands[i]
                m.push({
                    "header": false,
                    "kind": "cmd",
                    "name": c.name,
                    "iconText": c.icon,
                    "subtitle": c.description || "",
                    "cmd": c,
                    "groupFirst": i === 0,
                    "groupLast": i === filteredCommands.length - 1
                })
            }
        }
        unifiedModel = m
        list.currentIndex = firstSelectable()
        if (list.currentIndex >= 0)
            list.positionViewAtIndex(0, ListView.Beginning)
    }

    // View contract entry point — re-filter from the current filterText.
    // When no search query is active, bypass filtering/command logic and restore
    // the cached default application list immediately.
    function refresh() {
        if (filterText.trim().length === 0) {
            filteredCommands = []
            foundEntries = []
            if (defaultAppModel.length === 0)
                buildDefaultAppModel()
            unifiedModel = defaultAppModel
            list.currentIndex = firstSelectable()
            if (list.currentIndex >= 0)
                list.positionViewAtIndex(0, ListView.Beginning)
            return
        }

        filterApps()
        filterCommands()
        rebuildModel()
    }

    function dismiss() {
        searchDebounceTimer.stop()
    }

    onFilterTextChanged: searchDebounceTimer.restart()
    implicitHeight: (unifiedModel.length === 0 && filterText.length > 0) ? noResultsText.height : list.height

    // Debounces keystrokes before re-filtering.
    Timer {
        id: searchDebounceTimer

        interval: 60
        onTriggered: root.refresh()
    }

    Connections {
        function onApplicationsChanged() {
            root.defaultAppModel = []
            if (root.filterText.trim().length === 0)
                root.refresh()
        }

        target: DesktopEntries
    }

    // Categorized results: Applications section, then Commands section.
    LauncherList {
        id: list

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        maxVisibleItems: root.maxVisibleItems
        model: root.unifiedModel

        delegate: Item {
            id: rowItem

            required property int index
            required property var modelData

            width: ListView.view.width
            height: rowItem.modelData.header ? Theming.iconSizeXl : list.rowHeight

            // Section header — app/command group label, non-interactive.
            // Anchored (not layout) so it stays flush with the row content.
            MatusIcon {
                id: headerIcon

                visible: rowItem.modelData.header
                anchors.left: parent.left
                anchors.leftMargin: Theming.spacingMd
                anchors.verticalCenter: parent.verticalCenter
                text: rowItem.modelData.icon || ""
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityNearFull)
                font.pixelSize: Theming.iconSizeLg
            }

            MatusText {
                visible: rowItem.modelData.header
                anchors.left: headerIcon.right
                anchors.leftMargin: Theming.spacingSm
                anchors.verticalCenter: parent.verticalCenter
                text: rowItem.modelData.title || ""
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityNearFull)
                size: Theming.fontSizeSmallie
                weight: MatusText.Weight.DemiBold
            }

            ResultRow {
                visible: !rowItem.modelData.header
                index: rowItem.index
                modelData: rowItem.modelData
                list: list
                iconSource: rowItem.modelData.kind === "app" ? (rowItem.modelData.entry && rowItem.modelData.entry.icon ? Quickshell.iconPath(rowItem.modelData.entry.icon, true) : "") : ""
                iconText: rowItem.modelData.kind === "cmd" ? (rowItem.modelData.iconText || "") : ""
                subtitleText: rowItem.modelData.subtitle || ""
            }
        }
    }

    // Empty state when a query matches nothing.
    MatusText {
        id: noResultsText

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        height: list.rowHeight
        visible: root.unifiedModel.length === 0 && root.filterText.length > 0
        text: root.commandMode ? "No commands found" : "No results found"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        size: Theming.fontSizeNormal
        weight: MatusText.Weight.DemiBold
        horizontalAlignment: Text.AlignHCenter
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
        readonly property bool _selected: Boolean(row.list && row.index === row.list.currentIndex)
        readonly property bool _accentSelected: _selected && MatusConfig.launcher.style !== "simple"

        width: row.list ? row.list.width : 0
        height: row.list ? row.list.rowHeight : Math.round(52 * Theming.paddingMultiplier)

        // Selection / hover / press background.
        LauncherRowBackground {
            index: row.index
            currentIndex: row.list ? row.list.currentIndex : -1
            hovered: rowMouse.containsMouse
            pressed: rowMouse.pressed
            groupFirst: Boolean(row.modelData && row.modelData.groupFirst)
            groupLast: Boolean(row.modelData && row.modelData.groupLast)
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theming.spacingMd
            anchors.rightMargin: Theming.spacingMd
            spacing: Theming.spacingMd

            // App icon or command symbol
            Image {
                source: row.iconSource
                Layout.preferredWidth: Theming.iconSizeXl
                Layout.preferredHeight: Theming.iconSizeXl
                sourceSize: Qt.size(Math.round(Theming.iconSizeXl * Screen.devicePixelRatio), Math.round(Theming.iconSizeXl * Screen.devicePixelRatio))
                fillMode: Image.PreserveAspectFit
                mipmap: true
                asynchronous: true
                visible: source.toString() !== ""
                Layout.alignment: Qt.AlignVCenter
            }

            MatusIcon {
                text: row.iconText
                color: row._accentSelected ? Theming.primaryOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                font.pixelSize: Theming.iconSizeLg
                visible: text !== ""
                Layout.alignment: Qt.AlignVCenter
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 0

                // Name and subtitle
                MatusText {
                    text: row.modelData ? (row.modelData.name || "") : ""
                    color: row._accentSelected ? Theming.primaryOn : Theming.surfaceOn
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.DemiBold
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                MatusText {
                    text: row.subtitleText
                    color: row._accentSelected ? Theming.withAlpha(Theming.primaryOn, Theming.opacitySecondary) : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    size: Theming.fontSizeSmall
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
                    row.list.currentIndex = row.index
                root.activateCurrent()
            }
            onPositionChanged: function (mouse) {
                var globalPos = mapToGlobal(mouse.x, mouse.y)
                if (globalPos.x === root.lastCursorPos.x && globalPos.y === root.lastCursorPos.y)
                    return
                root.lastCursorPos = globalPos
                if (row.list && row.list.currentIndex !== row.index)
                    row.list.currentIndex = row.index
            }
        }
    }
}
