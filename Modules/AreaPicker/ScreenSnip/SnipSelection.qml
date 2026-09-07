import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.Core

// Selection visuals for the snip overlay (caelestia technique): a 4-rectangle
// matte around the selection carving an undimmed cutout over the freeze-frame,
// a dotted primary border, the dimension badge, and the window-mode class label.
// Pure visuals — the overlay owns input/state.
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

    anchors.fill: parent

    // Dim-everything-except-selection: 4-rectangle matte around the selection
    // cutout. Eliminates full-screen FBO mask invalidation and shader passes
    // for zero GPU memory bandwidth overhead and 0-latency tracking.
    Item {
        id: scrimLayer

        anchors.fill: parent
        opacity: root.dimActive ? Theming.opacityScrim : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }

        // Top scrim: covers whole screen if no selection, or down to selY
        Rectangle {
            x: 0
            y: 0
            width: parent.width
            height: root.hasSelection ? Math.max(0, root.selY) : parent.height
            color: Theming.scrim
        }

        // Bottom scrim
        Rectangle {
            x: 0
            y: root.selY + root.selHeight
            width: parent.width
            height: Math.max(0, parent.height - (root.selY + root.selHeight))
            color: Theming.scrim
            visible: root.hasSelection
        }

        // Left scrim
        Rectangle {
            x: 0
            y: root.selY
            width: Math.max(0, root.selX)
            height: root.selHeight
            color: Theming.scrim
            visible: root.hasSelection
        }

        // Right scrim
        Rectangle {
            x: root.selX + root.selWidth
            y: root.selY
            width: Math.max(0, parent.width - (root.selX + root.selWidth))
            height: root.selHeight
            color: Theming.scrim
            visible: root.hasSelection
        }
    }

    // Selection border — dotted primary outline inflated so the stroke sits
    // just outside the cutout.
    Shape {
        id: selectionBorder

        // Border width is fixed: it must read against arbitrary screen
        // content, not track theme font/padding scales.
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

            // ShapePath strokes are centered on the line, so we offset by half the border width
            PathRectangle {
                x: selectionBorder.borderWidth / 2
                y: selectionBorder.borderWidth / 2
                width: root.selWidth + selectionBorder.borderWidth
                height: root.selHeight + selectionBorder.borderWidth
            }
        }
    }

    // Window-mode class label, clamped above the selection's top-left corner.
    Rectangle {
        x: Math.min(root.selX, root.width - width)
        y: Math.max(0, root.selY - height - Theming.spacingSm)
        width: highlightLabel.implicitWidth + Theming.spacingMd
        height: highlightLabel.implicitHeight + Theming.spacingSm
        visible: root.highlightLabel !== ""
        color: Theming.inverseSurface
        radius: Theming.radiusSm

        Text {
            id: highlightLabel

            anchors.centerIn: parent
            text: root.highlightLabel
            color: Theming.inverseOnSurface
            font.family: Theming.fontFamilyMono
            font.pixelSize: Theming.fontSizeSmallest
        }
    }

    // Dimension badge "W × H", inset inside the border's bottom-right corner.
    Rectangle {
        x: root.selX + root.selWidth - width - Theming.spacing
        y: root.selY + root.selHeight - height - Theming.spacing
        width: sizeLabel.implicitWidth + Theming.spacingLg
        height: sizeLabel.implicitHeight + Theming.spacing
        visible: root.hasSelection
        color: Theming.withAlpha(Theming.inverseSurface, Theming.opacityNearFull)
        radius: Theming.radiusSm

        Text {
            id: sizeLabel

            anchors.centerIn: parent
            text: Math.round(root.selWidth) + " × " + Math.round(root.selHeight)
            color: Theming.inverseOnSurface
            font.family: Theming.fontFamilyMono
            font.pixelSize: Theming.fontSizeSmallest
        }
    }
}
