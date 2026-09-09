import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

// Shared pill-shaped bar widget shell: background, hover/press overlay, ripple,
// and MouseArea. Children land in an inner RowLayout so items with varying font
// sizes stay vertically centred. Family: MatusBarWidget (base) → this pill variant.
Item {
    id: root

    // --- Public API ---
    // Child items are placed directly into the inner RowLayout.
    default property alias contentData: rowLayout.data
    // When false, background / hover overlay / ripple are hidden (content-only widget).
    property bool chromeVisible: true

    // --- Layout ---
    readonly property int padH: Math.round(Theming.spacingMd * Theming.paddingMultiplier)
    readonly property int padV: Math.round(Theming.spacingSm * Theming.paddingMultiplier)
    readonly property real stateOpacity: ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0

    signal clicked
    signal pressed(real mouseX, real mouseY)

    // Width scales with content; height is fixed to barPillHeight so all pills
    // in the bar stay uniformly sized regardless of child font sizes.
    implicitWidth: rowLayout.implicitWidth + padH * 2
    implicitHeight: Theming.barPillHeight
    Layout.alignment: Qt.AlignVCenter

    Rectangle {
        id: bg

        visible: root.chromeVisible
        anchors.fill: parent
        radius: Theming.radiusPill
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
    }

    // Hover / press colour overlay
    Rectangle {
        visible: root.chromeVisible
        anchors.fill: parent
        radius: bg.radius
        color: Theming.withAlpha(Theming.surfaceOn, root.stateOpacity)

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort3
            }
        }
    }

    MatusRipple {
        id: ripple

        visible: root.chromeVisible
        anchors.fill: parent
        cornerRadius: bg.radius
    }

    // Inner layout — children land here via contentData alias
    RowLayout {
        id: rowLayout

        anchors.centerIn: parent
        spacing: Math.round(Theming.spacingSm * Theming.paddingMultiplier)
        z: 1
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
