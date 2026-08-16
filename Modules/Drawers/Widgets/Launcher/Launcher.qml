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
        MatusLogger.log("Launcher", "Closed");
    }

    function toggle() {
        isOpen ? close() : open();
    }

    function toggleClipboard() {
        toggleCommand("clipboard");
    }

    function toggleCalculator() {
        toggleCommand("calculator");
    }

    function toggleEmoji() {
        toggleCommand("emoji");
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

    function toggleCommand(commandName) {
        if (isOpen && launcherContent.mode === commandName)
            close();
        else
            present(commandName, "");
    }

    implicitHeight: launcherContent.implicitHeight + topMargin + bottomMargin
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
