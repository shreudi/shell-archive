pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Visual

// Decoupled lockscreen clock: oversized digital time digits paired with
// a centered date and live weather information column on the right.
RowLayout {
    id: root

    // --- Local State ---
    readonly property date now: clock.date
    readonly property string hours: now.getHours().toString().padStart(2, "0")
    readonly property string minutes: now.getMinutes().toString().padStart(2, "0")
    readonly property string timeString: hours + ":" + minutes
    readonly property string dateString: Qt.formatDate(now, "ddd, MMM d")
    readonly property bool hasWeather: MatusWeatherService.temperature !== ""

    // --- Layout & Geometry ---
    spacing: Math.round(18 * Theming.spacingMultiplier)

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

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
                Layout.preferredWidth: 6
                Layout.preferredHeight: 6
                radius: 6 / 2
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            }

            MatusText {
                visible: MatusWeatherService.description !== ""
                text: MatusWeatherService.description
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                size: Math.round(18 * Theming.fontMultiplier)
                axes: ({
                        "wght": 500,
                        "wdth": 100,
                        "ROND": 100
                    })
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }
}
