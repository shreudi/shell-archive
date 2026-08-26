pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Components

MatusBarWidget {
    id: root

    // --- Local State ---
    // Ring accents flip to error past the user's warning thresholds.
    readonly property bool cpuWarning: MatusResourceService.cpuUsage >= MatusConfig.barMonitorCpuWarningThreshold
    readonly property bool memoryWarning: MatusResourceService.memUsage >= MatusConfig.barMonitorMemoryWarningThreshold
    readonly property bool tempWarning: MatusResourceService.cpuTemp >= MatusConfig.barMonitorTempWarningThreshold
    readonly property bool gpuWarning: MatusGpuService.gpuUsage >= MatusConfig.barMonitorGpuWarningThreshold
    readonly property bool gpuTempWarning: MatusGpuService.gpuTemp >= MatusConfig.barMonitorGpuTempWarningThreshold
    readonly property color cpuAccent: cpuWarning ? Theming.error : Theming.primary
    readonly property color memoryAccent: memoryWarning ? Theming.error : Theming.secondary
    readonly property color tempAccent: tempWarning ? Theming.error : Theming.tertiary
    readonly property color gpuAccent: gpuWarning ? Theming.error : Theming.primary
    readonly property color gpuTempAccent: gpuTempWarning ? Theming.error : Theming.tertiary

    onClicked: MatusOverlays.toggleSystemMonitor()

    // Resource monitor slots — rings plus optional percentage readouts.
    // The disk ring was retired when GPU metrics landed; MatusResourceService
    // still tracks diskUsage/diskHistory for a future revival.
    RowLayout {
        spacing: Math.round(6 * Theming.spacingMultiplier)

        MonitorSlot {
            shown: MatusConfig.barMonitorShowCpu
            value: MatusResourceService.cpuUsage / 100
            iconName: "memory"
            accent: root.cpuAccent
        }

        MonitorSlot {
            shown: MatusConfig.barMonitorShowMemory
            value: MatusResourceService.memUsage / 100
            iconName: "memory_alt"
            accent: root.memoryAccent
        }

        MonitorSlot {
            shown: MatusConfig.barMonitorShowTemp
            value: MatusResourceService.cpuTemp / 100
            iconName: "thermostat"
            accent: root.tempAccent
            labelSuffix: "°"
        }

        MonitorSlot {
            shown: MatusConfig.barMonitorShowGpu
            value: MatusGpuService.gpuUsage / 100
            iconName: "developer_board"
            accent: root.gpuAccent
        }

        MonitorSlot {
            shown: MatusConfig.barMonitorShowGpuTemp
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
        property bool shown: true
        property real value: 0
        property string iconName: ""
        property color accent: Theming.primary
        property string labelSuffix: "%"

        visible: shown
        spacing: Theming.spacingSm

        Loader {
            active: slot.shown
            sourceComponent: MatusConfig.barMonitorRingStyle === "outline" ? outlineComp : filledComp
        }

        Text {
            visible: MatusConfig.barMonitorShowValue
            text: Math.round(slot.value * 100) + slot.labelSuffix
            color: slot.accent
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.variableAxes: Theming.fontAxesMedium
        }

        Component {
            id: filledComp

            FilledRing {
                value: slot.value
                iconName: slot.iconName
                accent: slot.accent
            }
        }

        Component {
            id: outlineComp

            OutlineRing {
                value: slot.value
                iconName: slot.iconName
                accent: slot.accent
            }
        }
    }

    // "Filled" pie-slice ring: a solid wedge fills clockwise from 12 o'clock
    // proportional to `value`, over a dim full-circle track.
    component FilledRing: Item {
        id: ring

        // --- Public API ---
        property real value: 0
        property string iconName: ""
        property color accent: Theming.primary

        // --- Geometry ---
        readonly property real ringSize: Math.round(Theming.iconCircleSize * 0.74)
        readonly property real lineWidth: Math.max(1, Math.round(2 * Theming.paddingMultiplier))
        readonly property real arcRadius: ringSize / 2 - lineWidth / 2 - 0.5
        readonly property real center: ringSize / 2
        readonly property real degree: Math.max(0, Math.min(360, value * 360))
        readonly property color fillColor: Theming.withAlpha(ring.accent, 0.3)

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
                    sweepAngle: ring.degree
                }
                PathLine {
                    x: ring.center
                    y: ring.center
                }
            }
        }

        // Centered glyph — mirrors MatusIconButton's centering (fill + h/v align).
        MatusIcon {
            text: ring.iconName
            fill: 1
            color: ring.accent
            font.pixelSize: Theming.fontSizeLarge
            anchors.fill: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    // Outline ring (end4 style): value arc + dimmed track arc, each inset by
    // a gap angle so the round caps never touch at any fill level.
    component OutlineRing: Item {
        id: outline

        // --- Public API ---
        property real value: 0
        property string iconName: ""
        property color accent: Theming.primary

        // --- Geometry ---
        readonly property real ringSize: Math.round(Theming.iconCircleSize * 0.74)
        readonly property real lineWidth: Math.max(1, Math.round(2 * Theming.paddingMultiplier))
        readonly property real arcRadius: ringSize / 2 - lineWidth / 2 - 0.5
        readonly property real center: ringSize / 2
        readonly property real gapAngle: 360 / 18
        readonly property real degree: Math.max(0, Math.min(360, value * 360))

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
                    sweepAngle: Math.max(0, outline.degree - outline.gapAngle * 2)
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
                    startAngle: -90 + outline.degree + outline.gapAngle
                    sweepAngle: Math.max(0, 360 - outline.degree - outline.gapAngle * 2)
                }
            }
        }

        // Centered glyph — mirrors MatusIconButton's centering (fill + h/v align).
        MatusIcon {
            text: outline.iconName
            fill: 1
            color: outline.accent
            font.pixelSize: Theming.fontSizeLarge
            anchors.fill: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
}
