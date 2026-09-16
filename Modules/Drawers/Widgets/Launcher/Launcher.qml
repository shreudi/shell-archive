import QtQuick
import qs.Core

// Launcher panel: hosts LauncherContent and exposes the open/close/toggle
// entry points consumed by the drawers host and MatusDestroyableLoader.toggleAs().
Item {
    id: root

    property bool isOpen: false
    // Clipboard and calculator views have their own title rows — tighter top margin.
    readonly property int topMargin: (launcherContent.mode === "clipboard" || launcherContent.mode === "calculator") ? Theming.spacingMd : Theming.panelPaddingLg
    readonly property int bottomMargin: Theming.spacing

    function open() {
        present("", "");
    }

    function close() {
        isOpen = false;
        // Same view swap as the Esc path: destroys the retained command view,
        // whose onDestruction reverts any live preview. A one-shot stop isn't
        // enough — a hidden retained carousel keeps churning its index during
        // the drawer's close width animation and restarts previews forever.
        launcherContent.reset(false);
        MatusLogger.log("Launcher", "Closed");
    }

    function toggle() {
        isOpen ? close() : open();
    }

    // Deep-link toggle into a registered command's view (e.g. "clipboard").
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

    // Shared open path: mark open, prepare content instantly (avoids repopulate
    // delay), then focus the search field once layout settles.
    function present(commandName, initialText) {
        isOpen = true;
        launcherContent.reset(true);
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
