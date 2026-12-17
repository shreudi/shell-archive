import QtQuick
import qs.Core
import qs.Services

// Launcher panel: hosts LauncherContent and exposes the open/close/toggle
// entry points consumed by the drawers host.
Item {
    id: root

    property bool isOpen: false
    property bool spotlightMode: false
    readonly property bool hasContent: launcherContent.hasContent
    readonly property bool dockAtTop: MatusConfig.bar.position === "bottom"
    readonly property int contentPad: Theming.panelPaddingLg
    readonly property int topMargin: {
        if (spotlightMode)
            return (MatusConfig.launcher.style === "simple" || !launcherContent.hasContent) ? Theming.spacingMd : root.contentPad
        return (MatusConfig.launcher.style === "simple" && root.dockAtTop) ? Theming.spacingMd : root.contentPad
    }
    readonly property int bottomMargin: (spotlightMode || root.dockAtTop) ? Theming.spacingMd : Theming.spacing

    function open() {
        present("", "")
    }

    // No content reset here — swapping the loader back to AppView mid-close
    // would flash it over the fading view; present() resets synchronously on
    // next open (same frame as isOpen = true), so the swap is never visible.
    // notifyClosed() pauses live effects and clears the search instead.
    function close() {
        isOpen = false
        launcherContent.notifyClosed()
        MatusLogger.log("Launcher", "Closed")
    }

    function toggle() {
        isOpen ? close() : open()
    }

    function toggleCommand(commandName) {
        const cmd = LauncherCommands.byName(commandName)
        if (!cmd) {
            MatusLogger.warn("Launcher", "Unknown command: " + commandName)
            return
        }
        if (!cmd.view) {
            MatusLogger.warn("Launcher", "Command has no view: " + commandName)
            return
        }
        if (isOpen && launcherContent.mode === commandName)
            close()
        else
            present(commandName, "")
    }

    function present(commandName, initialText) {
        if (commandName !== "")
            launcherContent.openCommand(commandName, initialText || "", true)
        else
            launcherContent.reset()
        isOpen = true
        Qt.callLater(function () {
            launcherContent.forceSearchFocus()
        })
        MatusLogger.log("Launcher", commandName !== "" ? "Opened " + commandName : "Opened")
    }

    function forceSearchFocus() {
        launcherContent.forceSearchFocus()
    }

    implicitHeight: launcherContent.implicitHeight + topMargin + bottomMargin
    implicitWidth: launcherContent.implicitWidth + 2 * Theming.panelPaddingLg
    onIsOpenChanged: {
        if (spotlightMode)
            MatusSoundService.play(isOpen ? MatusSoundService.keys.uiToggleOn : MatusSoundService.keys.uiToggleOff)
        else
            MatusSoundService.playPanel(isOpen)
    }
    focus: true

    // Launcher UI content — search field, results list, and command views.
    LauncherContent {
        id: launcherContent

        spotlightMode: root.spotlightMode

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.leftMargin: Theming.panelPaddingLg
        anchors.rightMargin: Theming.panelPaddingLg
        anchors.topMargin: root.topMargin
        anchors.bottomMargin: root.bottomMargin
        focus: true
        onCloseRequested: root.close()
    }
}
