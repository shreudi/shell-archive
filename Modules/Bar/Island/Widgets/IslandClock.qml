pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Visual

// Clock & glances widget for the Dynamic Island rest state:
// Presents time in tabular figures with weather and battery glances.
RowLayout {
    id: root

    // --- Public API ---
    readonly property string timeString: Qt.formatTime(systemClock.date, MatusConfig.bar.widgets.clock.format)
    readonly property bool batteryLow: MatusBatteryService.isPresent && !MatusBatteryService.isCharging && MatusBatteryService.percentage <= 15

    spacing: Theming.spacingMd

    SystemClock {
        id: systemClock

        precision: SystemClock.Minutes
    }

    MatusText {
        text: root.timeString
        color: Theming.surfaceOn
        size: Theming.fontSizeSmall
        weight: MatusText.Weight.DemiBold
        features: ({
                "tnum": 1
            })
        Layout.alignment: Qt.AlignVCenter
    }

    MatusText {
        text: "•"
        color: Theming.surfaceOn
        opacity: 0.5
        size: Theming.fontSizeSmall
        weight: MatusText.Weight.Medium
        Layout.alignment: Qt.AlignVCenter
    }

    // Weather glance
    RowLayout {
        visible: MatusWeatherService.temperature !== ""
        spacing: Math.round(6 * Theming.spacingMultiplier)
        Layout.alignment: Qt.AlignVCenter

        MatusText {
            text: MatusWeatherService.temperature
            color: Theming.surfaceOn
            size: Theming.fontSizeSmall
            weight: MatusText.Weight.DemiBold
        }

        MatusIcon {
            text: MatusWeatherService.iconName
            color: Theming.surfaceOn
            font.pixelSize: Theming.iconSize
        }
    }

    MatusText {
        visible: MatusBatteryService.isPresent
        text: "•"
        color: Theming.surfaceOn
        opacity: 0.5
        size: Theming.fontSizeSmall
        weight: MatusText.Weight.Medium
        Layout.alignment: Qt.AlignVCenter
    }

    // Battery glance
    RowLayout {
        visible: MatusBatteryService.isPresent
        spacing: Theming.spacingXs
        Layout.alignment: Qt.AlignVCenter

        MatusText {
            text: MatusBatteryService.percentage + "%"
            color: root.batteryLow ? Theming.error : Theming.surfaceOn
            size: Theming.fontSizeSmall
            weight: MatusText.Weight.DemiBold
        }
    }
}
