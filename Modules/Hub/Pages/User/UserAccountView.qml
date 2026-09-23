pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Hub
import qs.Modules.Hub.Components

// Centralized user account view: large PFP (click to change via yad picker),
// username title, uptime + distro subtitle.
// PFP visual pattern adapted from LockscreenSurface.qml (ClippingRectangle +
// border ring); hover-darken + edit icon adapted from StyleHome.qml.
HubPageBase {
    id: root

    title: "User Account"
    titleIconName: "person"

    // --- Centered profile card ---
    Item {
        implicitWidth: parent ? parent.width : 0
        implicitHeight: childrenRect.height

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
                    color: Theming.withAlpha(Theming.surface, MatusConfig.appearance.baseTransparency)

                    Image {
                        id: faceImage

                        anchors.fill: parent
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        smooth: true
                        mipmap: true
                        sourceSize: Qt.size(412, 412)
                        cache: false
                        source: MatusFaceService.faceUrl
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "person"
                        font.pixelSize: Math.round(parent.width * 0.35)
                        color: Theming.surfaceOn
                        visible: faceImage.status !== Image.Ready
                    }
                }

                // Hover-darken overlay (matches StyleHome literal 0.35)
                Rectangle {
                    anchors.fill: parent
                    radius: width / 2
                    color: "black"
                    opacity: (pfpMA.containsMouse && faceImage.status === Image.Ready) ? 0.35 : 0.0

                    Behavior on opacity {
                        MatusAnim {
                            type: MatusAnim.FastEffects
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
                        MatusAnim {
                            type: MatusAnim.FastEffects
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
                    onClicked: MatusFaceService.pickImage()
                }
            }

            // Username title
            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignHCenter
                horizontalAlignment: Text.AlignHCenter
                text: MatusSystemService.username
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
                text: "Uptime: " + MatusSystemService.uptimeString + " • " + MatusSystemService.distroName
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
            }
        }
    }
}
