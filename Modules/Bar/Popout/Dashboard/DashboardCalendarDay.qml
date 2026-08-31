pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import qs.Components.Shapes

// Single calendar day cell: circular highlight on today, hover/press tint on
// in-month days, faded when out-of-month (not clickable). Today's cell pops
// in when the dashboard opens; other cells stay dormant.
MaterialShape {
    id: root

    // --- Public API ---
    property string day
    // 1 = today, 0 = in-month, -1 = out-of-month filler
    property int todayState: 0
    property real cellSize: 0
    property bool isOpen: false

    // --- Layout & Geometry ---
    readonly property bool isFaded: todayState === -1
    readonly property bool isToday: todayState === 1
    readonly property real stateOpacity: ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0

    signal clicked

    onIsOpenChanged: {
        if (isOpen && isToday) {
            todayPop.reset();
            Qt.callLater(todayPop.start);
        }
    }

    // Safety net in case construction happens while already open
    Component.onCompleted: {
        if (isOpen && isToday)
            Qt.callLater(todayPop.start);
    }

    implicitWidth: cellSize
    implicitHeight: cellSize
    shape: MaterialShape.Shape.Cookie9Sided
    color: isToday ? Theming.primary : Theming.withAlpha(Theming.primary, isFaded ? 0 : stateOpacity)

    Behavior on color {
        ColorAnimation {
            duration: Theming.plainDurationShort3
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
            ColorAnimation {
                duration: Theming.plainDurationShort3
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

    PopAnim {
        id: todayPop

        target: root
        delayBase: 260
    }
}
