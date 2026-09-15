pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Modules.Drawers.Widgets.Launcher.Views

// Launcher body: search field, apps/command mode switching, and the Loader
// hosting the active view.
//
// View contract — every command view (see LauncherCommands.qml) must:
//   - declare `filterText` (driven by the search text) and `implicitHeight`
//   - emit `closeRequested` when an entry is activated
//   - implement `refresh()` (re-filter from the current filterText); when
//     list-based, also `selectUp()`/`selectDown()`/`activateCurrent()`
//   - optionally implement `deleteCurrent()`, `cycleSourceIndex(delta)` (←/→
//     source-colour cycling, wallpaper carousel) and emit `commandActivated(cmd)`
Item {
    id: root

    // --- Public API ---
    property var decodedImages: ({}) // Shared decoded-image cache
    property string mode: "apps"
    property Component appView: AppView {} // default view for the launcher is AppView

    // --- Local State ---
    // Guards searchField.onTextChanged while a mode is switching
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

    function switchToAppsMode(isOpening) {
        playViewAnims();
        modeSwitching = true;
        mode = "apps";
        searchField.text = "";
        commandLoader.sourceComponent = appView;
        if (!commandLoader.active)
            commandLoader.active = true;
        activeCommand = null;
        commandFilterText = "";
        modeSwitching = false;
        if (isOpening && commandLoader.item && commandLoader.item.refresh) {
            // Force an instant refresh so a reused AppView doesn't height-jump on open.
            commandLoader.item.refresh();
        }
    }

    function switchToCommandMode(cmd, initialText, isOpening) {
        playViewAnims();
        modeSwitching = true;
        mode = cmd.name;
        searchField.text = initialText || "";
        activeCommand = cmd;
        commandFilterText = initialText || "";
        commandLoader.sourceComponent = cmd.view;
        if (!commandLoader.active)
            commandLoader.active = true;
        modeSwitching = false;
        if (isOpening && commandLoader.item && commandLoader.item.refresh) {
            // Force an instant refresh so a reused view doesn't height-jump on open.
            commandLoader.item.refresh();
        }
        MatusLogger.log("Launcher", "Activated command: " + cmd.name);
    }

    // Command chosen from the ">suggestion" list — action commands run and
    // close the launcher; view commands switch into their view.
    function handleCommandActivated(cmd) {
        if (cmd.action) {
            cmd.action();
            closeRequested();
            return;
        }
        switchToCommandMode(cmd, "");
    }

    // --- Public Entry Points ---
    function openCommand(commandName, initialText, isOpening) {
        const cmd = LauncherCommands.byName(commandName);
        if (cmd && cmd.view)
            switchToCommandMode(cmd, initialText || "", isOpening);
    }

    function reset(isOpening) {
        switchToAppsMode(isOpening);
    }

    function forceSearchFocus() {
        searchField.forceActiveFocus();
    }

    function cycleMode(forward) {
        // Only view commands are cycle-able modes — action commands have no view.
        const modes = ["apps"].concat(LauncherCommands.commands.filter(c => c.view).map(c => c.name));
        let currentIdx = modes.indexOf(activeCommand ? activeCommand.name : (mode === "commands" ? "apps" : mode));
        if (currentIdx === -1)
            currentIdx = 0;
        const nextIdx = (currentIdx + (forward ? 1 : -1) + modes.length) % modes.length;
        const nextMode = modes[nextIdx];

        if (nextMode === "apps")
            switchToAppsMode();
        else
            openCommand(nextMode, "");
    }

    // Deletes the currently selected entry (delegated to the active view).
    function deleteCurrentEntry() {
        if (activeCommand && commandLoader.item && commandLoader.item.deleteCurrent) {
            commandLoader.item.deleteCurrent();
            return true;
        }
        return false;
    }

    // Asks the active view to revert its live wallpaper preview (launcher
    // closing without a selection; view swap is covered by onDestruction).
    function stopPreview() {
        if (commandLoader.item && commandLoader.item.stopPreview)
            commandLoader.item.stopPreview();
    }

    Keys.onDownPressed: function (event) {
        if (commandLoader.item && commandLoader.item.selectDown) {
            commandLoader.item.selectDown();
        }
        event.accepted = true;
    }

    Keys.onUpPressed: function (event) {
        if (commandLoader.item && commandLoader.item.selectUp) {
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

    // ←/→: source-colour cycling in views that support it (wallpaper
    // carousel); only active when search input is empty and no modifiers held.
    Keys.onLeftPressed: function (event) {
        if (event.modifiers === Qt.NoModifier && searchField.text.length === 0 && commandLoader.item && commandLoader.item.cycleSourceIndex)
            event.accepted = commandLoader.item.cycleSourceIndex(-1);
    }

    Keys.onRightPressed: function (event) {
        if (event.modifiers === Qt.NoModifier && searchField.text.length === 0 && commandLoader.item && commandLoader.item.cycleSourceIndex)
            event.accepted = commandLoader.item.cycleSourceIndex(1);
    }

    Component.onDestruction: {
        Quickshell.execDetached(["sh", "-c", "rm -rf /tmp/matushell/cliphist-image/"]);
    }

    // Wide views (e.g. the wallpaper carousel) widen the drawer past the
    // dock-panel default; views without implicitWidth keep the current width.
    implicitWidth: {
        let w = Theming.dockPanelWidth - 2 * Theming.panelPaddingLg;
        if (commandLoader.active && commandLoader.item && commandLoader.item.implicitWidth > w)
            w = commandLoader.item.implicitWidth;
        return w;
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
            visible: root.mode === "wallpaper"
            key: "←→"
            label: "Colour"
        }

        KeyHint {
            key: "Enter"
            label: root.activeCommand ? (root.mode === "wallpaper" ? "Apply" : "Copy") : (root.mode === "commands" ? "Select" : "Open")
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
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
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
            const matched = LauncherCommands.matchShorthand(text);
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
            if (commandLoader.item && commandLoader.item.activateCurrent) {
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

        // Delete/Right: remove the selected entry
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
            morphShape: root.activeCommand ? root.activeCommand.shape : LauncherCommands.defaultShape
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
            if (item.commandActivated) {
                item.commandActivated.connect(function (cmd) {
                    root.handleCommandActivated(cmd);
                });
            }
            // Optional back-reference for views needing shared launcher state
            // (ClipboardView reads/writes decodedImages through it).
            if (typeof item.launcherContent !== "undefined")
                item.launcherContent = root;
            item.closeRequested.connect(root.closeRequested);
            if (item.refresh)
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
