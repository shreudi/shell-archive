import QtQuick
import QtQuick.Shapes
import qs.Core

// Selection visuals for the snip overlay: screen-wide dim with a selection
// carve-out, dashed/solid selection border, dimension badge, and the
// window-mode hover highlight. Pure visuals — the overlay owns input/state.
Item {
    id: root

    // --- Public API ---
    property bool dimActive: false
    property bool borderVisible: false
    property bool windowTargeted: false
    property real selX: 0
    property real selY: 0
    property real selWidth: 0
    property real selHeight: 0
    // Window-mode hover highlight (local logical coordinates).
    property bool highlightVisible: false
    property real highlightX: 0
    property real highlightY: 0
    property real highlightWidth: 0
    property real highlightHeight: 0
    property string highlightLabel: ""

    anchors.fill: parent

    // Dim-everything-except-selection: a transparent rect whose oversized
    // border floods the screen around the selection carve-out. Zero-size
    // selection = full dim.
    Rectangle {
        x: root.selX - border.width
        y: root.selY - border.width
        width: root.selWidth + border.width * 2
        height: root.selHeight + border.width * 2
        border.width: Math.ceil(Math.max(root.width, root.height)) * 2
        border.color: Theming.withAlpha(Theming.scrim, Theming.opacityScrim)
        opacity: root.dimActive ? 1 : 0

        Behavior on opacity {
            NumberAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }
    }

    // Window-mode hover highlight: primary tint + class label.
    Rectangle {
        x: root.highlightX
        y: root.highlightY
        width: root.highlightWidth
        height: root.highlightHeight
        visible: root.highlightVisible && root.highlightWidth > 0
        color: Theming.withAlpha(Theming.primary, 0.2)
        border.width: 1
        border.color: Theming.withAlpha(Theming.primary, Theming.opacityNearFull)

        Rectangle {
            x: 0
            y: 0
            width: highlightLabel.implicitWidth + Theming.spacingMd
            height: highlightLabel.implicitHeight + Theming.spacingSm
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
    }

    // Selection border — white regardless of theme: it must contrast with
    // arbitrary screen content, not the shell palette (pedro pattern).
    Shape {
        x: root.selX
        y: root.selY
        width: root.selWidth
        height: root.selHeight
        visible: root.borderVisible && root.selWidth > 0 && root.selHeight > 0

        ShapePath {
            strokeWidth: 1
            strokeColor: Qt.rgba(1, 1, 1, 0.9)
            strokeStyle: root.windowTargeted ? ShapePath.SolidLine : ShapePath.DashLine
            dashPattern: [8, 4]
            startX: 0
            startY: 0

            PathLine {
                x: root.selWidth
                y: 0
            }

            PathLine {
                x: root.selWidth
                y: root.selHeight
            }

            PathLine {
                x: 0
                y: root.selHeight
            }

            PathLine {
                x: 0
                y: 0
            }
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
