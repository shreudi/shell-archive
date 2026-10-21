pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Modules.Bar.Components
import qs.Modules.Bar.Widgets as BarWidgets

// Dynamic Island Idle glances:
// Reuses Bar Widgets (Clock, Weather) and Island status glances (Network, Battery, Notification).
// Network, Battery, and Notification can be positioned on the left or right of Clock + Weather.
RowLayout {
    id: root

    // --- Public API ---
    readonly property string islandStyle: MatusConfig.bar.island.style
    readonly property bool isSimple: islandStyle === "simple"
    readonly property bool isPixel: islandStyle === "pixel"
    readonly property bool isMaterial: islandStyle === "material"
    readonly property string groupStyle: isMaterial ? MatusConfig.bar.island.groupStyle : "none"

    // --- Local State ---
    readonly property string networkSide: MatusConfig.bar.island.network.side ?? "right"
    readonly property string batterySide: MatusConfig.bar.island.battery.side ?? "right"
    readonly property string notifSide: MatusConfig.bar.island.notifications.side ?? "right"
    readonly property bool isNetworkLeft: networkSide === "left"
    readonly property bool isBatteryLeft: batterySide === "left"
    readonly property bool isNotifLeft: notifSide === "left"
    readonly property bool isNetworkRight: !isNetworkLeft
    readonly property bool isBatteryRight: !isBatteryLeft
    readonly property bool isNotifRight: !isNotifLeft

    readonly property bool showWeather: !isPixel && MatusConfig.bar.island.showWeather
    readonly property bool showNetwork: MatusConfig.bar.island.showNetwork
    readonly property bool showBattery: MatusConfig.bar.island.showBattery && MatusBatteryService.isPresent
    readonly property bool showNotifications: MatusConfig.bar.island.showNotifications

    // Idle never renders empty — the clock is the forced fallback glance
    readonly property bool showClock: MatusConfig.bar.island.showClock || (!showWeather && !showNetwork && !showBattery && !showNotifications)
    readonly property bool showDotSpacer: isSimple && MatusConfig.bar.island.dotSpacer && showClock && showWeather

    // Text-form Weather/Clock carry 8px side padding apiece so remove it
    readonly property int padCompensation: isSimple ? -Math.round(8 * Theming.paddingMultiplier) : 0

    // Visible items tracking for position index and count in segmented mode
    readonly property var visibleWidgets: {
        const list = [];
        if (showNotifications && isNotifLeft)
            list.push("notif_left");
        if (showBattery && isBatteryLeft)
            list.push("battery_left");
        if (showNetwork && isNetworkLeft)
            list.push("network_left");
        if (showWeather)
            list.push("weather");
        if (showClock)
            list.push("clock");
        if (showNetwork && isNetworkRight)
            list.push("network_right");
        if (showBattery && isBatteryRight)
            list.push("battery_right");
        if (showNotifications && isNotifRight)
            list.push("notif_right");
        return list;
    }
    readonly property int totalVisible: visibleWidgets.length

    spacing: {
        if (groupStyle === "segmented")
            return Math.round(2 * Theming.spacingMultiplier);
        if (groupStyle === "pills")
            return Math.round(MatusConfig.bar.groupPillSpacing * Theming.spacingMultiplier);
        return Theming.spacing;
    }

    // Notification Slot (left)
    MatusBarGroup {
        id: notifLeftSlot

        visible: root.showNotifications && root.isNotifLeft
        groupStyle: root.groupStyle
        positionIndex: root.visibleWidgets.indexOf("notif_left")
        positionCount: root.totalVisible
        Layout.alignment: Qt.AlignVCenter

        IslandNotificationIndicator {
            id: notifLeftWidget
        }
    }

    // Battery Slot (left)
    MatusBarGroup {
        id: batteryLeftSlot

        visible: root.showBattery && root.isBatteryLeft
        groupStyle: root.groupStyle
        positionIndex: root.visibleWidgets.indexOf("battery_left")
        positionCount: root.totalVisible
        Layout.alignment: Qt.AlignVCenter

        IslandBattery {
            id: batteryLeftWidget

            batteryStyle: MatusConfig.bar.island.battery.style
            showPercentage: MatusConfig.bar.island.battery.showPercentage
        }
    }

    // Network Slot (left)
    MatusBarGroup {
        id: networkLeftSlot

        visible: root.showNetwork && root.isNetworkLeft
        groupStyle: root.groupStyle
        positionIndex: root.visibleWidgets.indexOf("network_left")
        positionCount: root.totalVisible
        Layout.alignment: Qt.AlignVCenter

        IslandNetwork {
            id: networkLeftWidget
        }
    }

    // Weather Slot
    MatusBarGroup {
        id: weatherSlot

        visible: root.showWeather
        groupStyle: root.groupStyle
        positionIndex: root.visibleWidgets.indexOf("weather")
        positionCount: root.totalVisible
        Layout.alignment: Qt.AlignVCenter
        Layout.leftMargin: root.padCompensation
        Layout.rightMargin: root.padCompensation

        BarWidgets.Weather {
            id: weatherWidget

            weatherStyle: root.isMaterial ? "material" : "simple"
            iconSide: MatusConfig.bar.island.weather.iconSide
            interactive: false
        }
    }

    // Dot separator between clock and weather in simple mode
    BarWidgets.DotSpacer {
        visible: root.showDotSpacer
        groupStyle: root.groupStyle
        Layout.alignment: Qt.AlignVCenter
    }

    // Clock Slot
    MatusBarGroup {
        id: clockSlot

        visible: root.showClock
        groupStyle: root.groupStyle
        positionIndex: root.visibleWidgets.indexOf("clock")
        positionCount: root.totalVisible
        Layout.alignment: Qt.AlignVCenter
        Layout.leftMargin: root.padCompensation
        Layout.rightMargin: root.padCompensation

        BarWidgets.Clock {
            id: clockWidget

            clockStyle: root.islandStyle
            clockFormat: MatusConfig.bar.island.clock.format
            showDate: MatusConfig.bar.island.clock.showDate
            pillSide: MatusConfig.bar.island.clock.pillSide
            interactive: false
        }
    }

    // Network Slot (right)
    MatusBarGroup {
        id: networkRightSlot

        visible: root.showNetwork && root.isNetworkRight
        groupStyle: root.groupStyle
        positionIndex: root.visibleWidgets.indexOf("network_right")
        positionCount: root.totalVisible
        Layout.alignment: Qt.AlignVCenter

        IslandNetwork {
            id: networkRightWidget
        }
    }

    // Battery Slot (right)
    MatusBarGroup {
        id: batteryRightSlot

        visible: root.showBattery && root.isBatteryRight
        groupStyle: root.groupStyle
        positionIndex: root.visibleWidgets.indexOf("battery_right")
        positionCount: root.totalVisible
        Layout.alignment: Qt.AlignVCenter

        IslandBattery {
            id: batteryRightWidget

            batteryStyle: MatusConfig.bar.island.battery.style
            showPercentage: MatusConfig.bar.island.battery.showPercentage
        }
    }

    // Notification Slot (right)
    MatusBarGroup {
        id: notifRightSlot

        visible: root.showNotifications && root.isNotifRight
        groupStyle: root.groupStyle
        positionIndex: root.visibleWidgets.indexOf("notif_right")
        positionCount: root.totalVisible
        Layout.alignment: Qt.AlignVCenter

        IslandNotificationIndicator {
            id: notifRightWidget
        }
    }
}
