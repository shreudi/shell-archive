pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Modules.Bar.Components
import qs.Modules.Bar.Widgets as BarWidgets

// Dynamic Island idle glances
RowLayout {
    id: root

    // --- Public API ---
    readonly property string groupStyle: MatusConfig.bar.island.groupStyle

    // --- Local State ---
    // Layout filtered to known, currently-available glances (battery hides
    // itself when no cell is present); falls back to the clock so the idle
    // row never empties.
    readonly property var glances: {
        const known = ["clock", "weather", "network", "notifications", "dotSpacer"];
        const list = (MatusConfig.bar.island.layout || []).filter(id => known.indexOf(id) >= 0 || (id === "battery" && MatusBatteryService.isPresent));
        return list.length > 0 ? list : ["clock"];
    }

    // Text-form clock/weather carry 8px side padding apiece (breathing room
    // for the grouped top bar). With no island chrome that padding stacks
    // onto the row gaps — clock→weather reads ~24px vs 8px between the icon
    // glances — so cancel it and let `spacing` alone own every gap.
    function slotPadCompensation(id) {
        if (root.groupStyle !== "none")
            return 0;
        if (id === "clock")
            return MatusConfig.bar.island.clock.style === "simple" ? -Math.round(8 * Theming.paddingMultiplier) : 0;
        if (id === "weather")
            return MatusConfig.bar.island.weather.style === "simple" ? -Math.round(8 * Theming.paddingMultiplier) : 0;
        return 0;
    }

    function glanceComponent(id) {
        switch (id) {
        case "clock":
            return clockGlance;
        case "weather":
            return weatherGlance;
        case "network":
            return networkGlance;
        case "battery":
            return batteryGlance;
        case "notifications":
            return notificationGlance;
        default:
            return dotGlance;
        }
    }

    spacing: {
        if (root.groupStyle === "segmented")
            return Math.round(2 * Theming.spacingMultiplier);
        if (root.groupStyle === "pills")
            return Math.round(MatusConfig.bar.groupPillSpacing * Theming.spacingMultiplier);
        return Theming.spacing;
    }

    // One group-wrapped glance slot per layout entry
    Repeater {
        model: root.glances

        delegate: MatusBarGroup {
            id: slot

            required property string modelData
            required property int index

            readonly property int padCompensation: root.slotPadCompensation(slot.modelData)

            groupStyle: root.groupStyle
            positionIndex: slot.index
            positionCount: root.glances.length
            Layout.alignment: Qt.AlignVCenter
            Layout.leftMargin: slot.padCompensation
            Layout.rightMargin: slot.padCompensation

            Loader {
                sourceComponent: root.glanceComponent(slot.modelData)
                onLoaded: {
                    // Duck-typed chrome contract, same as MatusBarSection.GroupSlot
                    if (item && ("selfChrome" in item))
                        slot.selfChrome = Qt.binding(() => item.selfChrome);
                    else
                        slot.selfChrome = false;
                    if (item && ("noChrome" in item))
                        slot.noChrome = Qt.binding(() => item.noChrome);
                    else
                        slot.noChrome = false;
                    if (item && ("groupColor" in item))
                        item.groupColor = Qt.binding(() => slot.groupColor);
                    if (item && ("groupStyle" in item))
                        item.groupStyle = Qt.binding(() => slot.groupStyle);
                    if (item && ("slotStartRadius" in item)) {
                        item.slotStartRadius = Qt.binding(() => slot.startRadius);
                        item.slotEndRadius = Qt.binding(() => slot.endRadius);
                    } else if (("slotStartRadius" in item) !== ("slotEndRadius" in item)) {
                        // Half-declared seam contract would silently clip one side wrong
                        MatusLogger.warn("Island", slot.modelData + " declares only one of slotStartRadius/slotEndRadius");
                    }
                }
            }
        }
    }

    // --- Idle Glance Components ---
    Component {
        id: clockGlance

        BarWidgets.Clock {
            clockStyle: MatusConfig.bar.island.clock.style
            clockFormat: MatusConfig.bar.island.clock.format
            showDate: MatusConfig.bar.island.clock.showDate
            pillSide: MatusConfig.bar.island.clock.pillSide
            interactive: false
        }
    }

    Component {
        id: weatherGlance

        BarWidgets.Weather {
            weatherStyle: MatusConfig.bar.island.weather.style
            iconSide: MatusConfig.bar.island.weather.iconSide
            interactive: false
        }
    }

    Component {
        id: networkGlance

        IslandNetwork {}
    }

    Component {
        id: batteryGlance

        IslandBattery {}
    }

    Component {
        id: notificationGlance

        IslandNotificationIndicator {}
    }

    // Pure separator — never draws background group chrome in any bar mode
    Component {
        id: dotGlance

        BarWidgets.DotSpacer {
            groupStyle: root.groupStyle
        }
    }
}
