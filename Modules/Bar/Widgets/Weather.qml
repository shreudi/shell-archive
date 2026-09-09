import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Bar.Components

// Weather widget, clock material-form styling: gray outer pill with
// asymmetric padding wrapping a primary icon pill + temperature text.
MatusBarWidget {
    id: root

    // Hover burst follows the conditions — sun for clear, flipped ghost
    // (reads as a cloud) for cloud/fog, neutral circle for precipitation
    readonly property int hoverShape: {
        const icon = MatusWeatherService.iconName;
        if (icon === "wb_sunny")
            return MaterialShape.Shape.Sunny;
        if (icon === "wb_cloudy" || icon === "cloud" || icon === "foggy")
            return MaterialShape.Shape.Ghostish;
        return MaterialShape.Shape.Circle;
    }

    // Whole-widget background pill. Asymmetric padding:
    // the icon side has less padding than the text side
    Item {
        readonly property bool iconRight: MatusConfig.services.weather.iconSide === "right"
        readonly property int padLeft: Math.round((iconRight ? 8 : 4) * Theming.paddingMultiplier)
        readonly property int padRight: Math.round((iconRight ? 4 : 8) * Theming.paddingMultiplier)

        width: implicitWidth
        height: implicitHeight
        implicitWidth: weatherRow.implicitWidth + padLeft + padRight
        implicitHeight: 32 * Theming.paddingMultiplier // slightly larger than bar pill

        Rectangle {
            anchors.fill: parent
            radius: Theming.radiusPill
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
        }

        // Hover / press state layer — same tint pattern as the pill widget family
        Rectangle {
            anchors.fill: parent
            radius: Theming.radiusPill
            color: Theming.withAlpha(Theming.surfaceOn, root.containsPress ? Theming.opacityPress : root.containsMouse ? Theming.opacityHover : 0)

            Behavior on color {
                MatusBarColorAnimation {}
            }
        }

        RowLayout {
            id: weatherRow

            anchors.verticalCenter: parent.verticalCenter
            x: parent.padLeft
            spacing: Theming.spacingSm
            // Flips visual order so the icon pill sits on the configured side
            layoutDirection: parent.iconRight ? Qt.RightToLeft : Qt.LeftToRight

            // Icon pill — primary background that blooms on hover into a
            // condition-themed burst (built-in M3 shape morph, duration
            // follows the speed scale)
            MaterialShape {
                Layout.alignment: Qt.AlignVCenter

                implicitWidth: weatherIcon.implicitWidth + Math.round(12 * Theming.paddingMultiplier)
                implicitHeight: Math.round(26 * Theming.paddingMultiplier)
                shape: root.containsMouse ? root.hoverShape : MaterialShape.Shape.Pill
                color: Theming.primary
                animationDuration: Theming.motionDurationSlowEffects
                // Ghost flips 180° so its scalloped edge reads as cloud bumps
                rotation: root.containsMouse && root.hoverShape === MaterialShape.Shape.Ghostish ? 180 : 0
                scale: root.containsMouse ? 1.06 : 1

                Behavior on scale {
                    NumberAnimation {
                        duration: Theming.motionDurationSlowEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveSlowEffects
                    }
                }

                Behavior on rotation {
                    NumberAnimation {
                        duration: Theming.motionDurationSlowEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveSlowEffects
                    }
                }

                MatusIcon {
                    id: weatherIcon

                    anchors.centerIn: parent
                    fill: 1
                    text: MatusWeatherService.iconName
                    color: Theming.primaryOn
                    font.pixelSize: Theming.fontSizeSmall
                    // Counter-rotates so the pill's cloud flip never turns
                    // the glyph upside-down
                    rotation: -parent.rotation
                }
            }

            Text {
                Layout.alignment: Qt.AlignVCenter

                text: MatusWeatherService.loading ? "..." : MatusWeatherService.temperature
                color: Theming.primary
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                font.variableAxes: Theming.fontAxesMedium
            }
        }

        // Weather refresh — glyph pops in with the shared entrance preset
        // (skipped under the pointer so the pop never fights the hover springs)
        PopAnim {
            id: refreshPop

            target: weatherIcon
        }

        Connections {
            function onIconNameChanged() {
                if (root.containsMouse)
                    return;

                refreshPop.reset();
                refreshPop.start();
            }

            target: MatusWeatherService
        }
    }
}
