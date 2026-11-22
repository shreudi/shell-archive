import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Rows
import qs.Components.Visual

MatusConnectedRect {
    id: root

    // --- Public API ---
    property alias title: rowLayout.title
    property alias subtitle: rowLayout.subtitle
    property alias iconName: rowLayout.iconName
    property alias iconActiveName: rowLayout.iconActiveName
    property alias active: rowLayout.active
    property alias showIconCircle: rowLayout.showIconCircle
    property bool interactive: true

    default property alias middleChildren: rowLayout.middleChildren
    property alias rightChildren: rowLayout.rightChildren

    signal clicked

    // --- Layout & Geometry ---
    // Implicit mirrors keep ColumnLayout-managed instances sized from live
    // bindings (fallback-hint capture collapses after StackView hide/show).
    width: parent ? parent.width : 200
    implicitWidth: parent ? parent.width : 200
    implicitHeight: subtitle !== "" ? Theming.rowHeightTall : Theming.rowHeight

    isPressed: root.interactive && root.enabled && ma.containsPress
    scale: (root.interactive && root.enabled) ? (ma.containsPress ? 0.96 : (ma.containsMouse ? 1.01 : 1.0)) : 1.0
    z: (root.interactive && root.enabled && (ma.containsMouse || ma.containsPress)) ? 1 : 0
    transformOrigin: Item.Center

    Behavior on scale {
        NumberAnimation {
            duration: 150
            easing.type: Easing.OutQuad
        }
    }

    MatusRowLayout {
        id: rowLayout

        tone: root.effTone
        anchors.fill: parent
        z: 1
    }

    // Hover background overlay
    Rectangle {
        anchors.fill: parent
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
        color: Theming.withAlpha(root.effTone ? root.effTone.on : Theming.surfaceOn, Theming.opacityHover)
        visible: root.interactive && ma.containsMouse

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    // Click ripple
    MatusRipple {
        id: ripple

        anchors.fill: parent
        topLeftRadius: root.topLeftRadius
        topRightRadius: root.topRightRadius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
        clip: true
        enabled: root.interactive
        rippleColor: root.effTone ? root.effTone.acc : Theming.primary
    }

    MouseArea {
        id: ma

        anchors.fill: parent
        visible: root.interactive
        hoverEnabled: root.interactive
        cursorShape: (root.interactive && root.enabled) ? Qt.PointingHandCursor : Qt.ArrowCursor
        enabled: root.interactive && root.enabled
        onPressed: function (mouse) {
            ripple.triggerRipple(mouse.x, mouse.y)
        }
        onClicked: root.clicked()
    }
}
