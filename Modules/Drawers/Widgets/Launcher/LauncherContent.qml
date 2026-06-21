pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Core

Item {
    id: root

    property var foundEntries: DesktopEntries.applications.values
    property var decodedImages: ({})
    property int maxVisibleItems: 8
    property string mode: "apps"
    property bool _modeSwitching: false
    property bool animateHeight: true

    property var commands: [
        {
            "name": "clipboard",
            "description": "Browse clipboard history",
            "icon": "content_paste",
            "placeholder": "Search clipboard...",
            "source": "Commands/ClipboardView.qml",
            "shorthands": ["clip", "clipboard"]
        },
        {
            "name": "emoji",
            "description": "Search and copy emojis",
            "icon": "mood",
            "placeholder": "Search emojis...",
            "source": "Commands/EmojiView.qml",
            "shorthands": ["emoji"]
        },
        {
            "name": "calculator",
            "description": "Evaluate math expressions",
            "icon": "calculate",
            "placeholder": "Type a math expression...",
            "source": "Commands/CalculatorView.qml",
            "shorthands": ["calc", "calculator"]
        }
    ]
    property var filteredCommands: []
    property var _activeCommand: null
    property string _commandFilterText: ""

    signal closeRequested()

    function updateFoundEntries() {
        var query = searchField.text.toLowerCase().trim()
        if (query.length === 0) {
            foundEntries = DesktopEntries.applications.values // ponytail: no need to slice to 50, QML ListView lazily instantiates items
        } else {
            var results = []
            var source = DesktopEntries.applications.values
            for (var i = 0; i < source.length; i++) {
                var e = source[i]
                var name = e.name.toLowerCase()
                var genericName = (e.genericName || "").toLowerCase()
                var keywords = (e.keywords || []).join(" ").toLowerCase()
                if (name.indexOf(query) !== -1 || genericName.indexOf(query) !== -1 || keywords.indexOf(query) !== -1) {
                    results.push(e)
                    if (results.length >= 50) break
                }
            }
            foundEntries = results
        }
        entriesList.currentIndex = foundEntries.length > 0 ? 0 : -1
        entriesList.positionViewAtIndex(0, ListView.Beginning)
    }

    function launchCurrent() {
        if (entriesList.currentIndex >= 0 && entriesList.currentIndex < entriesList.count) {
            var entry = entriesList.model[entriesList.currentIndex]
            if (entry) {
                entry.execute()
                MatusLogger.log("Launcher", "Launched: " + entry.name)
                root.closeRequested()
            }
        }
    }

    function _updateCommandSuggestions() {
        var text = searchField.text
        var query = text.length > 0 && text.charAt(0) === '>' ? text.substring(1).toLowerCase().trim() : ""
        filteredCommands = commands.filter(function(c) {
            var nameMatch = c.name.toLowerCase().indexOf(query) !== -1
            var shorthandMatch = (c.shorthands || []).some(function(s) {
                return s.toLowerCase().indexOf(query) !== -1
            })
            return nameMatch || shorthandMatch
        })
        commandList.currentIndex = filteredCommands.length > 0 ? 0 : -1
    }

    function _activateCommand() {
        if (commandList.currentIndex >= 0 && commandList.currentIndex < filteredCommands.length) {
            var cmd = filteredCommands[commandList.currentIndex]
            _switchToCommandMode(cmd, "")
        }
    }

    function _switchToAppsMode() {
        _modeSwitching = true
        mode = "apps"
        searchField.text = ""
        commandLoader.source = ""
        commandLoader.active = false
        _activeCommand = null
        _commandFilterText = ""
        _modeSwitching = false
        foundEntries = []
        repopulateTimer.start()
    }

    function _switchToCommandMode(cmd, initialText) {
        _modeSwitching = true
        mode = cmd.name
        searchField.text = initialText || ""
        _activeCommand = cmd
        _commandFilterText = initialText || ""
        commandLoader.source = cmd.source
        if (!commandLoader.active)
            commandLoader.active = true
        _modeSwitching = false
        MatusLogger.log("Launcher", "Activated command: " + cmd.name)
    }

    function openCommand(commandName, initialText) {
        var cmd = null
        for (var i = 0; i < commands.length; i++) {
            if (commands[i].name === commandName) {
                cmd = commands[i]
                break
            }
        }
        if (!cmd)
            return

        _switchToCommandMode(cmd, initialText || "")
    }

    function _matchCommandShorthand(text) {
        if (!text || text.charAt(0) !== '>')
            return null

        for (var i = 0; i < commands.length; i++) {
            var cmd = commands[i]
            var shorthands = cmd.shorthands || [cmd.name]
            for (var j = 0; j < shorthands.length; j++) {
                var prefix = ">" + shorthands[j]
                if (text.indexOf(prefix) !== 0)
                    continue

                var nextChar = text.length > prefix.length ? text.charAt(prefix.length) : ""
                var shouldSwitch = nextChar === "" || nextChar === " " || /[0-9().,+\-*/%^]/.test(nextChar)
                if (!shouldSwitch)
                    continue

                var expr = text.substring(prefix.length)
                if (expr.indexOf(" ") === 0)
                    expr = expr.substring(1)
                return {
                    "command": cmd,
                    "arg": expr
                }
            }
        }

        return null
    }

    function reset() {
        _modeSwitching = true
        searchField.text = ""
        entriesList.currentIndex = -1
        commandList.currentIndex = -1
        mode = "apps"
        filteredCommands = []
        commandLoader.source = ""
        commandLoader.active = false
        _activeCommand = null
        _commandFilterText = ""
        _modeSwitching = false
        foundEntries = []
        repopulateTimer.start()
    }

    function forceSearchFocus() {
        searchField.forceActiveFocus()
    }

    function cycleMode(forward) {
        var modes = ["apps"].concat(commands.map(function(c) { return c.name }))
        var currentIdx = modes.indexOf(_activeCommand ? _activeCommand.name : (mode === "commands" ? "apps" : mode))
        if (currentIdx === -1)
            currentIdx = 0
        var dir = forward ? 1 : -1
        var nextIdx = (currentIdx + dir + modes.length) % modes.length
        var nextMode = modes[nextIdx]

        if (nextMode === "apps") {
            _switchToAppsMode()
        } else {
            var cmd = null
            for (var i = 0; i < commands.length; i++) {
                if (commands[i].name === nextMode) {
                    cmd = commands[i]
                    break
                }
            }
            if (cmd)
                _switchToCommandMode(cmd, "")
        }
    }

    implicitHeight: {
        var contentH = 0
        if (_activeCommand) {
            if (commandLoader.active && commandLoader.item)
                contentH = commandLoader.item.implicitHeight + Theming.spacingMd
        } else if (mode === "commands") {
            if (filteredCommands.length > 0)
                contentH = commandSuggestionsRect.height + Theming.spacingMd
        } else if (root.foundEntries.length > 0) {
            contentH = resultsRect.height + Theming.spacingMd
        } else if (searchField.text.length > 0) {
            contentH = noResultsText.height + Theming.spacingMd
        }

        return contentH + searchField.height + controlHints.height + Theming.spacing
    }

    Keys.onDownPressed: function(event) {
        if (_activeCommand) {
            if (commandLoader.item && typeof commandLoader.item.selectDown === "function")
                commandLoader.item.selectDown()
        } else if (mode === "commands") {
            if (commandList.count > 0) {
                commandList.incrementCurrentIndex()
                commandList.positionViewAtIndex(commandList.currentIndex, ListView.Contain)
            }
        } else {
            if (entriesList.count > 0) {
                entriesList.incrementCurrentIndex()
                entriesList.positionViewAtIndex(entriesList.currentIndex, ListView.Contain)
            }
        }
        event.accepted = true
    }

    Keys.onUpPressed: function(event) {
        if (_activeCommand) {
            if (commandLoader.item && typeof commandLoader.item.selectUp === "function")
                commandLoader.item.selectUp()
        } else if (mode === "commands") {
            if (commandList.count > 0) {
                commandList.decrementCurrentIndex()
                commandList.positionViewAtIndex(commandList.currentIndex, ListView.Contain)
            }
        } else {
            if (entriesList.count > 0) {
                entriesList.decrementCurrentIndex()
                entriesList.positionViewAtIndex(entriesList.currentIndex, ListView.Contain)
            }
        }
        event.accepted = true
    }

    Keys.onEscapePressed: function(event) {
        if (_activeCommand || mode === "commands") {
            _switchToAppsMode()
            event.accepted = true
        }
    }

    Keys.onRightPressed: function(event) {
        if (_activeCommand && commandLoader.item && typeof commandLoader.item.deleteCurrent === "function") {
            commandLoader.item.deleteCurrent()
            event.accepted = true
        }
    }

    Component.onDestruction: {
        Quickshell.execDetached(["sh", "-c", "rm -rf /tmp/matushell/cliphist-image/"])
    }

    Timer {
        id: repopulateTimer

        // on every open we repopulate app list to get the bouncy repopulate animation
        interval: Theming.motionDurationFastSpatial * 0.15
        onTriggered: {
            root.foundEntries = DesktopEntries.applications.values
            // Re-enable height animations after repopulation — future interactions
            // (typing, mode switching) will animate smoothly.
            root.animateHeight = true
        }
    }

    Timer {
        id: searchDebounceTimer

        interval: 60
        onTriggered: {
            if (root.mode === "commands") {
                root._updateCommandSuggestions()
            } else if (root.mode === "apps") {
                root.updateFoundEntries()
            }
        }
    }

    // Bottom row of navigation/action hints.
    Row {
        id: controlHints

        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        height: Theming.fontSizeHuge // 22 scales correctly with font size
        spacing: Theming.spacingLg

        Row {
            spacing: Theming.spacingSm
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                width: navKeyLabel.implicitWidth + Theming.spacing
                height: navKeyLabel.implicitHeight + 2
                radius: Theming.radiusTrack
                color: Theming.withAlpha(Theming.surfaceOn, 0.06)
                border.color: Theming.withAlpha(Theming.surfaceOn, 0.1)
                border.width: 1
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    id: navKeyLabel

                    anchors.centerIn: parent
                    text: "↑↓"
                    font.family: Theming.fontFamilyMono
                    font.pixelSize: Theming.fontSizeSmallest
                    font.weight: Theming.fontWeightBold
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Navigate"
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmaller
                font.weight: Theming.fontWeightMedium
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            }
        }

        Row {
            spacing: Theming.spacingSm
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                width: enterKeyLabel.implicitWidth + Theming.spacing
                height: enterKeyLabel.implicitHeight + 2
                radius: Theming.radiusTrack
                color: Theming.withAlpha(Theming.surfaceOn, 0.06)
                border.color: Theming.withAlpha(Theming.surfaceOn, 0.1)
                border.width: 1
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    id: enterKeyLabel

                    anchors.centerIn: parent
                    text: "Enter"
                    font.family: Theming.fontFamilyMono
                    font.pixelSize: Theming.fontSizeSmallest
                    font.weight: Theming.fontWeightBold
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: {
                    if (root._activeCommand)
                        return "Copy"
                    if (root.mode === "commands")
                        return "Select"
                    return "Open"
                }
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmaller
                font.weight: Theming.fontWeightMedium
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            }
        }

        Row {
            spacing: Theming.spacingSm
            anchors.verticalCenter: parent.verticalCenter

            Rectangle {
                width: tabKeyLabel.implicitWidth + Theming.spacing
                height: tabKeyLabel.implicitHeight + 2
                radius: Theming.radiusTrack
                color: Theming.withAlpha(Theming.surfaceOn, 0.06)
                border.color: Theming.withAlpha(Theming.surfaceOn, 0.1)
                border.width: 1
                anchors.verticalCenter: parent.verticalCenter

                Text {
                    id: tabKeyLabel

                    anchors.centerIn: parent
                    text: "Tab"
                    font.family: Theming.fontFamilyMono
                    font.pixelSize: Theming.fontSizeSmallest
                    font.weight: Theming.fontWeightBold
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Switch View"
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmaller
                font.weight: Theming.fontWeightMedium
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            }
        }
    }

    // Primary search input — drives app results, command suggestions (>) and shorthand switching.
    TextField {
        id: searchField

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: controlHints.top
        anchors.bottomMargin: Theming.spacing
        height: Theming.rowHeight // search should be slightly shorter than entries for better visual hierarchy
        placeholderText: {
            if (mode === "commands")
                return "Type a command..."

            if (_activeCommand && _activeCommand.placeholder)
                return _activeCommand.placeholder

            return "Search applications..."
        }
        placeholderTextColor: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        color: Theming.surfaceOn
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.weight: Theming.fontWeightDemiBold
        verticalAlignment: Text.AlignVCenter
        leftPadding: Theming.spacingMd + Theming.iconSizeLg + Theming.spacing
        rightPadding: Theming.spacingMd
        selectedTextColor: Theming.primaryOn
        selectionColor: Theming.primary
        background: Rectangle {
            radius: Theming.radius
            color: searchField.activeFocus ? Theming.surfaceContainerHighest : Theming.surfaceContainerHigh

            Behavior on color {
                ColorAnimation {
                    duration: Theming.plainDurationShort3
                }
            }
        }
        onTextChanged: {
            if (_modeSwitching)
                return

            var text = searchField.text
            if (_activeCommand) {
                _commandFilterText = text
                return
            }
            var matched = _matchCommandShorthand(text)
            if (matched) {
                _switchToCommandMode(matched.command, matched.arg)
                return
            }
            if (text.length > 0 && text.charAt(0) === '>') {
                if (mode !== "commands")
                    mode = "commands"

                _updateCommandSuggestions()
            } else {
                if (mode !== "apps")
                    mode = "apps"

                searchDebounceTimer.restart()
            }
        }
        onAccepted: {
            if (mode === "commands") {
                _activateCommand()
            } else if (_activeCommand) {
                if (commandLoader.item)
                    commandLoader.item.activateCurrent()
            } else {
                launchCurrent()
            }
        }

        Keys.onTabPressed: function(event) {
            root.cycleMode(true)
            event.accepted = true
        }
        Keys.onBacktabPressed: function(event) {
            root.cycleMode(false)
            event.accepted = true
        }
        Keys.onEscapePressed: function(event) {
            if (mode === "apps") {
                root.closeRequested()
                event.accepted = true
            } else {
                event.accepted = false
            }
        }

        // Contextual search/mode icon
        Text {
            id: searchIcon

            anchors.left: parent.left
            anchors.leftMargin: Theming.spacingMd
            anchors.verticalCenter: parent.verticalCenter
            text: {
                if (root._activeCommand)
                    return root._activeCommand.icon

                if (root.mode === "commands")
                    return "terminal"

                return "search"
            }
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.iconSizeLg
            color: searchField.activeFocus ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)

            Behavior on color {
                ColorAnimation {
                    duration: Theming.plainDurationShort3
                }
            }
        }
    }

    // App results container — clips a ListView of matching desktop entries.
    Rectangle {
        id: resultsRect

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: searchField.top
        anchors.bottomMargin: Theming.spacingMd
        height: Math.min(root.maxVisibleItems * Theming.rowHeightTall, entriesList.contentHeight)
        visible: root.mode === "apps" && resultsRect.height > 0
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

        // Scrollable list of application results.
        ListView {
            id: entriesList

            anchors.fill: parent
            model: root.foundEntries
            currentIndex: -1
            clip: true
            spacing: 0
            highlightMoveDuration: Theming.plainDurationShort2
            highlightMoveVelocity: -1

            // Single app result row — icon, name, generic name.
            delegate: Item {
                id: entryDelegate

                required property int index
                required property DesktopEntry modelData

                width: ListView.view.width
                height: Theming.rowHeightTall

                // Selection / hover background tint.
                Rectangle {
                    id: entryBg

                    anchors.fill: parent
                    anchors.margins: 1
                    radius: Theming.radiusSm
                    color: {
                        if (entryMouseArea.pressed)
                            return Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress)

                        if (entryDelegate.index === entriesList.currentIndex)
                            return Theming.withAlpha(Theming.primary, Theming.opacityHover)

                        if (entryMouseArea.containsMouse)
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

                    Image {
                        source: entryDelegate.modelData ? Quickshell.iconPath(entryDelegate.modelData.icon, true) : ""
                        sourceSize.width: Theming.iconSizeLg
                        sourceSize.height: Theming.iconSizeLg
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
                            font.weight: Theming.fontWeightDemiBold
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
                        entriesList.currentIndex = entryDelegate.index
                        root.launchCurrent()
                    }
                    onEntered: {
                        entriesList.currentIndex = entryDelegate.index
                    }
                }
            }
        }
    }

    // Empty state label when search yields no matches.
    Text {
        id: noResultsText

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: searchField.top
        anchors.bottomMargin: Theming.spacingMd
        height: Theming.rowHeightTall
        visible: root.mode === "apps" && root.foundEntries.length === 0 && searchField.text.length > 0
        text: "No applications found"
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.weight: Theming.fontWeightDemiBold
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }

    // Command suggestion container — shows available commands when user types ">".
    Rectangle {
        id: commandSuggestionsRect

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: searchField.top
        anchors.bottomMargin: Theming.spacingMd
        height: Math.min(root.maxVisibleItems * Theming.rowHeightTall, commandList.contentHeight)
        visible: root.mode === "commands" && commandSuggestionsRect.height > 0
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

        // Scrollable list of matching commands.
        ListView {
            id: commandList

            anchors.fill: parent
            model: root.filteredCommands
            currentIndex: -1
            clip: true
            spacing: 0
            highlightMoveDuration: Theming.plainDurationShort2
            highlightMoveVelocity: -1

            // Single command suggestion row — icon, name, description.
            delegate: Item {
                id: cmdDelegate

                required property int index
                required property var modelData

                width: ListView.view.width
                height: Theming.rowHeightTall

                // Selection / hover background tint.
                Rectangle {
                    id: cmdBg

                    anchors.fill: parent
                    anchors.margins: 1
                    radius: Theming.radiusSm
                    color: {
                        if (cmdMouseArea.pressed)
                            return Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress)

                        if (cmdDelegate.index === commandList.currentIndex)
                            return Theming.withAlpha(Theming.primary, Theming.opacityHover)

                        if (cmdMouseArea.containsMouse)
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
                            font.weight: Theming.fontWeightDemiBold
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
                        commandList.currentIndex = cmdDelegate.index
                        root._activateCommand()
                    }
                    onEntered: {
                        commandList.currentIndex = cmdDelegate.index
                    }
                }
            }
        }
    }

    // Dynamically loads the active command view (clipboard, calculator, emoji).
    Loader {
        id: commandLoader

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: searchField.top
        anchors.bottomMargin: Theming.spacingMd
        active: false
        visible: active && item !== null
        height: active && item ? item.implicitHeight : 0

        onLoaded: {
            item.filterText = Qt.binding(function() {
                return root._commandFilterText
            })
            // Propagate animateHeight to command views so their height Behaviors
            // are also suppressed during open. See docs/ui/motion-and-shapes.md section 5.6
            item.animateHeight = Qt.binding(function() {
                return root.animateHeight
            })
            // Pass a reference to LauncherContent so ClipboardView can read/write
            // the persistent image cache maps that survive view recycling.
            if (typeof item.launcherContent !== "undefined")
                item.launcherContent = root
            item.closeRequested.connect(root.closeRequested)
            if (typeof item.refresh === "function")
                item.refresh()
        }
    }
}
