import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components

// Shared pill-shaped bar widget shell.
// Handles the background, hover/press overlay, ripple, and MouseArea.
// Children are placed inside an inner RowLayout so items with varying
// font sizes always stay vertically centred.
//
// Naming family: MatusBarWidget (base) → MatusBarPillWidget (pill variant)
Item {
    id: root

    // Child items are placed directly into the inner RowLayout.
    default property alias contentData: rowLayout.data
    // Forward tooltip content to the built-in MatusTooltip.
    property alias tooltipContent: tooltip.contentComponent
    readonly property real _s: Theming.paddingMultiplier
    readonly property int _padH: Math.round(Theming.spacingMd * _s)
    readonly property int _padV: Math.round(Theming.spacingSm * _s)
    readonly property real _stateOpacity: ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0

    signal clicked()
    signal pressed(real mouseX, real mouseY)

    // Width scales with content; height is fixed to barPillHeight so all pills
    // in the bar stay uniformly sized regardless of child font sizes.
    implicitWidth: rowLayout.implicitWidth + _padH * 2
    implicitHeight: Theming.barPillHeight
    Layout.alignment: Qt.AlignVCenter

    // Pill background
    Rectangle {
        id: bg

        anchors.fill: parent
        radius: Theming.radiusPill
        color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
    }

    // Hover / press colour overlay
    Rectangle {
        anchors.fill: parent
        radius: bg.radius
        color: Qt.rgba(Theming.primary.r, Theming.primary.g, Theming.primary.b, root._stateOpacity)

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort3
            }
        }
    }

    // Ripple effect
    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: bg.radius
    }

    // Inner layout — children land here via contentData alias
    RowLayout {
        id: rowLayout

        anchors.centerIn: parent
        spacing: Math.round(Theming.spacingSm * root._s)
        z: 1
    }

    // Primary MouseArea — covers the whole pill
    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPressed: function(mouse) {
            ripple.triggerRipple(mouse.x, mouse.y);
            root.pressed(mouse.x, mouse.y);
        }
        onClicked: root.clicked()
    }

    MatusTooltip {
        id: tooltip
    }
}
