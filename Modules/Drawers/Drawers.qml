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

        property string _pendingCommand: ""

        function toggle() {
            if (!active) {
                _pendingCommand = "launcher";
                active = true;
            } else if (item) {
                item.toggle();
            }
        }

        active: false
        onLoaded: {
            if (_pendingCommand !== "") {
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
                if (launcherLoader.item) {
                    var cmd = launcherLoader._pendingCommand;
                    launcherLoader._pendingCommand = "";
                    if (cmd === "launcher")
                        launcherLoader.item.toggle();
                    else if (cmd === "clipboard")
                        launcherLoader.item.toggleClipboard();
                    else if (cmd === "calculator")
                        launcherLoader.item.toggleCalculator();
                    else if (cmd === "emoji")
                        launcherLoader.item.toggleEmoji();
                }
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
                launcherLoader._pendingCommand = "clipboard";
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
                launcherLoader._pendingCommand = "calculator";
                launcherLoader.active = true;
            } else if (launcherLoader.item) {
                launcherLoader.item.toggleCalculator();
            }
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "emoji"
        description: "Toggle emoji picker"
        onPressed: {
            if (!launcherLoader.active) {
                launcherLoader._pendingCommand = "emoji";
                launcherLoader.active = true;
            } else if (launcherLoader.item) {
                launcherLoader.item.toggleEmoji();
            }
        }
    }
}
