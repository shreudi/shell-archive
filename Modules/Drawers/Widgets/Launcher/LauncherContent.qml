pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Drawers.Widgets.Launcher.Components as LauncherComp  // scanner anchor: loaded dynamically via Loader (IGNORE UNUSED IMPORTS)
import qs.Modules.Drawers.Widgets.Launcher.Views as LauncherViews  // scanner anchor: loaded dynamically via Loader source strings (IGNORE UNUSED IMPORTS)

// Launcher body: search field, apps/command mode switching, and the Loader
// hosting the active view (apps, clipboard, emoji, calculator).
Item {
    id: root

    // --- Public API ---
    // Shared decoded-image cache — lives here so paths survive view recycling
    // (commandLoader unload/reload); ClipboardView reads/writes it.
    property var decodedImages: ({})
    property string mode: "apps"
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

    // --- Local State ---
    // Guards searchField.onTextChanged while a mode switching
    property bool modeSwitching: false
    property var activeCommand: null
    property string commandFilterText: ""

    signal closeRequested

    // --- Mode Switching ---
    function playViewAnims() {
        headerAnim.reset();
        listAnim.reset();
        headerAnim.start();
        listAnim.start();
    }

    // Per-mode shape for the search icon — the shape plugin's built-in 350ms
    // morph animates the transition on every mode switch.
    function iconShapeFor(name) {
        switch (name) {
        case "clipboard":
            return MaterialShape.Shape.Ghostish;
        case "emoji":
            return MaterialShape.Shape.Sunny;
        case "calculator":
            return MaterialShape.Shape.PixelCircle;
        default:
            return MaterialShape.Shape.Cookie6Sided;
        }
    }

    function switchToAppsMode(isOpening) {
        playViewAnims();
        modeSwitching = true;
        mode = "apps";
        searchField.text = "";
        commandLoader.source = "Views/AppView.qml";
        if (!commandLoader.active)
            commandLoader.active = true;
        activeCommand = null;
        commandFilterText = "";
        modeSwitching = false;
        if (isOpening && commandLoader.item && typeof commandLoader.item.updateFoundEntries === "function") {
            // Force an instant refresh so a reused AppView doesn't height-jump on open.
            commandLoader.item.updateFoundEntries();
        }
    }

    function switchToCommandMode(cmd, initialText, isOpening) {
        playViewAnims();
        modeSwitching = true;
        mode = cmd.name;
        searchField.text = initialText || "";
        activeCommand = cmd;
        commandFilterText = initialText || "";
        commandLoader.source = cmd.source;
        if (!commandLoader.active)
            commandLoader.active = true;
        modeSwitching = false;
        if (isOpening && commandLoader.item) {
            // Force an instant refresh so a reused view doesn't height-jump on open.
            if (typeof commandLoader.item.updateFilteredEntries === "function")
                commandLoader.item.updateFilteredEntries();
            else if (typeof commandLoader.item.updateFilteredEmojis === "function")
                commandLoader.item.updateFilteredEmojis();
        }
        MatusLogger.log("Launcher", "Activated command: " + cmd.name);
    }

    // Detects ">shorthand [arg]" input and maps it to the matching command.
    function matchCommandShorthand(text) {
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
                // Only switch when the prefix ends the text, hits a space, or
                // starts a math char (so ">calc" doesn't hijack ">calculator").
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

    // --- Public Entry Points ---
    function openCommand(commandName, initialText, isOpening) {
        let cmd = null;
        for (let i = 0; i < commands.length; i++) {
            if (commands[i].name === commandName) {
                cmd = commands[i];
                break;
            }
        }
        if (cmd)
            switchToCommandMode(cmd, initialText || "", isOpening);
    }

    function reset(isOpening) {
        switchToAppsMode(isOpening);
    }

    function forceSearchFocus() {
        searchField.forceActiveFocus();
    }

    function cycleMode(forward) {
        const modes = ["apps"].concat(commands.map(function (c) {
            return c.name;
        }));
        let currentIdx = modes.indexOf(activeCommand ? activeCommand.name : (mode === "commands" ? "apps" : mode));
        if (currentIdx === -1)
            currentIdx = 0;
        const nextIdx = (currentIdx + (forward ? 1 : -1) + modes.length) % modes.length;
        const nextMode = modes[nextIdx];

        if (nextMode === "apps") {
            switchToAppsMode();
        } else {
            let cmd = null;
            for (let i = 0; i < commands.length; i++) {
                if (commands[i].name === nextMode) {
                    cmd = commands[i];
                    break;
                }
            }
            if (cmd)
                switchToCommandMode(cmd, "");
        }
    }

    // to delete current selected entry
    function deleteCurrentEntry() {
        if (activeCommand && commandLoader.item && typeof commandLoader.item.deleteCurrent === "function") {
            commandLoader.item.deleteCurrent();
            return true;
        }
        return false;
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
        if (activeCommand || mode === "commands") {
            switchToAppsMode();
            event.accepted = true;
        }
    }

    Component.onDestruction: {
        Quickshell.execDetached(["sh", "-c", "rm -rf /tmp/matushell/cliphist-image/"]);
    }

    implicitHeight: {
        let contentH = 0;
        if (commandLoader.active && commandLoader.item)
            contentH = commandLoader.item.implicitHeight + Theming.spacingMd;

        return contentH + searchField.height + controlHints.height + Theming.spacing;
    }

    // Bottom row of navigation/action hints.
    Row {
        id: controlHints

        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        height: Theming.fontSizeHuge // hint chips scale with font size, not spacing
        spacing: Theming.spacingLg

        KeyHint {
            key: "↑↓"
            label: "Navigate"
        }

        KeyHint {
            key: "Enter"
            label: root.activeCommand ? "Copy" : (root.mode === "commands" ? "Select" : "Open")
        }

        KeyHint {
            key: "Tab"
            label: "Switch View"
        }
    }

    // Primary search input — drives app results, command suggestions (>) and shorthand switching.
    TextField {
        id: searchField

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: controlHints.top
        anchors.bottomMargin: Theming.spacing
        height: Theming.rowHeight // search sits slightly shorter than entries for visual hierarchy
        placeholderText: {
            if (root.mode === "commands")
                return "Type a command...";

            if (root.activeCommand && root.activeCommand.placeholder)
                return root.activeCommand.placeholder;

            return "Search applications...";
        }
        placeholderTextColor: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        color: Theming.surfaceOn
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesDemiBold
        verticalAlignment: Text.AlignVCenter
        transformOrigin: Item.Left // header pop grows from the leading icon edge
        leftPadding: Math.round(52 * Theming.spacingMultiplier)
        rightPadding: Math.round(12 * Theming.spacingMultiplier)
        selectedTextColor: Theming.primaryOn
        selectionColor: Theming.primary
        background: Rectangle {
            radius: Theming.radiusLg
            color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

            Behavior on color {
                ColorAnimation {
                    duration: Theming.plainDurationShort3
                }
            }
        }
        onTextChanged: {
            if (root.modeSwitching)
                return;
            const text = searchField.text;
            if (root.activeCommand) {
                root.commandFilterText = text;
                return;
            }
            const matched = root.matchCommandShorthand(text);
            if (matched) {
                root.switchToCommandMode(matched.command, matched.arg);
                return;
            }

            root.commandFilterText = text;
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

        // To delete
        Keys.onDeletePressed: function (event) {
            event.accepted = root.deleteCurrentEntry();
        }
        Keys.onRightPressed: function (event) {
            event.accepted = root.deleteCurrentEntry();
        }

        // Contextual search/mode icon — shape morphs per active mode
        MatusIconButton {
            id: searchIcon

            anchors.left: parent.left
            anchors.leftMargin: Theming.spacingMd
            anchors.verticalCenter: parent.verticalCenter
            clickable: false
            active: true
            morphShape: iconShapeFor(root.activeCommand ? root.activeCommand.name : "")
            iconName: {
                if (root.activeCommand)
                    return root.activeCommand.icon;

                if (root.mode === "commands")
                    return "terminal";

                return "search";
            }
        }

        PopAnim {
            id: headerAnim

            target: searchField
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
        transform: Translate {
            id: listTranslate

            x: Math.round(20 * Theming.fontMultiplier)
        }

        onLoaded: {
            item.filterText = Qt.binding(function () {
                return root.commandFilterText;
            });
            if (typeof item.commandActivated === "function") {
                item.commandActivated.connect(function (cmd) {
                    root.switchToCommandMode(cmd, "");
                });
            }
            if (typeof item.launcherContent !== "undefined")
                item.launcherContent = root;
            item.closeRequested.connect(root.closeRequested);
            if (typeof item.refresh === "function")
                item.refresh();
        }

        SlideAnim {
            id: listAnim

            target: commandLoader
            slide: listTranslate
            offset: Math.round(20 * Theming.fontMultiplier)
            delayBase: 60
        }
    }

    // Keycap chip + adjacent label, e.g. [Enter] Open.
    component KeyHint: Row {
        id: hint

        required property string key
        required property string label

        spacing: Theming.spacingSm
        anchors.verticalCenter: parent.verticalCenter

        Rectangle {
            width: keyLabel.implicitWidth + Theming.spacing
            height: keyLabel.implicitHeight + 2
            radius: Theming.radiusTrack
            color: Theming.withAlpha(Theming.surfaceOn, 0.06)
            border.color: Theming.withAlpha(Theming.surfaceOn, 0.1)
            border.width: 1
            anchors.verticalCenter: parent.verticalCenter

            Text {
                id: keyLabel

                anchors.centerIn: parent
                text: hint.key
                font.family: Theming.fontFamilyMono
                font.pixelSize: Theming.fontSizeSmallest
                font.weight: Theming.fontWeightBold
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: hint.label
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSmaller
            font.variableAxes: Theming.fontAxesMedium
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        }
    }
}
