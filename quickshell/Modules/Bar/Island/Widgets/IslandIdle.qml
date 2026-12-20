pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Modules.Bar.Components
import qs.Modules.Bar.Widgets as BarWidgets

// Dynamic Island idle glances
Item {
    id: root

    // --- Public API ---
    readonly property string groupStyle: MatusConfig.bar.island.groupStyle
    readonly property string centeredWidget: MatusConfig.bar.island.centeredWidget

    // --- Local State ---
    // Layout filtered to known glances; falls back to the clock so the idle
    // row never empties.
    readonly property var glances: {
        const known = ["clock", "weather", "network", "notifications", "battery", "dotSpacer"]
        const list = (MatusConfig.bar.island.layout || []).filter(id => known.indexOf(id) >= 0)
        return list.length > 0 ? list : ["clock"]
    }
    readonly property int midIndex: centeredWidget !== "" ? glances.indexOf(centeredWidget) : -1
    readonly property bool centerPinned: midIndex >= 0
    readonly property var leftHalf: centerPinned ? glances.slice(0, midIndex) : []
    readonly property var rightHalf: centerPinned ? glances.slice(midIndex + 1) : []
    readonly property real slotSpacing: {
        if (root.groupStyle === "segmented")
            return Math.round(2 * Theming.spacingMultiplier)
        if (root.groupStyle === "pills")
            return Math.round(MatusConfig.bar.groupPillSpacing * Theming.spacingMultiplier)
        return Theming.spacing
    }

    // Text-form clock/weather carry side padding apiece (breathing room
    // for the grouped top bar). With no island chrome that padding stacks
    // onto the row gaps, so cancel it and let `slotSpacing` alone own every gap.
    function slotPadCompensation(id) {
        if (root.groupStyle !== "none")
            return 0
        if (id === "clock")
            return MatusConfig.bar.island.clock.style === "simple" ? -Math.round(10 * Theming.paddingMultiplier) : 0
        if (id === "weather")
            return MatusConfig.bar.island.weather.style === "simple" ? -Math.round(10 * Theming.paddingMultiplier) : 0
        return 0
    }

    function glanceComponent(id) {
        switch (id) {
        case "clock":
            return clockGlance
        case "weather":
            return weatherGlance
        case "network":
            return networkGlance
        case "battery":
            return batteryGlance
        case "notifications":
            return notificationGlance
        default:
            return dotGlance
        }
    }

    // --- Geometry ---
    implicitWidth: {
        if (!centerPinned)
            return normalRow.implicitWidth
        const leftW = leftHalf.length > 0 ? (leftRow.implicitWidth + slotSpacing) : 0
        const rightW = rightHalf.length > 0 ? (rightRow.implicitWidth + slotSpacing) : 0
        return 2 * Math.max(leftW, rightW) + middleSlot.implicitWidth
    }
    implicitHeight: centerPinned ? Math.max(middleSlot.implicitHeight, leftRow.implicitHeight, rightRow.implicitHeight) : normalRow.implicitHeight
    width: implicitWidth
    height: implicitHeight

    // Sequential layout when no glance is pinned
    RowLayout {
        id: normalRow

        visible: !root.centerPinned
        anchors.centerIn: parent
        spacing: root.slotSpacing

        Repeater {
            model: root.centerPinned ? [] : root.glances
            delegate: GlanceSlot {}
        }
    }

    // Left half — anchored to the pinned glance's left edge
    RowLayout {
        id: leftRow

        visible: root.centerPinned
        spacing: root.slotSpacing
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: middleSlot.left
        anchors.rightMargin: root.slotSpacing

        Repeater {
            model: root.centerPinned ? root.leftHalf : []
            delegate: GlanceSlot {}
        }
    }

    // Pinned center glance
    GlanceSlot {
        id: middleSlot

        visible: root.centerPinned
        anchors.centerIn: parent
        modelData: root.centerPinned ? root.glances[root.midIndex] : ""
        index: root.centerPinned ? root.midIndex : 0
    }

    // Right half — anchored to the pinned glance's right edge
    RowLayout {
        id: rightRow

        visible: root.centerPinned
        spacing: root.slotSpacing
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: middleSlot.right
        anchors.leftMargin: root.slotSpacing

        Repeater {
            model: root.centerPinned ? root.rightHalf : []
            delegate: GlanceSlot {
                indexOffset: root.midIndex + 1
            }
        }
    }

    // --- Idle Glance Components ---
    Component {
        id: clockGlance

        BarWidgets.Clock {
            clockStyle: MatusConfig.bar.island.clock.style
            clockFormat: MatusConfig.services.clock.format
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
            showIcon: MatusConfig.bar.island.weather.showIcon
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

    component GlanceSlot: MatusBarGroup {
        id: slot

        required property string modelData
        required property int index
        property int indexOffset: 0

        readonly property int padCompensation: root.slotPadCompensation(slot.modelData)

        groupStyle: root.groupStyle
        positionIndex: slot.indexOffset + slot.index
        positionCount: root.glances.length
        Layout.alignment: Qt.AlignVCenter
        Layout.leftMargin: slot.padCompensation
        Layout.rightMargin: slot.padCompensation

        Loader {
            active: slot.modelData !== ""
            sourceComponent: slot.modelData !== "" ? root.glanceComponent(slot.modelData) : null
            onLoaded: {
                // Duck-typed chrome contract, same as MatusBarSection.GroupSlot
                if (item && ("selfChrome" in item))
                    slot.selfChrome = Qt.binding(() => item.selfChrome)
                else
                    slot.selfChrome = false
                if (item && ("noChrome" in item))
                    slot.noChrome = Qt.binding(() => item.noChrome)
                else
                    slot.noChrome = false
                if (item && ("groupColor" in item))
                    item.groupColor = Qt.binding(() => slot.groupColor)
                if (item && ("groupOnColor" in item))
                    item.groupOnColor = Qt.binding(() => root.groupStyle === "none" ? Theming.surfaceOn : Theming.resolveBarGroupOnColor(MatusConfig.bar.groupColor))
                if (item && ("groupStyle" in item))
                    item.groupStyle = Qt.binding(() => slot.groupStyle)
                if (item && ("slotStartRadius" in item)) {
                    item.slotStartRadius = Qt.binding(() => slot.startRadius)
                    item.slotEndRadius = Qt.binding(() => slot.endRadius)
                } else if (item && ("slotStartRadius" in item) !== ("slotEndRadius" in item)) {
                    // Half-declared seam contract would silently clip one side wrong
                    MatusLogger.warn("Island", slot.modelData + " declares only one of slotStartRadius/slotEndRadius")
                }
            }
        }
    }
}
