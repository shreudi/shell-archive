pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

// Source-color index tile for the Style page — same chrome as ThemeSettings'
// scheme tiles (press radius morph, hover lift, state scrim, ripple) and the
// same 3-segment color circle: top = raw source color, bottom-left =
// primaryContainer, bottom-right = surfaceContainer for that index. Falls
// back to a source-only circle while the trio is still generating.
Rectangle {
    id: tile

    // --- Public API ---
    property var colors: []
    property string label: ""
    property bool active: false

    // --- Local State ---
    readonly property real pressedRadius: Math.round(8 * Theming.radiusMultiplier)
    readonly property real stateOpacity: !enabled ? 0 : ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0

    signal clicked

    radius: ma.containsPress ? tile.pressedRadius : Theming.radiusLg
    color: tile.active ? Theming.primary : Theming.secondaryContainer
    scale: enabled && ma.containsMouse ? 1.02 : 1.0
    z: enabled && ma.containsMouse ? 1 : 0

    onColorsChanged: swatch.requestPaint()

    // Hover/press state scrim over the tile color
    Rectangle {
        anchors.fill: parent
        radius: tile.radius
        color: Theming.withAlpha(tile.active ? Theming.primaryOn : Theming.primary, tile.stateOpacity)

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort3
            }
        }
    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: tile.radius
        rippleColor: tile.active ? Theming.primaryOn : Theming.primary
    }

    // Swatch circle + index label
    Column {
        anchors.centerIn: parent
        spacing: Theming.spacingSm

        Canvas {
            id: swatch

            anchors.horizontalCenter: parent.horizontalCenter
            width: 56 * Theming.paddingMultiplier
            height: width
            antialiasing: true

            onPaint: {
                var ctx = getContext("2d");
                var cx = width / 2, cy = height / 2, r = width / 2;
                ctx.clearRect(0, 0, width, height);
                if (tile.colors.length === 0)
                    return;
                if (tile.colors.length < 3) {
                    // Trio still generating — full circle of the raw source color.
                    ctx.beginPath();
                    ctx.arc(cx, cy, r, 0, 2 * Math.PI);
                    ctx.closePath();
                    ctx.fillStyle = tile.colors[0];
                    ctx.fill();
                    return;
                }
                // Top half: source color
                ctx.beginPath();
                ctx.moveTo(cx, cy);
                ctx.arc(cx, cy, r, Math.PI, 2 * Math.PI);
                ctx.closePath();
                ctx.fillStyle = tile.colors[0];
                ctx.fill();
                // Bottom-left: primaryContainer
                ctx.beginPath();
                ctx.moveTo(cx, cy);
                ctx.arc(cx, cy, r, Math.PI, Math.PI * 0.5, true);
                ctx.closePath();
                ctx.fillStyle = tile.colors[1];
                ctx.fill();
                // Bottom-right: surfaceContainer
                ctx.beginPath();
                ctx.moveTo(cx, cy);
                ctx.arc(cx, cy, r, Math.PI * 0.5, 2 * Math.PI, true);
                ctx.closePath();
                ctx.fillStyle = tile.colors[2];
                ctx.fill();
            }
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: tile.label
            color: tile.active ? Theming.primaryOn : Theming.secondaryContainerOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSmaller
            font.variableAxes: Theming.fontAxesMedium

            Behavior on color {
                ColorAnimation {
                    duration: Theming.plainDurationShort3
                }
            }
        }
    }

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        // No swatch yet (loading/failed run) → not clickable.
        enabled: tile.colors.length > 0
        onPressed: function (mouse) {
            ripple.triggerRipple(mouse.x, mouse.y);
        }
        onClicked: tile.clicked()
    }

    Behavior on radius {
        NumberAnimation {
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }

    Behavior on color {
        ColorAnimation {
            duration: Theming.plainDurationShort3
        }
    }

    Behavior on scale {
        NumberAnimation {
            duration: Theming.motionDurationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastEffects
        }
    }
}
