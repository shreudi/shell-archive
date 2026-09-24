pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Calendar day cell for the Clock dashboard: circular highlight on today,
// subtle hover tint on in-month days, and faded state for out-of-month padding days.
Rectangle {
    id: root

    // --- Public API ---
    property string day: ""
    // 1 = today, 0 = in-month, -1 = out-of-month filler
    property int todayState: 0
    property real cellSize: Math.round(34 * Theming.paddingMultiplier)
    property bool isOpen: false

    // --- Layout & Geometry ---
    readonly property bool isFaded: todayState === -1
    readonly property bool isToday: todayState === 1
    readonly property real stateOpacity: ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0

    signal clicked

    implicitWidth: cellSize
    implicitHeight: cellSize
    radius: width / 2
    color: isToday ? Theming.primary : Theming.withAlpha(Theming.primary, isFaded ? 0 : stateOpacity)

    Behavior on color {
        MatusColorAnim {
            type: MatusAnim.FastEffects
        }
    }

    MatusRipple {
        id: dayRipple

        anchors.fill: parent
        cornerRadius: width / 2
        visible: !root.isFaded && !root.isToday
    }

    Text {
        anchors.fill: parent
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: root.day
        color: root.isToday ? Theming.primaryOn : root.isFaded ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint) : Theming.surfaceOn
        font.family: Theming.fontFamily
        font.pixelSize: root.isToday ? Theming.fontSizeSmall : Theming.fontSizeNormal
        font.variableAxes: root.isToday ? Theming.fontAxesDemiBold : Theming.fontAxesMedium
        renderType: Text.NativeRendering

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        enabled: !root.isFaded
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => dayRipple.triggerRipple(mouse.x, mouse.y)
        onClicked: root.clicked()
    }
}
