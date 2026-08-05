pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Hub

// Centralized user account view: large PFP (click to change via yad picker),
// username title, uptime + distro subtitle.
// PFP visual pattern adapted from LockscreenSurface.qml (ClippingRectangle +
// border ring); hover-darken + edit icon adapted from WallpaperHome.qml.
HubView {
    id: root

    // --- Public API ---
    property var overlay: null

    // --- Local state ---
    property string username: Quickshell.env("USER") || "user"
    property string uptimeString: "0 minutes"
    property real bootTimeMs: 0
    property string distroName: "Linux"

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

    function parseDistro() {
        var text = osRelease.text();
        var match = text.match(/^PRETTY_NAME="?(.+?)"?$/m);
        if (match && match[1])
            root.distroName = match[1];
    }

    title: "User Account"

    Component.onCompleted: {
        root.parseDistro();
    }

    FileView {
        id: osRelease

        path: "/etc/os-release"
        blockLoading: true
    }

    // Initial uptime read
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

    // --- Centered profile card ---
    Item {
        width: parent.width
        height: childrenRect.height

        ColumnLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.min(parent.width, 360 * Theming.spacingMultiplier)
            spacing: Theming.spacingLg

            // Large PFP with hover-darken + edit affordance.
            // ponytail: 206px literal matches LockscreenSurface avatar for visual continuity.
            Item {
                Layout.alignment: Qt.AlignHCenter
                Layout.preferredWidth: 206
                Layout.preferredHeight: 206

                ClippingRectangle {
                    id: pfpClip

                    anchors.fill: parent
                    radius: width / 2
                    color: Theming.withAlpha(Theming.surface, MatusConfig.baseTransparency)

                    Image {
                        id: faceImage

                        anchors.fill: parent
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        smooth: true
                        mipmap: true
                        source: MatusProfileService.faceUrl
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "person"
                        font.pixelSize: Math.round(parent.width * 0.35)
                        color: Theming.surfaceOn
                        visible: faceImage.status !== Image.Ready
                    }
                }

                // Hover-darken overlay (matches WallpaperHome literal 0.35)
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "black"
                    opacity: (pfpMA.containsMouse && faceImage.status === Image.Ready) ? 0.35 : 0.0

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theming.motionDurationFastEffects
                        }
                    }
                }

                // Centered edit icon, fades in on hover
                MatusIcon {
                    anchors.centerIn: parent
                    text: "photo_camera"
                    font.pixelSize: Theming.iconSizeXl
                    color: Theming.surfaceOn
                    opacity: (pfpMA.containsMouse && faceImage.status === Image.Ready) ? 1.0 : 0.0
                    visible: opacity > 0.01

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theming.motionDurationFastEffects
                        }
                    }
                }

                // Border ring (matches LockscreenSurface)
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "transparent"
                    border.color: Theming.primary
                    border.width: 2
                }

                // Hover + click tracker. Sits on top so hover spans the whole PFP.
                MouseArea {
                    id: pfpMA

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: MatusProfileService.pickImage(root.overlay)
                }
            }

            // Username title
            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
                horizontalAlignment: Text.AlignHCenter
                text: root.username
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeDisplay
                font.variableAxes: Theming.fontAxesDemiBold
            }

            // Uptime + distro subtitle
            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
                horizontalAlignment: Text.AlignHCenter
                text: "Uptime: " + root.uptimeString + " • " + root.distroName
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
            }
        }
    }
}
