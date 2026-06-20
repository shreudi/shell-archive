import QtQuick
import qs.Core
import qs.Components

Item {
    id: root

    property var barWindow: null
    property bool isOpen: false

    readonly property string mode: launcherContent.mode

    function open() {
        launcherContent.animateHeight = false;
        isOpen = true;
        launcherContent.reset();
        Qt.callLater(function() {
            launcherContent.forceSearchFocus();
        });
        enableAnimateHeightTimer.restart();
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
        launcherContent.animateHeight = false;
        isOpen = true;
        launcherContent.reset();
        launcherContent.openCommand(commandName, initialText || "");
        Qt.callLater(function() {
            launcherContent.forceSearchFocus();
        });
        enableAnimateHeightTimer.restart();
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

    implicitHeight: launcherContent.implicitHeight
    focus: true

    // content reanimate is bouncy use this instead for bouncy effect not the island
    Timer {
        id: enableAnimateHeightTimer

        interval: Theming.motionDurationFastSpatial * 0.10
        repeat: false
        onTriggered: {
            launcherContent.animateHeight = true;
        }
    }

    LauncherContent {
        id: launcherContent

        anchors.fill: parent
        anchors.margins: Theming.panelPaddingLg
        focus: true
        onCloseRequested: root.close()
    }
}
