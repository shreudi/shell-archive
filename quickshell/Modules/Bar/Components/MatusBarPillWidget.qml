import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Pill-shaped bar widget shell: MouseArea + inner RowLayout + press ripple.
// Slot background and hover tint are the wrapping group's job (end4 model).
Item {
    id: root

    // --- Public API ---
    // Child items are placed directly into the inner RowLayout.
    default property alias contentData: rowLayout.data
    readonly property alias contentWidth: rowLayout.implicitWidth
    // Plain property so GridLayout column/row spacing can both follow it.
    property real spacing: Theming.spacingSm
    property alias hovered: ma.containsMouse
    property bool clickable: true
    property bool vertical: false
    // Orientation port (0 = Horizontal, 1 = Vertical); mirrors BarGeometry.Orientation.
    property int orientation: 0

    // --- Layout ---
    // Breathing room; customizable per widget, defaults to 12 * paddingMultiplier.
    property int padH: Math.round(12 * Theming.paddingMultiplier)
    property int padLeft: padH
    property int padRight: padH
    property int padTop: padH
    property int padBottom: padH

    // Segmented seam corners — MatusBarSection injects group radii into these
    property alias slotStartRadius: ripple.slotStartRadius
    property alias slotEndRadius: ripple.slotEndRadius

    signal clicked
    signal pressed(real mouseX, real mouseY)

    clip: true
    implicitWidth: root.vertical ? Theming.barPillHeight : (rowLayout.implicitWidth + padLeft + padRight)
    implicitHeight: root.vertical ? (rowLayout.implicitHeight + padTop + padBottom) : Theming.barPillHeight
    width: implicitWidth
    height: implicitHeight
    Layout.alignment: root.vertical ? Qt.AlignHCenter : Qt.AlignVCenter

    // Pill morph — the group chrome follows the widget
    Behavior on implicitWidth {
        MatusAnim {
            type: MatusAnim.Standard
        }
    }

    Behavior on implicitHeight {
        MatusAnim {
            type: MatusAnim.Standard
        }
    }

    // Inner layout — children land here via contentData alias. Grid transposes
    // Row into Column when vertical so stacked children share one layout.
    GridLayout {
        id: rowLayout

        columns: root.vertical ? 1 : -1
        rows: root.vertical ? -1 : 1
        x: root.vertical ? ((parent.width - width) / 2) : root.padLeft
        y: root.vertical ? root.padTop : ((parent.height - height) / 2)
        columnSpacing: root.spacing
        rowSpacing: root.spacing
        z: 1
    }

    MatusSlotRipple {
        id: ripple

        anchors.fill: parent
        vertical: root.vertical
        slotStartRadius: Theming.radiusPill
        slotEndRadius: Theming.radiusPill
    }

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.clickable ? Qt.PointingHandCursor : Qt.ArrowCursor
        onPressed: function (mouse) {
            if (root.clickable) {
                ripple.triggerRipple(mouse.x, mouse.y)
                root.pressed(mouse.x, mouse.y)
            } else {
                mouse.accepted = false
            }
        }
        onClicked: {
            if (root.clickable)
                root.clicked()
        }
    }
}
