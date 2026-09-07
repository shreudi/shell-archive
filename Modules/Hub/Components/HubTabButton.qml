pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Visual

// Unified Hub sidebar button — tab pills and the user tile are one component.
// Pill-shaped at rest, morphs to a small radius on press and holds a soft
// square while active (MatusButton radius-morph pattern). showAvatar swaps
// the tab icon for the live user avatar + username/uptime.
Rectangle {
    id: root

    // --- Public API ---
    property string iconName: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool showAvatar: false

    // --- Local State ---
    // Rest is a pill (height / 2); press collapses to a small radius, active holds a soft square.
    readonly property real targetRadius: ma.containsPress ? Math.round(8 * Theming.radiusMultiplier) : root.active ? Math.round(12 * Theming.radiusMultiplier) : root.height / 2
    readonly property real stateOpacity: ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0

    signal clicked

    // --- Bindings ---
    Layout.fillWidth: true
    implicitHeight: Theming.rowHeightTall
    topLeftRadius: root.targetRadius
    topRightRadius: root.targetRadius
    bottomLeftRadius: root.targetRadius
    bottomRightRadius: root.targetRadius
    color: root.active ? Theming.primaryContainer : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)
    opacity: root.enabled ? 1 : Theming.opacityDisabled

    // Hover/press state overlay
    Rectangle {
        anchors.fill: parent
        radius: root.topLeftRadius
        color: Theming.withAlpha(root.active ? Theming.primaryContainerOn : Theming.surfaceOn, root.stateOpacity)

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort3
            }
        }
    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: root.topLeftRadius
        rippleColor: root.active ? Theming.primaryContainerOn : Theming.surfaceOn
    }

    // Icon/avatar + title/subtitle row
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingMd
        z: 1

        // Tab icon
        MatusIcon {
            visible: !root.showAvatar
            text: root.iconName
            color: root.active ? Theming.primaryContainerOn : Theming.surfaceOn
            font.pixelSize: Theming.iconSizeMd
            Layout.alignment: Qt.AlignVCenter
        }

        // Live user avatar (ClippingRectangle clips natively — no FBO mask workaround)
        Item {
            visible: root.showAvatar
            implicitWidth: Theming.iconCircleSize * 1.2
            implicitHeight: Theming.iconCircleSize * 1.2
            Layout.alignment: Qt.AlignVCenter

            ClippingRectangle {
                anchors.fill: parent
                radius: width / 2
                color: Theming.primaryContainer

                Image {
                    id: faceImage

                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    smooth: true
                    mipmap: true
                    sourceSize.width: width * 2
                    sourceSize.height: height * 2
                    source: MatusFaceService.faceUrl
                    cache: false
                    visible: status === Image.Ready
                }

                // account profile circle fallback
                MatusIcon {
                    anchors.centerIn: parent
                    text: "account_circle"
                    fill: 1
                    color: Theming.primaryContainerOn
                    font.pixelSize: Theming.iconSizeLg
                    visible: faceImage.status !== Image.Ready
                }
            }
        }

        // Title/subtitle (username/uptime when showAvatar)
        ColumnLayout {
            spacing: 0

            Text {
                Layout.fillWidth: true
                text: root.showAvatar ? MatusSystemService.username : root.title
                color: root.active ? Theming.primaryContainerOn : Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: root.showAvatar ? Theming.fontSizeLarge : Theming.fontSizeNormal
                font.variableAxes: root.showAvatar ? Theming.fontAxesDemiBold : (root.active ? Theming.fontAxesMedium : Theming.fontAxesRegular)
                elide: Text.ElideRight
            }

            Text {
                Layout.fillWidth: true
                text: root.showAvatar ? "up " + MatusSystemService.uptimeString : root.subtitle
                color: root.active ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: root.showAvatar ? Theming.fontSizeSmall : Theming.fontSizeSmaller
                elide: Text.ElideRight
            }
        }
    }

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: function (mouse) {
            ripple.triggerRipple(mouse.x, mouse.y);
        }
        onClicked: root.clicked()
    }

    Behavior on color {
        ColorAnimation {
            duration: Theming.plainDurationShort3
        }
    }

    Behavior on topLeftRadius {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    Behavior on topRightRadius {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    Behavior on bottomLeftRadius {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    Behavior on bottomRightRadius {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }
}
