pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services

Item {
    id: root

    property bool isOpen: false
    property bool spotlightMode: false
    readonly property bool hasContent: launcherContent.hasContent

    readonly property bool _dockAtTop: MatusConfig.bar.position === "bottom"
    readonly property int _contentPad: spotlightMode ? Theming.spacing : Theming.panelPaddingLg
    readonly property int _topMargin: {
        if (spotlightMode)
            return Theming.spacing
        return (MatusConfig.launcher.style === "simple" && root._dockAtTop) ? Theming.spacingMd : Theming.panelPaddingLg
    }
    readonly property int _bottomMargin: spotlightMode ? Theming.spacing : (root._dockAtTop ? Theming.spacingMd : Theming.spacing)

    function open() {
        present("", "")
    }

    // Don't reset content mid-close; present() resets synchronously on next open.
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

    implicitHeight: launcherContent.implicitHeight + _topMargin + _bottomMargin
    implicitWidth: launcherContent.implicitWidth + 2 * root._contentPad
    onIsOpenChanged: {
        if (spotlightMode)
            MatusSoundService.play(isOpen ? MatusSoundService.keys.uiToggleOn : MatusSoundService.keys.uiToggleOff)
        else
            MatusSoundService.playPanel(isOpen)
    }
    focus: true

    LauncherContent {
        id: launcherContent

        spotlightMode: root.spotlightMode

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.leftMargin: root._contentPad
        anchors.rightMargin: root._contentPad
        anchors.topMargin: root._topMargin
        anchors.bottomMargin: root._bottomMargin
        focus: true
        onCloseRequested: root.close()
    }
}
