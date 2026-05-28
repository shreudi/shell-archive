import "../Launcher"
import QtQuick
import Quickshell.Hyprland
import qs.Core

Item {
    id: root

    property var barWindow: null

    // Lazy Load Launcher
    Loader {
        id: launcherLoader

        property bool _pendingToggle: false

        function toggle() {
            if (!active) {
                _pendingToggle = true;
                active = true;
            } else if (item) {
                item.toggle();
            }
        }

        active: false
        onLoaded: {
            if (_pendingToggle) {
                _pendingToggle = false;
                _launcherInitTimer.start();
            }
        }

        sourceComponent: Launcher {
            barWindow: root.barWindow
        }

        Timer {
            id: _launcherInitTimer

            interval: 100
            onTriggered: {
                if (launcherLoader.item)
                    launcherLoader.item.toggle();

            }
        }

    }

    // Global shortcuts for launcher and its commands
    GlobalShortcut {
        appid: "matushell"
        name: "launcher"
        description: "Toggle app launcher"
        onPressed: launcherLoader.toggle()
    }

    GlobalShortcut {
        appid: "matushell"
        name: "clipboard"
        description: "Toggle clipboard manager"
        onPressed: {
            if (!launcherLoader.active) {
                launcherLoader._pendingToggle = true;
                launcherLoader.active = true;
            } else if (launcherLoader.item) {
                launcherLoader.item.toggleClipboard();
            }
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "calculator"
        description: "Toggle calculator"
        onPressed: {
            if (!launcherLoader.active) {
                launcherLoader._pendingToggle = true;
                launcherLoader.active = true;
            } else if (launcherLoader.item) {
                launcherLoader.item.toggleCalculator();
            }
        }
    }

}
