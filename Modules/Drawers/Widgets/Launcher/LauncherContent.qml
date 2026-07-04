pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Core
import qs.Components.Visual
import qs.Modules.Drawers.Widgets.Launcher.Components as LauncherComp  // scanner anchor: loaded dynamically via Loader (IGNORE UNUSED IMPORTS)
import qs.Modules.Drawers.Widgets.Launcher.Views as LauncherViews  // scanner anchor: loaded dynamically via Loader source strings (IGNORE UNUSED IMPORTS)

Item {
    id: root

    property var decodedImages: ({})
    property string mode: "apps"
    property bool _modeSwitching: false

    property var commands: [
        {
            "name": "clipboard",
            "description": "Browse clipboard history",
            "icon": "content_paste",
            "placeholder": "Search clipboard...",
            "source": "Views/ClipboardView.qml",
            "shorthands": ["clip", "clipboard"]
        },
        {
            "name": "emoji",
            "description": "Search and copy emojis",
            "icon": "mood",
            "placeholder": "Search emojis...",
            "source": "Views/EmojiView.qml",
            "shorthands": ["emoji"]
        },
        {
            "name": "calculator",
            "description": "Evaluate math expressions",
            "icon": "calculate",
            "placeholder": "Type a math expression...",
            "source": "Views/CalculatorView.qml",
            "shorthands": ["calc", "calculator"]
        }
    ]

    property var _activeCommand: null
    property string _commandFilterText: ""

    signal closeRequested

    function _switchToAppsMode(isOpening) {
        _modeSwitching = true;
        mode = "apps";
        searchField.text = "";
        commandLoader.source = "Views/AppView.qml";
        if (!commandLoader.active)
            commandLoader.active = true;
        _activeCommand = null;
        _commandFilterText = "";
        _modeSwitching = false;
        if (isOpening) {
            // Force instant update of AppView if it's already loaded to prevent height jump
            if (commandLoader.item && typeof commandLoader.item._updateFoundEntries === "function") {
                commandLoader.item._updateFoundEntries();
            }
        }
    }

    function _switchToCommandMode(cmd, initialText, isOpening) {
        _modeSwitching = true;
        mode = cmd.name;
        searchField.text = initialText || "";
        _activeCommand = cmd;
        _commandFilterText = initialText || "";
        commandLoader.source = cmd.source;
        if (!commandLoader.active)
            commandLoader.active = true;
        _modeSwitching = false;
        if (isOpening) {
            // Force instant update to prevent height jump on reuse
            if (commandLoader.item) {
                if (typeof commandLoader.item._updateFilteredEntries === "function")
                    commandLoader.item._updateFilteredEntries();
                else if (typeof commandLoader.item._updateFilteredEmojis === "function")
                    commandLoader.item._updateFilteredEmojis();
            }
        }
        MatusLogger.log("Launcher", "Activated command: " + cmd.name);
    }

    // ponytail: openCommand needs isOpening flag to propagate to view switch
    function openCommand(commandName, initialText, isOpening) {
        var cmd = null;
        for (let i = 0; i < commands.length; i++) {
            if (commands[i].name === commandName) {
                cmd = commands[i];
                break;
            }
        }
        if (!cmd)
            return;
        _switchToCommandMode(cmd, initialText || "", isOpening);
    }

    function _matchCommandShorthand(text) {
        if (!text || text.charAt(0) !== '>')
            return null;

        for (let i = 0; i < commands.length; i++) {
            const cmd = commands[i];
            const shorthands = cmd.shorthands || [cmd.name];
            for (let j = 0; j < shorthands.length; j++) {
                const prefix = ">" + shorthands[j];
                if (text.indexOf(prefix) !== 0)
                    continue;
                const nextChar = text.length > prefix.length ? text.charAt(prefix.length) : "";
                const shouldSwitch = nextChar === "" || nextChar === " " || /[0-9().,+\-*/%^]/.test(nextChar);
                if (!shouldSwitch)
                    continue;
                let expr = text.substring(prefix.length);
                if (expr.indexOf(" ") === 0)
                    expr = expr.substring(1);
                return {
                    "command": cmd,
                    "arg": expr
                };
            }
        }

        return null;
    }

    function reset(isOpening) {
        _switchToAppsMode(isOpening);
    }

    function forceSearchFocus() {
        searchField.forceActiveFocus();
    }

    function cycleMode(forward) {
        var modes = ["apps"].concat(commands.map(function (c) {
            return c.name;
        }));
        var currentIdx = modes.indexOf(_activeCommand ? _activeCommand.name : (mode === "commands" ? "apps" : mode));
        if (currentIdx === -1)
            currentIdx = 0;
        var dir = forward ? 1 : -1;
        var nextIdx = (currentIdx + dir + modes.length) % modes.length;
        var nextMode = modes[nextIdx];

        if (nextMode === "apps") {
            _switchToAppsMode();
        } else {
            let cmd = null;
            for (let i = 0; i < commands.length; i++) {
                if (commands[i].name === nextMode) {
                    cmd = commands[i];
                    break;
                }
            }
            if (cmd)
                _switchToCommandMode(cmd, "");
        }
    }

    implicitHeight: {
        var contentH = 0;
        if (commandLoader.active && commandLoader.item) {
            contentH = commandLoader.item.implicitHeight + Theming.spacingMd;
        }

        return contentH + searchField.height + controlHints.height + Theming.spacing;
    }

    Keys.onDownPressed: function (event) {
        if (commandLoader.item && typeof commandLoader.item.selectDown === "function") {
            commandLoader.item.selectDown();
        }
        event.accepted = true;
    }

    Keys.onUpPressed: function (event) {
        if (commandLoader.item && typeof commandLoader.item.selectUp === "function") {
            commandLoader.item.selectUp();
        }
        event.accepted = true;
    }

    Keys.onEscapePressed: function (event) {
        if (_activeCommand || mode === "commands") {
            _switchToAppsMode();
            event.accepted = true;
        }
    }

    Keys.onRightPressed: function (event) {
        if (_activeCommand && commandLoader.item && typeof commandLoader.item.deleteCurrent === "function") {
            commandLoader.item.deleteCurrent();
            event.accepted = true;
        }
    }

    Component.onDestruction: {
        Quickshell.execDetached(["sh", "-c", "rm -rf /tmp/matushell/cliphist-image/"]);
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
                font.variableAxes: Theming.fontAxesMedium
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
                        return "Copy";
                    if (root.mode === "commands")
                        return "Select";
                    return "Open";
                }
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmaller
                font.variableAxes: Theming.fontAxesMedium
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
                font.variableAxes: Theming.fontAxesMedium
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
            if (root.mode === "commands")
                return "Type a command...";

            if (root._activeCommand && root._activeCommand.placeholder)
                return root._activeCommand.placeholder;

            return "Search applications...";
        }
        placeholderTextColor: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        color: Theming.surfaceOn
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesDemiBold
        verticalAlignment: Text.AlignVCenter
        leftPadding: Theming.spacingMd + Theming.iconSizeXl + Theming.spacing
        rightPadding: Theming.spacingMd
        selectedTextColor: Theming.primaryOn
        selectionColor: Theming.primary
        background: Rectangle {
            radius: Theming.radius
            color: searchField.activeFocus ? Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency) : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

            Behavior on color {
                ColorAnimation {
                    duration: Theming.plainDurationShort3
                }
            }
        }
        onTextChanged: {
            if (root._modeSwitching)
                return;
            const text = searchField.text;
            if (root._activeCommand) {
                root._commandFilterText = text;
                return;
            }
            const matched = root._matchCommandShorthand(text);
            if (matched) {
                root._switchToCommandMode(matched.command, matched.arg);
                return;
            }

            root._commandFilterText = text;
            if (text.length > 0 && text.charAt(0) === '>') {
                if (root.mode !== "commands")
                    root.mode = "commands";
            } else {
                if (root.mode !== "apps")
                    root.mode = "apps";
            }
        }
        onAccepted: {
            if (commandLoader.item && typeof commandLoader.item.activateCurrent === "function") {
                commandLoader.item.activateCurrent();
            }
        }

        Keys.onTabPressed: function (event) {
            root.cycleMode(true);
            event.accepted = true;
        }
        Keys.onBacktabPressed: function (event) {
            root.cycleMode(false);
            event.accepted = true;
        }
        Keys.onEscapePressed: function (event) {
            if (root.mode === "apps") {
                root.closeRequested();
                event.accepted = true;
            } else {
                event.accepted = false;
            }
        }

        // Contextual search/mode icon
        MatusIcon {
            id: searchIcon

            anchors.left: parent.left
            anchors.leftMargin: Theming.spacingMd
            anchors.verticalCenter: parent.verticalCenter
            text: {
                if (root._activeCommand)
                    return root._activeCommand.icon;

                if (root.mode === "commands")
                    return "terminal";

                return "search";
            }
            font.pixelSize: Theming.iconSizeXl
            color: searchField.activeFocus ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)

            Behavior on color {
                ColorAnimation {
                    duration: Theming.plainDurationShort3
                }
            }
        }
    }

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
            item.filterText = Qt.binding(function () {
                return root._commandFilterText;
            });
            if (typeof item.commandActivated === "function") {
                item.commandActivated.connect(function (cmd) {
                    root._switchToCommandMode(cmd, "");
                });
            }
            if (typeof item.launcherContent !== "undefined")
                item.launcherContent = root;
            item.closeRequested.connect(root.closeRequested);
            if (typeof item.refresh === "function")
                item.refresh();
        }
    }
}
