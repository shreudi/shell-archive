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
    property alias spacing: rowLayout.spacing
    property alias hovered: ma.containsMouse
    property bool clickable: true
    property bool vertical: false

    // --- Layout ---
    // Horizontal breathing room; customizable per widget, defaults to 12 * paddingMultiplier.
    property int padH: Math.round(12 * Theming.paddingMultiplier)
    property int padLeft: padH
    property int padRight: padH

    // Segmented seam corners — MatusBarSection injects group radii into these
    property alias slotStartRadius: ripple.slotStartRadius
    property alias slotEndRadius: ripple.slotEndRadius

    signal clicked
    signal pressed(real mouseX, real mouseY)

    clip: true
    implicitWidth: rowLayout.implicitWidth + padLeft + padRight
    implicitHeight: Theming.barPillHeight
    width: implicitWidth
    height: implicitHeight
    Layout.alignment: Qt.AlignVCenter

    // Pill width morph — the group chrome follows the widget
    Behavior on implicitWidth {
        MatusAnim {
            type: MatusAnim.Standard
        }
    }

    // Inner layout — children land here via contentData alias
    RowLayout {
        id: rowLayout

        anchors.left: parent.left
        anchors.leftMargin: root.padLeft
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theming.spacingSm
        z: 1
    }

    MatusSlotRipple {
        id: ripple

        anchors.fill: parent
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
