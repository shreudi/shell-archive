pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Components

MouseArea {
    id: root

    // --- Local State ---
    readonly property bool cpuWarning: MatusResourceService.cpuUsage >= MatusConfig.bar.widgets.monitors.cpuWarningThreshold
    readonly property bool memoryWarning: MatusResourceService.memUsage >= MatusConfig.bar.widgets.monitors.memoryWarningThreshold
    readonly property bool tempWarning: MatusResourceService.cpuTemp >= MatusConfig.bar.widgets.monitors.tempWarningThreshold
    readonly property bool gpuWarning: MatusGpuService.gpuUsage >= MatusConfig.bar.widgets.monitors.gpuWarningThreshold
    readonly property bool gpuTempWarning: MatusGpuService.gpuTemp >= MatusConfig.bar.widgets.monitors.gpuTempWarningThreshold
    readonly property color cpuAccent: cpuWarning ? Theming.error : Theming.primary
    readonly property color memoryAccent: memoryWarning ? Theming.error : Theming.surfaceOn
    readonly property color tempAccent: tempWarning ? Theming.error : Theming.primary
    readonly property color gpuAccent: gpuWarning ? Theming.error : Theming.surfaceOn
    readonly property color gpuTempAccent: gpuTempWarning ? Theming.error : Theming.primary

    // Content breathing room — the slot pill is painted by the group chrome
    readonly property int padH: Math.round(4 * Theming.paddingMultiplier)
    property real slotStartRadius: height / 2
    property real slotEndRadius: height / 2

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    implicitWidth: slotsRow.implicitWidth + padH * 2
    implicitHeight: Theming.barPillHeight
    width: implicitWidth
    height: implicitHeight

    onPressed: function (mouse) {
        ripple.triggerRipple(mouse.x, mouse.y);
    }
    onClicked: MatusOverlays.toggleSystemMonitor()

    MatusRipple {
        id: ripple

        anchors.fill: parent
        topLeftRadius: root.slotStartRadius
        bottomLeftRadius: root.slotStartRadius
        topRightRadius: root.slotEndRadius
        bottomRightRadius: root.slotEndRadius
    }

    // Resource monitor slots — rings plus optional percentage readouts.
    // The disk ring was retired when GPU metrics landed; MatusResourceService
    // still tracks diskUsage for a future revival.
    RowLayout {
        id: slotsRow

        x: root.padH
        anchors.verticalCenter: parent.verticalCenter
        spacing: Math.round(6 * Theming.spacingMultiplier)

        MonitorSlot {
            slotIndex: 0
            shown: MatusConfig.bar.widgets.monitors.showCpu
            value: MatusResourceService.cpuUsage / 100
            iconName: "memory"
            accent: root.cpuAccent
        }

        MonitorSlot {
            slotIndex: 1
            shown: MatusConfig.bar.widgets.monitors.showMemory
            value: MatusResourceService.memUsage / 100
            iconName: "memory_alt"
            accent: root.memoryAccent
        }

        MonitorSlot {
            slotIndex: 2
            shown: MatusConfig.bar.widgets.monitors.showTemp
            value: MatusResourceService.cpuTemp / 100
            iconName: "thermostat"
            accent: root.tempAccent
            labelSuffix: "°"
        }

        MonitorSlot {
            slotIndex: 3
            shown: MatusConfig.bar.widgets.monitors.showGpu
            value: MatusGpuService.gpuUsage / 100
            iconName: "developer_board"
            accent: root.gpuAccent
        }

        MonitorSlot {
            slotIndex: 4
            shown: MatusConfig.bar.widgets.monitors.showGpuTemp
            value: MatusGpuService.gpuTemp / 100
            iconName: "device_thermostat"
            accent: root.gpuTempAccent
            labelSuffix: "°"
        }
    }

    // One metric slot: style-switchable ring + optional usage label
    component MonitorSlot: RowLayout {
        id: slot

        // --- Public API ---
        property int slotIndex: 0
        property bool shown: true
        property real value: 0
        property string iconName: ""
        property color accent: Theming.primary
        property string labelSuffix: "%"

        // --- Local State ---
        property real sweep: 0
        property bool hoverActive: false
        readonly property real degree: Math.max(0, Math.min(360, value * 360))

        // Reset to zero with the Behavior off, then spring to the live value.
        function replayReveal() {
            sweepBehavior.enabled = false;
            sweep = 0;
            sweepBehavior.enabled = true;
            sweep = degree;
        }

        visible: shown
        spacing: Theming.spacingSm

        onDegreeChanged: sweep = degree

        // Startup reveal — replays the sweep once values and Behaviors exist.
        Component.onCompleted: replayReveal()

        Connections {
            function onContainsMouseChanged() {
                if (root.containsMouse) {
                    replayTimer.restart();
                } else {
                    replayTimer.stop();
                    slot.hoverActive = false;
                }
            }

            target: root
        }

        Loader {
            active: slot.shown
            sourceComponent: MatusConfig.bar.widgets.monitors.ringStyle === "outline" ? outlineComp : filledComp
        }

        MatusText {
            visible: MatusConfig.bar.widgets.monitors.showValue
            text: Math.round(slot.value * 100) + slot.labelSuffix
            color: slot.accent
            size: Theming.fontSizeNormal
            weight: MatusText.Weight.Medium
        }

        // Hover replay delay, first ring trigger
        // first then subsequent rings staggered by 45ms each.
        Timer {
            id: replayTimer

            interval: slot.slotIndex * 45
            onTriggered: {
                slot.hoverActive = true;
                slot.replayReveal();
            }
        }

        Behavior on sweep {
            id: sweepBehavior

            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }

        Component {
            id: filledComp

            FilledRing {
                sweep: slot.sweep
                hovered: slot.hoverActive
                iconName: slot.iconName
                accent: slot.accent
            }
        }

        Component {
            id: outlineComp

            OutlineRing {
                sweep: slot.sweep
                hovered: slot.hoverActive
                iconName: slot.iconName
                accent: slot.accent
            }
        }
    }

    // "Filled" pie-slice ring: a solid wedge fills clockwise from 12 o'clock
    // proportional to `sweep`, over a dim full-circle track.
    component FilledRing: Item {
        id: ring

        // --- Public API ---
        property real sweep: 0
        property bool hovered: false
        property string iconName: ""
        property color accent: Theming.primary

        // --- Geometry ---
        readonly property real ringSize: Math.round(Theming.iconCircleSize * 0.82)
        readonly property real lineWidth: Math.max(1, Math.round(2 * Theming.paddingMultiplier))
        readonly property real arcRadius: ringSize / 2 - lineWidth / 2 - 0.5
        readonly property real center: ringSize / 2
        readonly property color fillColor: Theming.withAlpha(ring.accent, 0.3)
        // Optical center adjustment for asymmetrical Material Symbol glyphs (memory, device_thermostat)
        readonly property real iconHOffset: ring.iconName === "memory" || ring.iconName === "device_thermostat" ? -Math.round(1 * Theming.paddingMultiplier) : 0

        implicitWidth: ringSize
        implicitHeight: ringSize

        // Track: dim full-circle backdrop for the pie to read against.
        Rectangle {
            anchors.fill: parent
            radius: ring.ringSize / 2
            color: Theming.withAlpha(ring.fillColor, 0.15)
        }

        // Active fill: pie wedge swept clockwise from 12 o'clock.
        Shape {
            anchors.fill: parent
            asynchronous: true
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: ring.fillColor
                strokeWidth: ring.lineWidth
                fillColor: ring.fillColor
                capStyle: ShapePath.RoundCap
                startX: ring.center
                startY: ring.center

                PathAngleArc {
                    moveToStart: false
                    centerX: ring.center
                    centerY: ring.center
                    radiusX: ring.arcRadius
                    radiusY: ring.arcRadius
                    startAngle: -90
                    sweepAngle: ring.sweep
                }
                PathLine {
                    x: ring.center
                    y: ring.center
                }
            }
        }

        MatusIcon {
            text: ring.iconName
            fill: ring.hovered ? 1 : 0
            color: ring.accent
            font.pixelSize: Theming.fontSizeLarge
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: ring.iconHOffset
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter

            Behavior on fill {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }
        }
    }

    // Outline ring : value arc + dimmed track arc, each inset by
    // a gap angle so the round caps never touch at any fill level. Both arcs
    // track the animated sweep so the track recedes as the value springs in.
    component OutlineRing: Item {
        id: outline

        // --- Public API ---
        property real sweep: 0
        property bool hovered: false
        property string iconName: ""
        property color accent: Theming.primary

        // --- Geometry ---
        readonly property real ringSize: Math.round(Theming.iconCircleSize * 0.82) // match matus bar icon widget size
        readonly property real lineWidth: Math.max(1, Math.round(2 * Theming.paddingMultiplier))
        readonly property real arcRadius: ringSize / 2 - lineWidth / 2 - 0.5
        readonly property real center: ringSize / 2
        readonly property real gapAngle: 10
        // Optical center adjustment for asymmetrical Material Symbol glyphs (memory, device_thermostat)
        readonly property real iconHOffset: outline.iconName === "memory" || outline.iconName === "device_thermostat" ? -Math.round(1 * Theming.paddingMultiplier) : 0

        implicitWidth: ringSize
        implicitHeight: ringSize

        Shape {
            anchors.fill: parent
            asynchronous: true
            preferredRendererType: Shape.CurveRenderer

            // Value arc, inset by the gap on both ends.
            ShapePath {
                strokeColor: outline.accent
                strokeWidth: outline.lineWidth
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: outline.center
                    centerY: outline.center
                    radiusX: outline.arcRadius
                    radiusY: outline.arcRadius
                    startAngle: -90 + outline.gapAngle
                    sweepAngle: Math.max(0, outline.sweep - outline.gapAngle * 2)
                }
            }

            // Track arc covering the remainder, inset by the gap.
            ShapePath {
                strokeColor: Theming.withAlpha(outline.accent, 0.5)
                strokeWidth: outline.lineWidth
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: outline.center
                    centerY: outline.center
                    radiusX: outline.arcRadius
                    radiusY: outline.arcRadius
                    startAngle: -90 + outline.sweep + outline.gapAngle
                    sweepAngle: Math.max(0, 360 - outline.sweep - outline.gapAngle * 2)
                }
            }
        }

        MatusIcon {
            text: outline.iconName
            fill: outline.hovered ? 1 : 0
            color: outline.accent
            font.pixelSize: Theming.fontSizeLarge
            anchors.centerIn: parent
            anchors.horizontalCenterOffset: outline.iconHOffset
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter

            Behavior on fill {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }
        }
    }
}
