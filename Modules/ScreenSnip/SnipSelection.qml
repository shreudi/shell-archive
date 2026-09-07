import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs.Core

// Selection visuals for the snip overlay (caelestia technique): a screen-wide
// scrim with an inverted MultiEffect alpha mask carving an undimmed cutout
// over the freeze-frame, a solid primary border, the dimension badge, and the
// window-mode class label. Pure visuals — the overlay owns input/state.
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

    anchors.fill: parent

    // Dim-everything-except-selection: full-screen scrim masked by an
    // inverted alpha mask (selectionWrapper's opaque rect) so the cutout
    // shows the frozen frame at full brightness. Gotchas §7: mask source
    // shapes stay fully opaque; the dim fades via item-level opacity.
    Rectangle {
        anchors.fill: parent
        color: Theming.scrim
        opacity: root.dimActive ? Theming.opacityScrim : 0
        layer.enabled: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: selectionWrapper
            maskInverted: true
            maskSpreadAtMin: 1
            maskThresholdMin: 0.5
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }
    }

    // Mask source: offscreen layer with an opaque rect at the selection.
    // Zero-size selection = full dim.
    Item {
        id: selectionWrapper

        anchors.fill: parent
        layer.enabled: true
        visible: false

        Rectangle {
            x: root.selX
            y: root.selY
            width: root.selWidth
            height: root.selHeight
            color: "white"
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
        visible: root.borderVisible && root.selWidth > 0 && root.selHeight > 0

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
        visible: root.borderVisible && root.selWidth > 0 && root.selHeight > 0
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
