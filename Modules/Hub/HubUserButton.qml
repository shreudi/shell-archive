pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Components.Visual

// User identity tile for the Hub sidebar header.
// Shows avatar + username + uptime, navigates to the user-account view on click.
// Adapted from Modules/ControlCenter/UserSection.qml (avatar + uptime pattern),
// stripped of session-action buttons and adapted to sidebar navigation context.
Rectangle {
    id: root

    // --- Public API ---
    property bool active: false
    property string username: Quickshell.env("USER")
    property string userHome: "/home/" + username

    // --- Local State ---
    property string uptimeString: "0 minutes"
    property real bootTimeMs: 0

    signal clicked

    // Format system uptime without the "up " prefix (the Text binding prepends "Uptime: ").
    function updateUptime() {
        if (root.bootTimeMs <= 0)
            return;
        const now = new Date().getTime();
        const diffMs = now - root.bootTimeMs;
        const diffMinutes = Math.floor(diffMs / 60000);
        if (diffMinutes < 60) {
            root.uptimeString = diffMinutes + " minute" + (diffMinutes !== 1 ? "s" : "");
        } else {
            const hours = Math.floor(diffMinutes / 60);
            const minutes = diffMinutes % 60;
            const hourStr = hours + " hour" + (hours !== 1 ? "s" : "");
            const minuteStr = minutes > 0 ? ", " + minutes + " minute" + (minutes !== 1 ? "s" : "") : "";
            root.uptimeString = hourStr + minuteStr;
        }
    }

    Layout.fillWidth: true
    implicitHeight: Theming.rowHeightTall
    radius: Theming.radius
    color: root.active ? Theming.primaryContainer : (clickArea.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency))

    Behavior on color {
        ColorAnimation {
            duration: Theming.plainDurationShort3
        }
    }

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

    // Refresh uptime every minute
    SystemClock {
        precision: SystemClock.Minutes
        onDateChanged: root.updateUptime()
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingMd

        // Profile picture with circular mask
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
                    color: root.active ? Theming.primaryContainerOn : Theming.surfaceVariantOn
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

        // Username & uptime
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: root.username
                color: root.active ? Theming.primaryContainerOn : Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeLarge
                font.variableAxes: Theming.fontAxesDemiBold
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: "up " + root.uptimeString
                color: root.active ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                elide: Text.ElideRight
            }
        }
    }

    MouseArea {
        id: clickArea

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
