import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.Common
import qs.Modules.Bar

PanelWindow {
    id: barWindow

    required property var modelData
    property int barPosition: Theme.barPosition

    readonly property bool isVertical: barPosition === Theme.Position.Left || barPosition === Theme.Position.Right
    readonly property bool isTop: barPosition === Theme.Position.Top
    readonly property bool isBottom: barPosition === Theme.Position.Bottom
    readonly property bool isLeft: barPosition === Theme.Position.Left
    readonly property bool isRight: barPosition === Theme.Position.Right

    readonly property bool gothEnabled: Theme.gothCornersEnabled
    readonly property real wingR: Math.max(0, Theme.gothCornerRadius)
    readonly property color bgColor: Theme.barBackground
    readonly property real barThickness: Theme.barHeight

    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "matushell:bar"
    WlrLayershell.exclusiveZone: barThickness + Theme.barSpacing

    screen: modelData
    color: "transparent"

    anchors.top: !isVertical ? isTop : true
    anchors.bottom: !isVertical ? isBottom : true
    anchors.left: !isVertical ? true : isLeft
    anchors.right: !isVertical ? true : isRight

    implicitHeight: !isVertical ? barThickness + (gothEnabled ? wingR : 0) : 0
    implicitWidth: isVertical ? barThickness + (gothEnabled ? wingR : 0) : 0

    Item {
        id: barBody
        anchors.fill: parent
        clip: false

        Shape {
            id: barShape
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer

            readonly property string pathData: {
                const w = barBody.width
                const h = barBody.height
                const r = wingR
                if (isTop) return topPath(w, h, r)
                if (isBottom) return bottomPath(w, h, r)
                if (isLeft) return leftPath(w, h, r)
                if (isRight) return rightPath(w, h, r)
                return topPath(w, h, r)
            }

            ShapePath {
                fillColor: barWindow.bgColor
                strokeColor: "transparent"
                strokeWidth: 0

                PathSvg {
                    path: barShape.pathData
                }
            }

            function topPath(w, h, r) {
                if (r <= 0) return `M 0 0 L ${w} 0 L ${w} ${h} L 0 ${h} Z`
                const bodyH = h - r
                let d = `M 0 0`
                d += ` L ${w} 0`
                d += ` L ${w} ${bodyH + r}`
                d += ` A ${r} ${r} 0 0 0 ${w - r} ${bodyH}`
                d += ` L ${r} ${bodyH}`
                d += ` A ${r} ${r} 0 0 0 0 ${bodyH + r}`
                d += " Z"
                return d
            }

            function bottomPath(w, h, r) {
                if (r <= 0) return `M 0 0 L ${w} 0 L ${w} ${h} L 0 ${h} Z`
                const bodyTop = r
                let d = `M 0 ${h}`
                d += ` L ${w} ${h}`
                d += ` L ${w} ${bodyTop}`
                d += ` A ${r} ${r} 0 0 0 ${w - r} 0`
                d += ` L ${r} 0`
                d += ` A ${r} ${r} 0 0 0 0 ${bodyTop}`
                d += " Z"
                return d
            }

            function leftPath(w, h, r) {
                if (r <= 0) return `M 0 0 L ${w} 0 L ${w} ${h} L 0 ${h} Z`
                const bodyW = w - r
                let d = `M 0 0`
                d += ` L 0 ${h}`
                d += ` L ${bodyW + r} ${h}`
                d += ` A ${r} ${r} 0 0 0 ${bodyW} ${h - r}`
                d += ` L ${bodyW} ${r}`
                d += ` A ${r} ${r} 0 0 0 ${bodyW + r} 0`
                d += " Z"
                return d
            }

            function rightPath(w, h, r) {
                if (r <= 0) return `M 0 0 L ${w} 0 L ${w} ${h} L 0 ${h} Z`
                const bodyLeft = r
                let d = `M ${w} 0`
                d += ` L ${w} ${h}`
                d += ` L ${bodyLeft} ${h}`
                d += ` A ${r} ${r} 0 0 0 0 ${h - r}`
                d += ` L 0 ${r}`
                d += ` A ${r} ${r} 0 0 0 ${bodyLeft} 0`
                d += " Z"
                return d
            }
        }

        Item {
            id: contentArea
            anchors.fill: parent
            anchors.topMargin: barWindow.isBottom ? wingR : 0
            anchors.bottomMargin: barWindow.isTop ? wingR : 0
            anchors.leftMargin: barWindow.isRight ? wingR : 0
            anchors.rightMargin: barWindow.isLeft ? wingR : 0
            implicitHeight: barThickness
            implicitWidth: barThickness

            MatusBarContent {
                id: barContent
                anchors.fill: parent
                anchors.leftMargin: Theme.spacingM
                anchors.rightMargin: Theme.spacingM
                anchors.topMargin: Theme.spacingXS
                anchors.bottomMargin: Theme.spacingXS
            }
        }
    }
}
