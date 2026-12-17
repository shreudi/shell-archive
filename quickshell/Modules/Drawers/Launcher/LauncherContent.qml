pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Drawers.Launcher.Views

// Launcher body: search field, apps/command mode switching, and the Loader
// hosting the active view.
//
// View contract — every command view (see LauncherCommands.qml) must:
//   - declare `filterText` (driven by the search text) and `implicitHeight`
//   - emit `closeRequested` when an entry is activated
//   - implement `refresh()` (re-filter from the current filterText); when
//     list-based, also `selectUp()`/`selectDown()`/`activateCurrent()`
//   - optionally implement `deleteCurrent()`, `dismiss()` (launcher closed —
//     the instance survives the close in the retained loader, so views with
//     live side effects pause them here), `cycleSourceIndex(delta)` (←/→
//     source-colour cycling, wallpaper carousel) and emit `commandActivated(cmd)`
Item {
    id: root

    // --- Public API ---
    property var decodedImages: ({}) // Shared decoded-image cache
    property string mode: "apps"
    property Component appView: AppView {} // default view for the launcher is AppView
    property bool spotlightMode: false

    // --- Local State ---
    // Guards searchField.onTextChanged while a mode is switching
    property bool modeSwitching: false
    property var activeCommand: null
    property string commandFilterText: ""
    readonly property Loader activeLoader: {
        if (root.mode === "clipboard")
            return clipboardLoader
        if (root.mode === "emoji")
            return emojiLoader
        if (root.mode === "calculator")
            return calculatorLoader
        if (root.mode === "wallpaper")
            return wallpaperLoader
        if (root.mode === "scheme")
            return schemeLoader
        if (root.mode === "colours")
            return coloursLoader
        return appLoader
    }
    readonly property Item activeItem: activeLoader.item
    readonly property bool dockAtTop: MatusConfig.bar.position === "bottom"
    readonly property bool _simple: MatusConfig.launcher.style === "simple"
    readonly property bool _searchAtTop: dockAtTop || spotlightMode
    readonly property bool _showHints: !spotlightMode || activeCommand !== null || commandFilterText.trim().length > 0
    readonly property bool hasContent: _showHints || (activeItem !== null && activeItem.implicitHeight > 0)

    signal closeRequested

    // --- Mode Switching ---
    function cancelAllPending() {
        const loaders = [appLoader, clipboardLoader, emojiLoader, calculatorLoader, wallpaperLoader, schemeLoader, coloursLoader]
        for (let i = 0; i < loaders.length; i++) {
            const item = loaders[i].item
            if (!item)
                continue
            if (item.cancelPending)
                item.cancelPending()
            else if (item.dismiss)
                item.dismiss()
        }
    }

    function playViewAnims() {
        fieldAnim.reset()
        fieldAnim.start()
        listAnim.reset()
        listAnim.start()
    }

    function switchToAppsMode() {
        // Dismiss the outgoing view (e.g. stop a live wallpaper preview) —
        // resident loaders no longer destroy views on mode switch.
        const outgoing = root.activeItem
        playViewAnims()
        modeSwitching = true
        mode = "apps"
        if (outgoing && outgoing.dismiss && outgoing !== appLoader.item)
            outgoing.dismiss()
        searchField.text = ""
        activeCommand = null
        commandFilterText = ""
        appLoader.active = true
        modeSwitching = false
        if (appLoader.item && appLoader.item.refresh) {
            // Force an instant refresh so a reused AppView doesn't height-jump on open.
            appLoader.item.refresh()
        }
        cancelAllPending()
    }

    function switchToCommandMode(cmd, initialText, isOpening) {
        // Dismiss the outgoing view (e.g. stop a live wallpaper preview) —
        // resident loaders no longer destroy views on mode switch.
        const outgoing = root.activeItem
        playViewAnims()
        modeSwitching = true
        mode = cmd.name
        if (outgoing && outgoing.dismiss)
            outgoing.dismiss()
        searchField.text = initialText || ""
        activeCommand = cmd
        commandFilterText = initialText || ""
        const targetLoader = root.activeLoader
        targetLoader.active = true
        modeSwitching = false
        if (targetLoader.item && targetLoader.item.refresh) {
            // Force an instant refresh so a reused view doesn't height-jump on open.
            targetLoader.item.refresh()
        }
        cancelAllPending()
        MatusLogger.log("Launcher", "Activated command: " + cmd.name)
    }

    // Command chosen from the ">suggestion" list, "action" commands run and
    // close the launcher, "view" commands switch into their view.
    function handleCommandActivated(cmd) {
        if (cmd.action) {
            cmd.action()
            closeRequested()
            return
        }
        switchToCommandMode(cmd, "")
    }

    // Called by Launcher.close() — lets the active view pause live effects
    // while it sits retained-but-hidden until the next open. Search clearing
    // waits for present() (same frame as isOpen = true) so closing never
    // re-filters or rebuilds models mid-animation.
    function notifyClosed() {
        const loaders = [appLoader, clipboardLoader, emojiLoader, calculatorLoader, wallpaperLoader, schemeLoader, coloursLoader]
        for (let i = 0; i < loaders.length; i++) {
            if (loaders[i].item && loaders[i].item.dismiss)
                loaders[i].item.dismiss()
        }
    }

    // --- Public Entry Points ---
    function openCommand(commandName, initialText, isOpening) {
        const cmd = LauncherCommands.byName(commandName)
        if (cmd && cmd.view)
            switchToCommandMode(cmd, initialText || "", isOpening)
    }

    function reset() {
        switchToAppsMode()
    }

    function forceSearchFocus() {
        searchField.forceActiveFocus()
    }

    function cycleMode(forward) {
        const modes = ["apps"].concat(LauncherCommands.commands.filter(c => c.view && LauncherCommands.isCommandAvailable(c)).map(c => c.name))
        let currentIdx = modes.indexOf(activeCommand ? activeCommand.name : (mode === "commands" ? "apps" : mode))
        if (currentIdx === -1)
            currentIdx = 0
        const nextIdx = (currentIdx + (forward ? 1 : -1) + modes.length) % modes.length
        const nextMode = modes[nextIdx]

        if (nextMode === "apps")
            switchToAppsMode()
        else
            openCommand(nextMode, "")
    }

    function deleteCurrentEntry() {
        if (activeCommand && root.activeItem && root.activeItem.deleteCurrent) {
            root.activeItem.deleteCurrent()
            return true
        }
        return false
    }

    // Wide views (e.g. the wallpaper carousel) widen the drawer past the
    // dock-panel default, views without implicitWidth keep the current width.
    implicitWidth: {
        let w = Theming.dockPanelWidth - 2 * (root.spotlightMode ? Theming.spacing : Theming.panelPaddingLg)
        if (root.activeItem && root.activeItem.implicitWidth > w)
            w = root.activeItem.implicitWidth
        return w
    }

    implicitHeight: {
        let contentH = 0
        if (root.activeItem && (!root.spotlightMode || root.activeItem.implicitHeight > 0))
            contentH = root.activeItem.implicitHeight + (root._simple ? Theming.spacingLg : Theming.spacingMd)

        const hintsH = root._showHints ? (controlHints.height + Theming.spacing) : 0
        return contentH + searchBar.height + hintsH
    }

    // Row of navigation/action hints — always anchored at the bottom of the launcher.
    Row {
        id: controlHints

        visible: root._showHints
        y: root.height - height
        anchors.horizontalCenter: parent.horizontalCenter
        height: 22 * Theming.spacingMultiplier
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
            label: root.activeCommand ? (root.mode === "wallpaper" || root.mode === "scheme" || root.mode === "colours" ? "Apply" : "Copy") : (root.mode === "commands" ? "Select" : "Open")
        }

        KeyHint {
            key: "Tab"
            label: "Switch View"
        }
    }

    // Primary search bar: outer pill hosting the mode icon, recessed inner input pill, and optional clear button.
    Rectangle {
        id: searchBar

        readonly property int _outerPad: Math.round(6 * Theming.paddingMultiplier)
        readonly property int _iconPad: Math.round(10 * Theming.paddingMultiplier)

        anchors.left: parent.left
        anchors.right: parent.right
        y: root._searchAtTop ? 0 : (root.height - height - Theming.spacing - controlHints.height)
        height: root._simple ? Theming.rowHeightSlim : Math.round(52 * Theming.paddingMultiplier)
        radius: root._simple ? Math.round(10 * Theming.radiusMultiplier) : height / 2
        color: root._simple ? "transparent" : Theming.withAlpha(Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        // Contextual search/mode icon — shape morphs per active mode in Material style, flat in Simple (Spotlight) style
        MatusIconButton {
            id: searchIcon

            anchors.left: parent.left
            anchors.leftMargin: root._simple ? Theming.spacingSm : searchBar._iconPad
            anchors.verticalCenter: parent.verticalCenter
            clickable: false
            active: !root._simple
            flat: root._simple
            bgColor: root._simple ? "transparent" : Theming.primaryContainer
            iconColor: root._simple ? Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary) : Theming.primaryContainerOn
            iconSize: root._simple ? Theming.iconSizeLg : Theming.iconSizeSm
            morphShape: root.activeCommand ? root.activeCommand.shape : LauncherCommands.defaultShape
            iconName: {
                if (root.activeCommand)
                    return root.activeCommand.icon

                if (root.mode === "commands")
                    return "terminal"

                return "search"
            }
        }

        // Recessed inner pill for the text input (transparent in Simple/Spotlight style)
        Rectangle {
            id: inputPill

            anchors.left: searchIcon.right
            anchors.leftMargin: root._simple ? Theming.spacingXs : searchBar._iconPad
            anchors.right: clearBtn.visible ? clearBtn.left : parent.right
            anchors.rightMargin: root._simple ? (clearBtn.visible ? Theming.spacingXs : 0) : (clearBtn.visible ? searchBar._iconPad : searchBar._outerPad)
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: root._simple ? 0 : searchBar._outerPad
            anchors.bottomMargin: root._simple ? 0 : searchBar._outerPad
            radius: root._simple ? Math.round(10 * Theming.radiusMultiplier) : height / 2
            color: root._simple ? "transparent" : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }

            // Primary search input — drives app results, command suggestions (>) and shorthand switching.
            TextField {
                id: searchField

                property int _prevLen: 0

                anchors.fill: parent
                clip: true
                placeholderText: {
                    if (root.mode === "commands")
                        return "Type a command..."

                    if (root.activeCommand && root.activeCommand.placeholder)
                        return root.activeCommand.placeholder

                    return "Search..."
                }
                placeholderTextColor: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: root._simple ? Theming.fontSizeLarger : Theming.fontSizeNormal
                font.variableAxes: root._simple ? Theming.fontAxesMedium : Theming.fontAxesDemiBold
                verticalAlignment: Text.AlignVCenter
                topPadding: 0
                bottomPadding: 0
                leftPadding: root._simple ? Theming.spacingSm : Theming.spacingLg
                rightPadding: root._simple ? Theming.spacingSm : Theming.spacingLg
                selectedTextColor: Theming.primaryOn
                selectionColor: Theming.primary
                background: null
                onTextEdited: searchField._prevLen = MatusSoundService.playKeyEdit(searchField._prevLen, searchField.text.length)
                onTextChanged: {
                    searchField._prevLen = searchField.text.length
                    if (root.modeSwitching)
                        return
                    const text = searchField.text
                    if (root.activeCommand) {
                        root.commandFilterText = text
                        return
                    }
                    const matched = LauncherCommands.matchShorthand(text)
                    if (matched) {
                        root.switchToCommandMode(matched.command, matched.arg)
                        return
                    }

                    root.commandFilterText = text
                    if (text.length > 0 && text.charAt(0) === '>') {
                        if (root.mode !== "commands")
                            root.mode = "commands"
                    } else {
                        if (root.mode !== "apps")
                            root.mode = "apps"
                    }
                }
                onAccepted: {
                    if (root.activeItem && root.activeItem.activateCurrent) {
                        root.activeItem.activateCurrent()
                    }
                }

                // --- Unified Keyboard Routing ---

                // For wallpaper carousel cycle
                Keys.onUpPressed: function (event) {
                    if (root.activeItem && root.activeItem.selectUp)
                        root.activeItem.selectUp()
                    event.accepted = true
                }

                Keys.onDownPressed: function (event) {
                    if (root.activeItem && root.activeItem.selectDown)
                        root.activeItem.selectDown()
                    event.accepted = true
                }

                // For wallpaper carousel source cycling (←/→) — only when search is empty, otherwise let the cursor move.
                Keys.onLeftPressed: function (event) {
                    if (event.modifiers === Qt.NoModifier && searchField.text.length === 0 && root.activeItem && root.activeItem.cycleSourceIndex)
                        event.accepted = root.activeItem.cycleSourceIndex(-1)
                }

                Keys.onRightPressed: function (event) {
                    if (event.modifiers === Qt.NoModifier && searchField.text.length === 0 && root.activeItem && root.activeItem.cycleSourceIndex)
                        event.accepted = root.activeItem.cycleSourceIndex(1)
                }

                // Cycle through mode (views app, clipboard, wallpaper)
                Keys.onTabPressed: function (event) {
                    root.cycleMode(true)
                    event.accepted = true
                }

                Keys.onBacktabPressed: function (event) {
                    root.cycleMode(false)
                    event.accepted = true
                }

                Keys.onEscapePressed: function (event) {
                    if (root.mode === "apps") {
                        root.closeRequested()
                    } else {
                        root.switchToAppsMode()
                    }
                    event.accepted = true
                }

                // Delete the currently selected entry (for clipboard).
                Keys.onDeletePressed: function (event) {
                    event.accepted = root.deleteCurrentEntry()
                }
            }
        }

        // Clipboard Clear All
        MatusIconButton {
            id: clearBtn

            anchors.right: parent.right
            anchors.rightMargin: root._simple ? Theming.spacingSm : searchBar._iconPad
            anchors.verticalCenter: parent.verticalCenter
            visible: root.mode === "clipboard"
            flat: root._simple
            restShape: MaterialShape.Shape.Square
            morphShape: MaterialShape.Shape.SoftBurst
            iconColor: root._simple ? Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary) : Theming.primaryContainerOn
            bgColor: root._simple ? "transparent" : Theming.primaryContainer
            iconName: "clear_all"
            onClicked: {
                if (root.activeItem && root.activeItem.clearAll)
                    root.activeItem.clearAll()
                searchField.forceActiveFocus()
            }
        }

        PopAnim {
            id: fieldAnim

            target: searchBar
            delayBase: 0
        }
    }

    // Spotlight hairline divider between search bar and results list in Simple style
    MatusDivider {
        visible: root._simple && root.activeItem !== null && root.activeItem.implicitHeight > 0
        anchors.left: parent.left
        anchors.right: parent.right
        y: root._searchAtTop ? (searchBar.y + searchBar.height + Math.round(Theming.spacingLg / 2)) : (searchBar.y - Math.round(Theming.spacingLg / 2))
    }

    // Active view, lives on the card's morphing edge, glued to the field's
    // far side (below on top-dock, above on bottom-dock).
    Item {
        id: viewContainer

        anchors.left: parent.left
        anchors.right: parent.right
        y: {
            const gap = root._simple ? Theming.spacingLg : Theming.spacingMd
            return root._searchAtTop ? (searchBar.y + searchBar.height + gap) : (searchBar.y - gap - height)
        }
        height: root.activeItem ? root.activeItem.implicitHeight : 0
        transform: Translate {
            id: listTranslate

            x: Math.round(20 * Theming.fontMultiplier)
        }

        ViewLoader {
            id: appLoader

            active: true
            sourceComponent: root.appView
        }

        ViewLoader {
            id: clipboardLoader

            sourceComponent: LauncherCommands.clipboardView
        }

        ViewLoader {
            id: emojiLoader

            sourceComponent: LauncherCommands.emojiView
        }

        ViewLoader {
            id: calculatorLoader

            sourceComponent: LauncherCommands.calculatorView
        }

        ViewLoader {
            id: wallpaperLoader

            sourceComponent: LauncherCommands.wallpaperView
        }

        ViewLoader {
            id: schemeLoader

            sourceComponent: LauncherCommands.schemeView
        }

        ViewLoader {
            id: coloursLoader

            sourceComponent: LauncherCommands.coloursView
        }

        SlideAnim {
            id: listAnim

            target: viewContainer
            slide: listTranslate
            offset: Math.round(20 * Theming.fontMultiplier)
            delayBase: 60
        }
    }

    component ViewLoader: Loader {
        id: vLoader

        anchors.fill: parent
        active: false
        visible: root.activeLoader === vLoader && active && item !== null

        onLoaded: {
            item.filterText = Qt.binding(function () {
                return root.commandFilterText
            })
            if (item.commandActivated) {
                item.commandActivated.connect(function (cmd) {
                    root.handleCommandActivated(cmd)
                })
            }
            if (typeof item.launcherContent !== "undefined")
                item.launcherContent = root
            if (typeof item.spotlightMode !== "undefined") {
                item.spotlightMode = Qt.binding(function () {
                    return root.spotlightMode
                })
            }
            item.closeRequested.connect(root.closeRequested)
            if (item.refresh)
                item.refresh()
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

            MatusText {
                id: keyLabel

                anchors.centerIn: parent
                text: hint.key
                family: Theming.fontFamilyMono
                size: Theming.fontSizeSmallest
                weight: MatusText.Weight.DemiBold
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            }
        }

        MatusText {
            anchors.verticalCenter: parent.verticalCenter
            text: hint.label
            size: Theming.fontSizeSmaller
            weight: MatusText.Weight.Medium
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        }
    }
}
