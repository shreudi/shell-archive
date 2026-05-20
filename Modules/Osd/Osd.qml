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
    property string countdownText: "Suspending in 10s"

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
            const newVol = Math.max(0, Math.min(100, MatusAudioService.outputVolume + 5));
            MatusAudioService.setOutputVolume(newVol);
            showOsd("volume_up", MatusAudioService.outputVolume, MatusAudioService.outputMuted);
            MatusLogger.log("OSD", "Volume up: " + MatusAudioService.outputVolume);
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "volumeDown"
        description: "Volume down"
        onPressed: {
            const newVol = Math.max(0, Math.min(100, MatusAudioService.outputVolume - 5));
            MatusAudioService.setOutputVolume(newVol);
            showOsd("volume_up", MatusAudioService.outputVolume, MatusAudioService.outputMuted);
            MatusLogger.log("OSD", "Volume down: " + MatusAudioService.outputVolume);
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "volumeMute"
        description: "Toggle mute"
        onPressed: {
            MatusAudioService.toggleOutputMute();
            showOsd("volume_up", MatusAudioService.outputVolume, MatusAudioService.outputMuted);
            MatusLogger.log("OSD", "Mute toggled: " + MatusAudioService.outputMuted);
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "brightnessUp"
        description: "Brightness up"
        onPressed: {
            const newBri = Math.max(1, Math.min(100, MatusDisplayService.brightness + 5));
            MatusDisplayService.setBrightness(newBri);
            showOsd("brightness_high", MatusDisplayService.brightness, false);
            MatusLogger.log("OSD", "Brightness up: " + MatusDisplayService.brightness);
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "brightnessDown"
        description: "Brightness down"
        onPressed: {
            const newBri = Math.max(1, Math.min(100, MatusDisplayService.brightness - 5));
            MatusDisplayService.setBrightness(newBri);
            showOsd("brightness_high", MatusDisplayService.brightness, false);
            MatusLogger.log("OSD", "Brightness down: " + MatusDisplayService.brightness);
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "startSleepCountdown"
        description: "Start sleep countdown"
        onPressed: {
            MatusIdleService.startSuspendCountdown();
            MatusLogger.log("OSD", "Sleep countdown triggered via shortcut");
        }
    }

    Connections {
        function onSuspendCountdownTick(remaining) {
            root.countdownText = "Suspending in " + remaining + "s";
        }

        function onSuspendCountdownCancelled() {
            root.countdownText = "Suspending in 10s";
        }

        target: MatusIdleService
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

            MatusOsdProgress {
                id: osdBar

                iconName: root.osdMuted ? "volume_off" : root.osdIcon
                value: root.osdMuted ? 0 : root.osdValue / 100
                label: root.osdMuted ? "Mute" : Math.round(root.osdValue) + "%"
                opacity: 0
                Component.onCompleted: opacity = 1

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theming.plainDurationShort3
                    }

                }

            }

        }

    }

    Loader {
        id: countdownOsdLoader

        active: MatusIdleService.suspendCountdownActive

        sourceComponent: PanelWindow {
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            exclusiveZone: 0
            WlrLayershell.namespace: "matushell:osd"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            anchors.top: true
            margins.top: Theming.barHeight + Theming.barPadding + Theming.spacingMd
            implicitWidth: countdownInner.implicitWidth
            implicitHeight: countdownInner.implicitHeight

            MatusOsdText {
                id: countdownInner

                iconName: "bedtime"
                text: root.countdownText
                opacity: 0
                Component.onCompleted: opacity = 1

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: MatusIdleService.cancelCountdown()
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theming.plainDurationShort3
                    }

                }

            }

        }

    }

}
