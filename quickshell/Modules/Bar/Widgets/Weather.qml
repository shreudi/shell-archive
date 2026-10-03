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

    // Segmented seam corners — MatusBarSection injects group radii into these
    property alias slotStartRadius: ripple.slotStartRadius
    property alias slotEndRadius: ripple.slotEndRadius

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    implicitWidth: loader.implicitWidth
    implicitHeight: loader.implicitHeight
    width: implicitWidth
    height: implicitHeight

    onPressed: function (mouse) {
        ripple.triggerRipple(mouse.x, mouse.y);
    }
    onClicked: MatusOverlays.toggleDashboard("weather", root)

    MatusSlotRipple {
        id: ripple

        anchors.fill: parent
    }

    Loader {
        id: loader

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
            implicitHeight: Theming.barPillHeight
            width: implicitWidth
            height: implicitHeight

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

                MatusText {
                    id: tempText

                    Layout.alignment: Qt.AlignVCenter

                    text: MatusWeatherService.loading ? "..." : MatusWeatherService.temperature
                    color: Theming.primary
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Medium
                }
            }

            // Weather refresh — glyph pops in with the shared entrance preset
            // (skipped under the pointer so the pop never fights the hover springs)
            PopAnim {
                id: refreshPop

                target: weatherIcon
            }

            // Hover pop — staggered icon → temperature cascade on the shared preset
            PopAnim {
                id: tempPop

                delayBase: 40
                target: tempText
            }

            HoverCascade {
                pops: [refreshPop, tempPop]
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
            width: implicitWidth
            height: implicitHeight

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

                MatusText {
                    id: tempText

                    Layout.alignment: Qt.AlignVCenter
                    // optical centering move abit down because font dont look centered
                    Layout.topMargin: Math.round(2.5 * Theming.fontMultiplier)

                    text: MatusWeatherService.loading ? "..." : MatusWeatherService.temperature
                    color: Theming.surfaceOn
                    size: Theming.fontSizeNormal
                }

                // Weather refresh — glyph pops in with the shared entrance preset
                PopAnim {
                    id: refreshPop

                    target: textIcon
                }

                // Hover pop — staggered icon → temperature cascade on the shared preset
                PopAnim {
                    id: tempPop

                    delayBase: 40
                    target: tempText
                }

                HoverCascade {
                    pops: [refreshPop, tempPop]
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

    // Hover cascade — replays a staggered PopAnim set when the pointer enters
    component HoverCascade: Connections {
        property var pops: []

        function onContainsMouseChanged() {
            if (!root.containsMouse)
                return;

            for (let i = 0; i < pops.length; i++) {
                pops[i].reset();
                pops[i].start();
            }
        }

        target: root
    }
}
