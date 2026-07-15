pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Core
import qs.Components.Buttons
import qs.Components.Visual

Rectangle {
    id: root

    // --- Public API ---
    property string username: Quickshell.env("USER")
    property string userHome: "/home/" + username

    // --- Local State ---
    property string uptimeString: "up 0 minutes"
    property real bootTimeMs: 0

    // --- Signals ---
    signal closeRequested
    signal lockRequested

    // Calculate and format system uptime from boot time
    function updateUptime() {
        if (root.bootTimeMs <= 0)
            return;

        const now = new Date().getTime();
        const diffMs = now - root.bootTimeMs;
        const diffMinutes = Math.floor(diffMs / 60000);
        if (diffMinutes < 60) {
            root.uptimeString = "up " + diffMinutes + " minute" + (diffMinutes !== 1 ? "s" : "");
        } else {
            const hours = Math.floor(diffMinutes / 60);
            const minutes = diffMinutes % 60;
            const hourStr = hours + " hour" + (hours !== 1 ? "s" : "");
            const minuteStr = minutes > 0 ? ", " + minutes + " minute" + (minutes !== 1 ? "s" : "") : "";
            root.uptimeString = "up " + hourStr + minuteStr;
        }
    }

    width: parent.width
    height: Theming.rowHeightTall
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

    // Read initial system uptime on startup
    Process {
        id: uptimeReader

        command: ["cat", "/proc/uptime"]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                const output = text.trim();
                const parts = output.split(" ");
                if (parts.length > 0) {
                    const uptimeSeconds = parseFloat(parts[0]);
                    if (!isNaN(uptimeSeconds)) {
                        const now = new Date().getTime();
                        root.bootTimeMs = now - (uptimeSeconds * 1000);
                        root.updateUptime();
                    }
                }
            }
        }
    }

    // Timer to update uptime every minute
    SystemClock {
        id: sysClock

        precision: SystemClock.Minutes
        onDateChanged: root.updateUptime()
    }

    // Main layout container
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingMd

        // Profile Picture with circular mask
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

                MatusIcon {
                    anchors.centerIn: parent
                    text: "person"
                    color: Theming.surfaceVariantOn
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
                onStatusChanged: {
                    if (status === Image.Error && source === "file://" + root.userHome + "/.face")
                        source = "file://" + root.userHome + "/.face.icon";
                }

                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: progressMask
                    maskSpreadAtMin: 1
                    maskThresholdMin: 0.5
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
                font.pixelSize: Theming.fontSizeLarge
                font.variableAxes: Theming.fontAxesDemiBold
            }

            Text {
                Layout.fillWidth: true
                text: root.uptimeString
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
            }
        }

        // Session action buttons (Lock/Power)
        RowLayout {
            spacing: Theming.spacingSm

            MatusIconButton {
                iconName: "lock"
                buttonSize: Theming.iconCircleSize
                iconSize: Theming.iconSizeSm
                variant: MatusIconButton.Variant.Cookie
                onClicked: root.lockRequested()
            }

            MatusIconButton {
                iconName: "power_settings_new"
                buttonSize: Theming.iconCircleSize
                iconSize: Theming.iconSizeSm
                variant: MatusIconButton.Variant.Cookie
                onClicked: {
                    root.closeRequested();
                    Hyprland.dispatch("hl.dsp.global('matushell:powerMenu')");
                }
            }
        }
    }
}
