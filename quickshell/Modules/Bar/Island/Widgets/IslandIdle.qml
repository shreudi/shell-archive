pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Modules.Bar.Components
import qs.Modules.Bar.Widgets as BarWidgets

// Dynamic Island Idle glances:
// Reuses Bar Widgets (Clock, Weather) configured via MatusConfig.bar.island.
RowLayout {
    id: root

    // --- Public API ---
    readonly property string islandStyle: MatusConfig.bar.island.style
    readonly property bool isSimple: islandStyle === "simple"
    readonly property bool isPixel: islandStyle === "pixel"
    readonly property bool isMaterial: islandStyle === "material"
    readonly property string groupStyle: isMaterial ? MatusConfig.bar.island.groupStyle : "none"

    // --- Local State ---
    // Idle never renders empty — the clock is the forced fallback glance
    readonly property bool showClock: MatusConfig.bar.island.showClock || !showWeather
    readonly property bool showWeather: !isPixel && MatusConfig.bar.island.showWeather
    readonly property bool showDotSpacer: isSimple && MatusConfig.bar.island.dotSpacer && showClock && showWeather

    // Visible items tracking for position index and count in segmented mode
    readonly property var visibleWidgets: {
        const list = [];
        if (showClock)
            list.push("clock");
        if (showWeather)
            list.push("weather");
        return list;
    }
    readonly property int totalVisible: visibleWidgets.length

    spacing: {
        if (groupStyle === "segmented")
            return Math.round(2 * Theming.spacingMultiplier);
        if (groupStyle === "pills")
            return Math.round(MatusConfig.bar.groupPillSpacing * Theming.spacingMultiplier);
        return Theming.spacingSm;
    }

    // Weather Slot
    MatusBarGroup {
        id: weatherSlot

        visible: root.showWeather
        groupStyle: root.groupStyle
        positionIndex: root.visibleWidgets.indexOf("weather")
        positionCount: root.totalVisible
        Layout.alignment: Qt.AlignVCenter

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

        BarWidgets.Clock {
            id: clockWidget

            clockStyle: root.islandStyle
            clockFormat: MatusConfig.bar.island.clock.format
            showDate: MatusConfig.bar.island.clock.showDate
            pillSide: MatusConfig.bar.island.clock.pillSide
            interactive: false
        }
    }
}
