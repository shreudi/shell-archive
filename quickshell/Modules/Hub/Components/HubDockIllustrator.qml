pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

// HubDockIllustrator — Bottom integrated dock illustration with concave fillets and M3 shapes.
// Simplified 3-segment layout: left edge shape | middle square app shapes | right edge shape.
// Dynamically scales dock width and app square count when the window is tiled or resized wider.
Item {
    id: root

    // --- Public API ---
    property var tone: null
    property real cardWidth: 0

    // Auto-calculates dock width based on card width (maintaining 280px minimum on default float dimension)
    readonly property real autoDockBodyWidth: {
        if (cardWidth <= 0)
            return Math.round(280 * Theming.paddingMultiplier)
        const baseProportion = Math.round(cardWidth * 0.50)
        const maxAllowed = cardWidth - 2 * (root.filletSize + Math.round(32 * Theming.paddingMultiplier))
        const target = Math.max(Math.round(280 * Theming.paddingMultiplier), baseProportion)
        return Math.min(maxAllowed, Math.min(Math.round(620 * Theming.paddingMultiplier), target))
    }

    readonly property real filletSize: Math.round(24 * Theming.radiusMultiplier)
    readonly property real dockHeight: Math.round(44 * Theming.paddingMultiplier)
    readonly property real dockRadius: Math.round(12 * Theming.radiusMultiplier)
    readonly property real squareSize: Math.round(20 * Theming.paddingMultiplier)
    readonly property real itemSpacing: Math.round(8 * Theming.spacingMultiplier)
    readonly property real sidePad: Math.round(10 * Theming.paddingMultiplier)

    // Dynamic app count for the middle section to fill target width with tight edge padding
    readonly property int numSquares: Math.max(5, Math.floor((autoDockBodyWidth - 2 * sidePad - Math.round(46 * Theming.paddingMultiplier) - 3 * itemSpacing) / (squareSize + itemSpacing)))
    readonly property int activeSquareIdx: Math.floor(root.numSquares / 2)
    readonly property real dockBodyWidth: itemsRow.implicitWidth + 2 * sidePad

    // --- Local State ---
    readonly property var effTone: root.tone ?? HubChapters.cardTone(3)
    readonly property color dockBgColor: effTone.surfaceCont
    readonly property color activeColor: effTone.acc
    readonly property color edgeShapeColor: Theming.withAlpha(effTone.acc, 0.70)
    readonly property color tileColor: effTone.on
    readonly property color sepColor: effTone.on

    // --- Bindings ---
    implicitWidth: root.dockBodyWidth + 2 * root.filletSize
    implicitHeight: root.dockHeight

    // --- Child Objects ---
    // Single flattened silhouette so the 1px fillet overlap prevents subpixel
    // gaps on hover scale without double-blending when layerTransparency < 1.
    Item {
        id: dockSilhouette

        anchors.fill: parent
        opacity: MatusConfig.appearance.layerTransparency
        layer.enabled: MatusConfig.appearance.layerTransparency < 1.0

        // Left Concave Fillet (transitions from card bottom edge up to dock body left wall)
        RoundCorner {
            id: leftFillet

            anchors.bottom: parent.bottom
            anchors.right: dockBody.left
            anchors.rightMargin: -1
            implicitSize: Math.round(root.filletSize)
            corner: RoundCorner.CornerEnum.BottomRight
            color: root.dockBgColor
        }

        // Main Dock Body Rectangle (with rounded top corners)
        Rectangle {
            id: dockBody

            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.dockBodyWidth
            height: root.dockHeight
            color: root.dockBgColor
            topLeftRadius: root.dockRadius
            topRightRadius: root.dockRadius
            bottomLeftRadius: 0
            bottomRightRadius: 0
        }

        // Right Concave Fillet (transitions from dock body right wall down to card bottom edge)
        RoundCorner {
            id: rightFillet

            anchors.bottom: parent.bottom
            anchors.left: dockBody.right
            anchors.leftMargin: -1
            implicitSize: Math.round(root.filletSize)
            corner: RoundCorner.CornerEnum.BottomLeft
            color: root.dockBgColor
        }
    }

    // Centered Row of Dock Items (kept outside silhouette layer so icons stay crisp)
    Row {
        id: itemsRow

        anchors.centerIn: dockSilhouette
        spacing: root.itemSpacing

        // Left Edge Shape (launcher pin)
        MaterialShape {
            width: Math.round(22 * Theming.paddingMultiplier)
            height: width
            anchors.verticalCenter: parent.verticalCenter
            shape: MaterialShape.Shape.Cookie9Sided
            color: root.edgeShapeColor
        }

        // Divider: Left edge to middle section
        Rectangle {
            width: 1
            height: Math.round(16 * Theming.paddingMultiplier)
            anchors.verticalCenter: parent.verticalCenter
            color: root.sepColor
            opacity: 0.25
        }

        // Middle Section: Dynamic Square App Shapes
        Repeater {
            model: root.numSquares

            Rectangle {
                required property int index

                width: root.squareSize
                height: width
                anchors.verticalCenter: parent.verticalCenter
                radius: Math.round(5 * Theming.radiusMultiplier)
                color: index === root.activeSquareIdx ? root.activeColor : root.tileColor
                opacity: index === root.activeSquareIdx ? 0.95 : (index % 3 === 0 ? 0.26 : 0.18)
            }
        }

        // Divider: Middle section to right edge
        Rectangle {
            width: 1
            height: Math.round(16 * Theming.paddingMultiplier)
            anchors.verticalCenter: parent.verticalCenter
            color: root.sepColor
            opacity: 0.25
        }

        // Right Edge Shape (utility / action toggle)
        MaterialShape {
            width: Math.round(22 * Theming.paddingMultiplier)
            height: width
            anchors.verticalCenter: parent.verticalCenter
            shape: MaterialShape.Shape.Cookie9Sided
            color: root.edgeShapeColor
        }
    }
}
