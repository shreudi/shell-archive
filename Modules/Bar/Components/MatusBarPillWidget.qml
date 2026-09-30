import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

// Pill-shaped bar widget shell: MouseArea + inner RowLayout + press ripple.
// Slot background and hover tint are the wrapping group's job (end4 model).
Item {
    id: root

    // --- Public API ---
    // Child items are placed directly into the inner RowLayout.
    default property alias contentData: rowLayout.data

    // --- Layout ---
    // Horizontal breathing room; the visualiser slot math reads this.
    readonly property int padH: Math.round(12 * Theming.paddingMultiplier)

    property real slotStartRadius: Theming.radiusPill
    property real slotEndRadius: Theming.radiusPill

    signal clicked
    signal pressed(real mouseX, real mouseY)

    // Width scales with content; height is fixed to barPillHeight so all pills
    // in the bar stay uniformly sized regardless of child font sizes.
    implicitWidth: rowLayout.implicitWidth + padH * 2
    implicitHeight: Theming.barPillHeight
    width: implicitWidth
    height: implicitHeight
    Layout.alignment: Qt.AlignVCenter

    // Inner layout — children land here via contentData alias
    RowLayout {
        id: rowLayout

        anchors.centerIn: parent
        spacing: Theming.spacingSm
        z: 1
    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        topLeftRadius: root.slotStartRadius
        bottomLeftRadius: root.slotStartRadius
        topRightRadius: root.slotEndRadius
        bottomRightRadius: root.slotEndRadius
    }

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: function (mouse) {
            ripple.triggerRipple(mouse.x, mouse.y);
            root.pressed(mouse.x, mouse.y);
        }
        onClicked: root.clicked()
    }
}
