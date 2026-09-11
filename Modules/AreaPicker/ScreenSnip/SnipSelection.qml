pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs.Core
import qs.Components.Animations

// Selection visuals for the snip overlay: one fragment shader dims everything
// outside a rounded cutout (a fullscreen pass whose uniforms — not geometry —
// update while dragging), plus the dashed border, window class label, and
// dimension badge.
Item {
    id: root

    // --- Public API ---
    property bool dimActive: false
    property bool borderVisible: false
    property real selX: 0
    property real selY: 0
    property real selWidth: 0
    property real selHeight: 0
    property string highlightLabel: ""

    readonly property bool hasSelection: root.borderVisible && root.selWidth > 0 && root.selHeight > 0
    readonly property real selRadius: Math.round(8 * Theming.radiusMultiplier)

    anchors.fill: parent

    // Dim-everything-except-selection: single snipdim fragment pass
    ShaderEffect {
        property real widthPx: root.width
        property real heightPx: root.height
        property real selX: root.selX
        property real selY: root.selY
        property real selW: root.selWidth
        property real selH: root.selHeight
        property real selRadius: root.selRadius
        property vector4d dimCol: Qt.vector4d(Theming.scrim.r, Theming.scrim.g, Theming.scrim.b, Theming.opacityScrim)

        anchors.fill: parent
        fragmentShader: Qt.resolvedUrl("../../../Shaders/qsb/snipdim.frag.qsb")
        blending: true
        opacity: root.dimActive ? 1 : 0

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    // Selection border dotted primary outline
    Shape {
        id: selectionBorder

        readonly property int borderWidth: 2

        x: root.selX - borderWidth
        y: root.selY - borderWidth
        width: root.selWidth + borderWidth * 2
        height: root.selHeight + borderWidth * 2
        visible: root.hasSelection

        ShapePath {
            strokeWidth: selectionBorder.borderWidth
            strokeColor: Theming.primary
            fillColor: "transparent"

            // Enable dashed/dotted lines
            strokeStyle: ShapePath.DashLine
            // [dash length, space length] - tune these numbers for your ideal dotted look
            dashPattern: [2, 3]

            PathRectangle {
                x: selectionBorder.borderWidth / 2
                y: selectionBorder.borderWidth / 2
                width: root.selWidth + selectionBorder.borderWidth
                height: root.selHeight + selectionBorder.borderWidth
                radius: root.selRadius
            }
        }
    }

    // Window-mode class label
    Rectangle {
        x: Math.min(root.selX, root.width - width)
        y: Math.max(0, root.selY - height - Theming.spacingSm)
        width: highlightLabel.implicitWidth + Theming.spacingMd
        height: highlightLabel.implicitHeight + Theming.spacingSm
        visible: root.highlightLabel !== ""
        color: Theming.primary
        radius: Theming.radiusSm

        Text {
            id: highlightLabel

            anchors.centerIn: parent
            text: root.highlightLabel
            color: Theming.primaryOn
            font.family: Theming.fontFamilyMono
            font.pixelSize: Theming.fontSizeSmallest
        }
    }

    // Dimension badge
    Rectangle {
        x: root.selX + root.selWidth - width - Theming.spacing
        y: root.selY + root.selHeight - height - Theming.spacing
        width: sizeLabel.implicitWidth + Theming.spacingLg
        height: sizeLabel.implicitHeight + Theming.spacing
        visible: root.hasSelection
        color: Theming.primary
        radius: Theming.radiusSm

        Text {
            id: sizeLabel

            anchors.centerIn: parent
            text: Math.round(root.selWidth) + " × " + Math.round(root.selHeight)
            color: Theming.primaryOn
            font.family: Theming.fontFamilyMono
            font.pixelSize: Theming.fontSizeSmallest
        }
    }
}
