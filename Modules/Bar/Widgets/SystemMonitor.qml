import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Components

MatusBarWidget {
    id: root

    // CPU + memory percentage readout with pie-fill rings
    RowLayout {
        spacing: Theming.spacingSm

        // CPU
        FilledRing {
            iconName: "memory"
            value: MatusCpuService.cpuUsage / 100
            primary: Theming.withAlpha(Theming.primary, 0.3)
        }

        Text {
            text: MatusCpuService.cpuUsage + "%"
            color: Theming.primary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.variableAxes: Theming.fontAxesMedium
        }

        Rectangle {
            Layout.preferredWidth: 1
            Layout.preferredHeight: Math.round(14 * Theming.paddingMultiplier)
            color: Theming.outlineVariant
        }

        // Memory
        FilledRing {
            iconName: "memory_alt"
            value: MatusMemoryService.memUsage / 100
            primary: Theming.withAlpha(Theming.secondary, 0.3)
        }

        Text {
            text: MatusMemoryService.memUsage + "%"
            color: Theming.secondary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.variableAxes: Theming.fontAxesMedium
        }
    }

    // "Filled" pie-slice ring: a solid wedge fills clockwise from 12 o'clock
    // proportional to `value`, over a dim full-circle track.
    component FilledRing: Item {
        id: ring

        // --- Public API ---
        property real value: 0
        property string iconName: ""
        property color primary: Theming.withAlpha(Theming.primary, 0.3)
        property color iconColor: Theming.primary

        // --- Geometry ---
        readonly property real ringSize: Math.round(Theming.iconCircleSize * 0.74)
        readonly property real lineWidth: Math.max(1, Math.round(2 * Theming.paddingMultiplier))
        readonly property real arcRadius: ringSize / 2 - lineWidth / 2 - 0.5
        readonly property real center: ringSize / 2
        readonly property real degree: Math.max(0, Math.min(360, value * 360))

        implicitWidth: ringSize
        implicitHeight: ringSize

        // Track: dim full-circle backdrop for the pie to read against.
        Rectangle {
            anchors.fill: parent
            radius: ringSize / 2
            color: Theming.withAlpha(ring.primary, 0.15)
        }

        // Active fill: pie wedge swept clockwise from 12 o'clock.
        Shape {
            anchors.fill: parent
            asynchronous: true
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: ring.primary
                strokeWidth: ring.lineWidth
                fillColor: ring.primary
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
            color: ring.iconColor
            font.pixelSize: Theming.fontSizeLarge
            anchors.fill: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
}
