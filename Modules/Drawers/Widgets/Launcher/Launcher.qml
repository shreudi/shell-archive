import QtQuick
import qs.Core

// Launcher panel: hosts LauncherContent and exposes the open/close/toggle
// entry points consumed by the drawers host and MatusDestroyableLoader.toggleAs().
Item {
    id: root

    property bool isOpen: false
    readonly property bool dockAtTop: MatusConfig.bar.position === "bottom"
    // Clipboard and calculator views have their own title rows so tighter margin.
    readonly property int contentPad: (launcherContent.mode === "clipboard" || launcherContent.mode === "calculator") ? Theming.spacingMd : Theming.panelPaddingLg
    readonly property int topMargin: root.dockAtTop ? Theming.spacing : root.contentPad
    readonly property int bottomMargin: root.dockAtTop ? root.contentPad : Theming.spacing

    function open() {
        present("", "");
    }

    // No content reset here — swapping the loader back to AppView mid-close
    // would flash it over the fading view; present() resets synchronously on
    // next open (same frame as isOpen = true), so the swap is never visible.
    // notifyClosed() lets the active view pause live effects instead.
    function close() {
        isOpen = false;
        launcherContent.notifyClosed();
        MatusLogger.log("Launcher", "Closed");
    }

    function toggle() {
        isOpen ? close() : open();
    }

    function toggleCommand(commandName) {
        const cmd = LauncherCommands.byName(commandName);
        if (!cmd) {
            MatusLogger.warn("Launcher", "Unknown command: " + commandName);
            return;
        }
        if (!cmd.view) {
            MatusLogger.warn("Launcher", "Command has no view: " + commandName);
            return;
        }
        if (isOpen && launcherContent.mode === commandName)
            close();
        else
            present(commandName, "");
    }

    function present(commandName, initialText) {
        isOpen = true;
        launcherContent.reset();
        if (commandName !== "")
            launcherContent.openCommand(commandName, initialText || "", true);
        Qt.callLater(function () {
            launcherContent.forceSearchFocus();
        });
        MatusLogger.log("Launcher", commandName !== "" ? "Opened " + commandName : "Opened");
    }

    implicitHeight: launcherContent.implicitHeight + topMargin + bottomMargin
    implicitWidth: launcherContent.implicitWidth + 2 * Theming.panelPaddingLg
    focus: true

    // Launcher UI content — search field, results list, and command views.
    LauncherContent {
        id: launcherContent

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
