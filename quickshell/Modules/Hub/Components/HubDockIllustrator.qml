pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual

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

    property real dockBodyWidth: autoDockBodyWidth
    readonly property real filletSize: Math.round(24 * Theming.radiusMultiplier)
    readonly property real dockHeight: Math.round(44 * Theming.paddingMultiplier)
    readonly property real dockRadius: Math.round(12 * Theming.radiusMultiplier)
    readonly property real squareSize: Math.round(20 * Theming.paddingMultiplier)
    readonly property real itemSpacing: Math.round(8 * Theming.spacingMultiplier)

    // Dynamic app count for the middle section to seamlessly fill available width
    // Fixed non-middle items: 2 edge shapes (22px each), 2 dividers (1px each), 4 gaps (itemSpacing each) -> 78px
    // Margins inside dock body: ~30px
    readonly property int numSquares: Math.max(5, Math.floor((dockBodyWidth - Math.round(108 * Theming.paddingMultiplier) + root.itemSpacing) / (root.squareSize + root.itemSpacing)))
    readonly property int activeSquareIdx: Math.floor(root.numSquares / 2)

    // --- Local State ---
    readonly property var effTone: root.tone
    readonly property color dockBgColor: effTone ? effTone.row : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
    readonly property color activeColor: effTone ? effTone.acc : Theming.primary
    readonly property color edgeShapeColor: Theming.withAlpha(effTone ? effTone.acc : Theming.primary, 0.70)
    readonly property color tileColor: effTone ? effTone.on : Theming.surfaceOn
    readonly property color sepColor: effTone ? effTone.on : Theming.surfaceOn

    // --- Bindings ---
    implicitWidth: root.dockBodyWidth + 2 * root.filletSize
    implicitHeight: root.dockHeight

    // --- Child Objects ---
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

        // Centered Row of Dock Items
        Row {
            anchors.centerIn: parent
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
