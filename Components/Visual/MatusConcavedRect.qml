pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.Core

// Single-silhouette concaved card: body ClippingRectangle + RoundCorner fillet shapes
Item {
    id: root

    // --- Public API ---
    enum CornerEnum {
        TopLeft,
        TopRight,
        BottomLeft,
        BottomRight
    }

    property color color: Theming.surface
    property real topLeftRadius: 0
    property real topRightRadius: 0
    property real bottomLeftRadius: 0
    property real bottomRightRadius: 0
    property real bodyX: 0
    property real bodyY: 0
    property real bodyWidth: width
    property real bodyHeight: height
    // Array of fillet objects: [{ x: real, y: real, size: real, corner: MatusConcavedRect.CornerEnum }]
    property var fillets: []
    property bool connectTop: false
    property bool connectBottom: false

    // Main body rectangle
    ClippingRectangle {
        x: root.bodyX
        y: root.bodyY - (root.connectTop ? 2 : 0)
        width: root.bodyWidth
        height: root.bodyHeight + (root.connectTop ? 2 : 0) + (root.connectBottom ? 2 : 0)
        color: root.color
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
    }

    // Concave corner fillet shapes
    Repeater {
        model: root.fillets || []

        RoundCorner {
            required property var modelData

            x: modelData.x ?? 0
            y: modelData.y ?? 0
            width: modelData.size ?? implicitSize
            height: modelData.size ?? implicitSize
            implicitSize: modelData.size ?? 0
            color: root.color
            corner: modelData.corner ?? RoundCorner.CornerEnum.TopLeft
        }
    }
}
