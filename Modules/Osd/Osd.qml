import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Components
import qs.Core
import qs.Services

Item {
    id: root

    property bool shouldShow: false
    property string osdIcon: "volume_up"
    property real osdValue: 0
    property bool osdMuted: false

    function showOsd(icon, value, muted) {
        root.osdIcon = icon;
        root.osdValue = value;
        root.osdMuted = muted;
        root.shouldShow = true;
        hideTimer.restart();
    }

    Timer {
        id: hideTimer

        interval: 1500
        onTriggered: root.shouldShow = false
    }

    GlobalShortcut {
        appid: "matushell"
        name: "volumeUp"
        description: "Volume up"
        onPressed: {
            MatusAudioService.setOutputVolume(MatusAudioService.outputVolume + 5);
            Qt.callLater(() => {
                showOsd("volume_up", MatusAudioService.outputVolume, MatusAudioService.outputMuted);
                MatusLogger.log("OSD", "Volume up: " + MatusAudioService.outputVolume);
            });
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "volumeDown"
        description: "Volume down"
        onPressed: {
            MatusAudioService.setOutputVolume(MatusAudioService.outputVolume - 5);
            Qt.callLater(() => {
                showOsd("volume_up", MatusAudioService.outputVolume, MatusAudioService.outputMuted);
                MatusLogger.log("OSD", "Volume down: " + MatusAudioService.outputVolume);
            });
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "volumeMute"
        description: "Toggle mute"
        onPressed: {
            MatusAudioService.toggleOutputMute();
            Qt.callLater(() => {
                showOsd("volume_up", MatusAudioService.outputVolume, MatusAudioService.outputMuted);
                MatusLogger.log("OSD", "Mute toggled: " + MatusAudioService.outputMuted);
            });
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "brightnessUp"
        description: "Brightness up"
        onPressed: {
            MatusDisplayService.setBrightness(MatusDisplayService.brightness + 5);
            Qt.callLater(() => {
                showOsd("brightness_high", MatusDisplayService.brightness, false);
                MatusLogger.log("OSD", "Brightness up: " + MatusDisplayService.brightness);
            });
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "brightnessDown"
        description: "Brightness down"
        onPressed: {
            MatusDisplayService.setBrightness(MatusDisplayService.brightness - 5);
            Qt.callLater(() => {
                showOsd("brightness_high", MatusDisplayService.brightness, false);
                MatusLogger.log("OSD", "Brightness down: " + MatusDisplayService.brightness);
            });
        }
    }

    LazyLoader {
        active: root.shouldShow

        PanelWindow {
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            WlrLayershell.namespace: "matushell:osd"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            anchors.top: true
            margins.top: Theming.barHeight + Theming.barPadding + Theming.spacingMd
            implicitWidth: osdBar.implicitWidth
            implicitHeight: osdBar.implicitHeight

            MatusOsd {
                id: osdBar

                iconName: root.osdIcon
                value: root.osdValue
                muted: root.osdMuted
                opacity: 0
                Component.onCompleted: opacity = 1

                Behavior on opacity {
                    NumberAnimation {
                        duration: 150
                    }

                }

            }

            mask: Region {
            }

        }

    }

}
