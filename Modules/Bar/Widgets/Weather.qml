import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Bar.Components

// Weather widget with two forms: "material" (primary icon pill + temperature,
// hover burst) and "text" (plain glyph • temperature, clock text styling)
MouseArea {
    id: root

    // Same content breathing room the old base shell provided
    readonly property int padH: Math.round(Theming.spacingSm * Theming.paddingMultiplier)

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    implicitWidth: childrenRect.width + padH * 2
    implicitHeight: childrenRect.height
    width: implicitWidth
    height: implicitHeight

    onClicked: MatusOverlays.toggleDashboard("weather", root)

    Loader {
        x: root.padH

        sourceComponent: MatusConfig.services.weather.style === "text" ? textForm : materialForm
    }

    // Material form: primary icon pill + temperature text. Asymmetric padding:
    // the icon side has less padding than the text side. Hover burst follows
    // the conditions — sun for clear, 6-sided cookie for cloud/fog, neutral
    // circle for precipitation
    Component {
        id: materialForm

        Item {
            id: materialRoot

            readonly property bool iconRight: MatusConfig.services.weather.iconSide === "right"
            readonly property int hoverShape: {
                const icon = MatusWeatherService.iconName;
                if (icon === "clear_day")
                    return MaterialShape.Shape.Sunny;
                if (icon === "partly_cloudy_day" || icon === "cloud" || icon === "foggy")
                    return MaterialShape.Shape.Cookie6Sided;
                return MaterialShape.Shape.Circle;
            }
            readonly property int padLeft: Math.round((iconRight ? 8 : 4) * Theming.paddingMultiplier)
            readonly property int padRight: Math.round((iconRight ? 4 : 8) * Theming.paddingMultiplier)

            implicitWidth: weatherRow.implicitWidth + padLeft + padRight
            // Slightly larger than the bar pill in pill mode only segmented/none stay uniform
            implicitHeight: MatusConfig.bar.groupStyle === "pills" ? Math.round(34 * Theming.paddingMultiplier) : Theming.barPillHeight

            RowLayout {
                id: weatherRow

                anchors.verticalCenter: parent.verticalCenter
                x: parent.padLeft
                spacing: Theming.spacingSm
                layoutDirection: parent.iconRight ? Qt.RightToLeft : Qt.LeftToRight

                // Icon pill, primary background that blooms on hover into a
                // condition-themed burst (built-in M3 shape morph, duration
                // follows the speed scale)
                MaterialShape {
                    Layout.alignment: Qt.AlignVCenter

                    implicitWidth: weatherIcon.implicitWidth + Math.round(12 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(26 * Theming.paddingMultiplier)
                    shape: root.containsMouse ? materialRoot.hoverShape : MaterialShape.Shape.Pill
                    color: Theming.primary
                    animationDuration: MatusMotion.durationSlowEffects
                    scale: root.containsMouse ? 1.06 : 1

                    Behavior on scale {
                        MatusAnim {
                            type: MatusAnim.SlowEffects
                        }
                    }

                    MatusIcon {
                        id: weatherIcon

                        anchors.centerIn: parent
                        fill: 1
                        text: MatusWeatherService.iconName
                        color: Theming.primaryOn
                        font.pixelSize: Theming.fontSizeSmall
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

    // Text form: plain glyph • temperature in primary, matching the clock text form
    Component {
        id: textForm

        Item {
            readonly property bool iconRight: MatusConfig.services.weather.iconSide === "right"
            readonly property int hPad: Math.round(8 * Theming.paddingMultiplier)

            implicitWidth: textRow.implicitWidth + hPad * 2
            implicitHeight: Theming.barPillHeight

            RowLayout {
                id: textRow

                x: parent.hPad
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theming.spacingSm
                layoutDirection: parent.iconRight ? Qt.RightToLeft : Qt.LeftToRight

                MatusIcon {
                    id: textIcon

                    Layout.alignment: Qt.AlignVCenter
                    text: MatusWeatherService.iconName
                    color: Theming.primary
                    font.pixelSize: Theming.iconSize
                }

                RowLayout {
                    Layout.alignment: Qt.AlignVCenter

                    Text {
                        Layout.alignment: Qt.AlignVCenter
                        // optical centering move abit down because font dont look centered
                        Layout.topMargin: Math.round(2 * Theming.fontMultiplier)

                        text: MatusWeatherService.loading ? "..." : MatusWeatherService.temperature
                        color: Theming.primary
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesMedium
                    }
                }

                // Weather refresh — glyph pops in with the shared entrance preset
                PopAnim {
                    id: refreshPop

                    target: textIcon
                }
            }

            Connections {
                function onIconNameChanged() {
                    refreshPop.reset();
                    refreshPop.start();
                }

                target: MatusWeatherService
            }
        }
    }
}
