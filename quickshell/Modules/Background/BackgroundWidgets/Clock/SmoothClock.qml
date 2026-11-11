pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// Smooth clock widget
Item {
    id: root

    // --- Local State ---
    readonly property date now: clock.date
    readonly property string timeString: Qt.formatTime(now, MatusConfig.services.clock.format)
    readonly property string dateString: Qt.formatDate(now, "ddd, MMM d")
    readonly property bool hasWeather: MatusWeatherService.temperature !== ""
    readonly property bool showDateAndWeather: MatusConfig.backgroundWidgets.clock.smooth.showDateAndWeather

    // --- Layout & Geometry ---
    implicitWidth: contentLayout.implicitWidth
    implicitHeight: contentLayout.implicitHeight
    width: implicitWidth
    height: implicitHeight

    // Pre-entrance state — PopAnim.start() animates both to their final values
    opacity: 0.0
    scale: 0.9

    Component.onCompleted: Qt.callLater(popAnim.start)

    PopAnim {
        id: popAnim

        target: root
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    RowLayout {
        id: contentLayout

        spacing: Math.round(18 * Theming.spacingMultiplier)

        // Large digital time digits
        MatusText {
            text: root.timeString
            color: Theming.surfaceOn
            size: Math.round(96 * Theming.fontMultiplier)
            axes: ({
                    "wght": 700,
                    "wdth": 100,
                    "ROND": 100,
                    "opsz": 144
                })
            Layout.alignment: Qt.AlignVCenter
        }

        // Centered date and weather information column
        ColumnLayout {
            visible: root.showDateAndWeather
            Layout.alignment: Qt.AlignVCenter
            spacing: Math.round(4 * Theming.spacingMultiplier)

            // Date (e.g. "Fri, Jun 6")
            MatusText {
                text: root.dateString
                color: Theming.surfaceOn
                size: Math.round(22 * Theming.fontMultiplier)
                axes: ({
                        "wght": 600,
                        "wdth": 100,
                        "ROND": 100
                    })
                horizontalAlignment: Text.AlignLeft
                Layout.alignment: Qt.AlignLeft
            }

            // Weather row: icon + temperature + description inline
            RowLayout {
                visible: root.hasWeather
                spacing: Theming.spacingSm
                Layout.alignment: Qt.AlignHCenter

                MatusIcon {
                    text: MatusWeatherService.iconName !== "" ? MatusWeatherService.iconName : "wb_sunny"
                    fill: 1
                    color: Theming.surfaceOn
                    font.pixelSize: Math.round(22 * Theming.fontMultiplier)
                    Layout.alignment: Qt.AlignVCenter
                }

                MatusText {
                    text: MatusWeatherService.temperature
                    color: Theming.surfaceOn
                    size: Math.round(22 * Theming.fontMultiplier)
                    axes: ({
                            "wght": 600,
                            "wdth": 100,
                            "ROND": 100
                        })
                    Layout.alignment: Qt.AlignVCenter
                }

                Rectangle {
                    visible: MatusWeatherService.description !== ""
                    Layout.preferredWidth: 6
                    Layout.preferredHeight: 6
                    radius: 6 / 2
                    color: Theming.surfaceOn
                    Layout.alignment: Qt.AlignVCenter
                }

                MatusText {
                    visible: MatusWeatherService.description !== ""
                    text: MatusWeatherService.description
                    color: Theming.surfaceOn
                    size: Math.round(22 * Theming.fontMultiplier)
                    axes: ({
                            "wght": 600,
                            "wdth": 100,
                            "ROND": 100
                        })
                    Layout.alignment: Qt.AlignVCenter
                }
            }
        }
    }
}
