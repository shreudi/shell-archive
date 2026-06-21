import QtQuick
import qs.Core
import qs.Components

Item {
    id: root

    property bool isOpen: false

    // view with titles has tighter top margin and spacing (clipboard and calculator)
    readonly property int topMargin: (launcherContent.mode === "clipboard" || launcherContent.mode === "calculator") ? Theming.spacingMd : Theming.panelPaddingLg
    readonly property int bottomMargin: Theming.spacing

    function open() {
        // Suppress content height animations during open — reset() clears entries
        // and repopulateTimer refills them, which would stutter if animated.
        // repopulateTimer re-enables animateHeight after entries load.
        // See docs/ui/motion-and-shapes.md section 5.5
        launcherContent.animateHeight = false;
        isOpen = true;
        launcherContent.reset();
        Qt.callLater(function() {
            launcherContent.forceSearchFocus();
        });
        MatusLogger.log("Launcher", "Opened");
    }

    function close() {
        isOpen = false;
        MatusLogger.log("Launcher", "Closed");
    }

    function toggle() {
        isOpen ? close() : open();
    }

    function openClipboard() {
        openCommand("clipboard", "");
    }

    function toggleClipboard() {
        toggleCommand("clipboard");
    }

    function openCalculator() {
        openCommand("calculator", "");
    }

    function toggleCalculator() {
        toggleCommand("calculator");
    }

    function openEmoji() {
        openCommand("emoji", "");
    }

    function toggleEmoji() {
        toggleCommand("emoji");
    }

    function openCommand(commandName, initialText) {
        if (!isOpen)
            launcherContent.animateHeight = false;

        isOpen = true;
        launcherContent.reset();
        launcherContent.openCommand(commandName, initialText || "");
        Qt.callLater(function() {
            launcherContent.forceSearchFocus();
        });
        MatusLogger.log("Launcher", "Opened " + commandName);
    }

    function toggleCommand(commandName) {
        if (isOpen && launcherContent.mode === commandName)
            close();
        else
            openCommand(commandName, "");
    }

    function forceSearchFocus() {
        launcherContent.forceSearchFocus();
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
