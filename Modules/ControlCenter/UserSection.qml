import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.Core
import qs.Components

Rectangle {
    id: root

    property string username: Quickshell.env("USER")
    property string userHome: "/home/" + username
    property string uptimeString: "up 0 minutes"
    property real bootTimeMs: 0

    signal closeRequested()

    function updateUptime() {
        if (root.bootTimeMs <= 0)
            return;

        var now = new Date().getTime();
        var diffMs = now - root.bootTimeMs;
        var diffMinutes = Math.floor(diffMs / 60000);

        if (diffMinutes < 60) {
            root.uptimeString = "up " + diffMinutes + " minute" + (diffMinutes !== 1 ? "s" : "");
        } else {
            var hours = Math.floor(diffMinutes / 60);
            var minutes = diffMinutes % 60;
            var hourStr = hours + " hour" + (hours !== 1 ? "s" : "");
            var minuteStr = minutes > 0 ? ", " + minutes + " minute" + (minutes !== 1 ? "s" : "") : "";
            root.uptimeString = "up " + hourStr + minuteStr;
        }
    }

    width: parent.width
    height: Theming.rowHeightTall
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

    Process {
        id: uptimeReader

        command: ["cat", "/proc/uptime"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                var output = text.trim();
                var parts = output.split(" ");
                if (parts.length > 0) {
                    var uptimeSeconds = parseFloat(parts[0]);
                    if (!isNaN(uptimeSeconds)) {
                        var now = new Date().getTime();
                        root.bootTimeMs = now - (uptimeSeconds * 1000);
                        root.updateUptime();
                    }
                }
            }
        }
    }

    SystemClock {
        id: sysClock

        precision: SystemClock.Minutes
        onDateChanged: root.updateUptime()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingMd

        // Profile Picture
        Item {
            id: avatarContainer

            width: Theming.iconCircleSize * 1.2
            height: Theming.iconCircleSize * 1.2

            Rectangle {
                id: progressMask

                anchors.fill: parent
                radius: width / 2
                visible: false
                layer.enabled: true
            }

            Rectangle {
                id: avatarBg

                anchors.fill: parent
                radius: width / 2
                color: Theming.surfaceContainerHighest

                Text {
                    anchors.centerIn: parent
                    text: "person"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: Theming.iconSizeLg
                    visible: faceImage.status !== Image.Ready
                }
            }

            Image {
                id: faceImage

                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                source: "file://" + root.userHome + "/.face"
                visible: status === Image.Ready
                layer.enabled: status === Image.Ready
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: progressMask
                    maskSpreadAtMin: 1
                    maskThresholdMin: 0.5
                }

                onStatusChanged: {
                    if (status === Image.Error && source === "file://" + root.userHome + "/.face") {
                        source = "file://" + root.userHome + "/.face.icon";
                    }
                }
            }
        }

        // Username & Uptime details
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: root.username
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.weight: Theming.fontWeightDemiBold
            }

            Text {
                Layout.fillWidth: true
                text: root.uptimeString
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallie
            }
        }

        // Action Buttons
        RowLayout {
            spacing: Theming.spacingSm

            MatusIconButton {
                iconName: "lock"
                active: false
                buttonSize: Theming.iconCircleSize
                iconSize: Theming.iconSizeSm
                onClicked: {
                    root.closeRequested();
                    Quickshell.execDetached(["hyprctl", "dispatch", "global", "matushell:lock"]);
                }
            }

            MatusIconButton {
                iconName: "power_settings_new"
                active: false
                buttonSize: Theming.iconCircleSize
                iconSize: Theming.iconSizeSm
                onClicked: {
                    root.closeRequested();
                    Quickshell.execDetached(["hyprctl", "dispatch", "global", "matushell:powerMenu"]);
                }
            }
        }
    }
}
