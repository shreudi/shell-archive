pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import qs.Core
import qs.Components.Shapes
import qs.Modules.Hub

// Miniature CookieClock illustration with dial ticks, hands, and date bubble.
Item {
    id: root

    property var tone: null
    property color colBackground: Theming.withAlpha(effTone.acc, 0.22)
    property color colOnBackground: effTone.on
    property color colHourHand: effTone.acc
    property color colMinuteHand: effTone.on
    property color colSecondHand: effTone.onVariant
    property color colDateContainer: effTone.well
    property color colOnDateContainer: effTone.on
    property bool showDate: false

    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(0)
    readonly property var _hubTone: effTone
    readonly property bool _clockActive: root.visible && (QsWindow.window ? (QsWindow.window.isOpen ?? QsWindow.window.visible ?? false) : true)
    readonly property real baseSize: 230
    readonly property int clockHour: clock.date.getHours() % 12
    readonly property int clockMinute: clock.date.getMinutes()
    readonly property int clockSecond: clock.date.getSeconds()

    implicitWidth: Math.round(140 * Theming.spacingMultiplier)
    implicitHeight: Math.round(140 * Theming.spacingMultiplier)

    SystemClock {
        id: clock

        enabled: root._clockActive
        precision: SystemClock.Seconds
    }

    Item {
        anchors.centerIn: parent
        width: root.baseSize
        height: root.baseSize
        scale: Math.min(root.width, root.height) / root.baseSize
        transformOrigin: Item.Center

        // Drop shadow behind cookie shape
        MultiEffect {
            anchors.fill: parent
            source: cookieShape
            visible: MatusConfig.appearance.shadowsEnabled
            shadowEnabled: MatusConfig.appearance.shadowsEnabled
            shadowColor: Theming.withAlpha(root.effTone.bg, 0.3)
            shadowBlur: 0.6
        }

        // Cookie shape background
        MaterialShape {
            id: cookieShape

            anchors.fill: parent
            shapeString: MatusConfig.backgroundWidgets.clock.cookie.shape || "Cookie9Sided"
            color: root.colBackground
        }

        // 12-hour tick lines
        Repeater {
            model: 12

            Item {
                required property int index

                anchors.fill: parent
                rotation: (360 / 12) * index

                Rectangle {
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 12
                    height: 3
                    radius: 1.5
                    color: Theming.withAlpha(root.colOnBackground, 0.6)
                }
            }
        }

        // 60-minute tick lines
        Repeater {
            model: 60

            Item {
                required property int index

                visible: index % 5 !== 0
                anchors.fill: parent
                rotation: (360 / 60) * index

                Rectangle {
                    anchors.left: parent.left
                    anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    width: 5
                    height: 1.5
                    radius: 0.75
                    color: Theming.withAlpha(root.colOnBackground, 0.3)
                }
            }
        }

        // Date indicator bubble (Pentagon at top-left)
        Item {
            visible: root.showDate
            z: 10
            width: 52
            height: 52
            x: 4
            y: 4

            MaterialShape {
                anchors.fill: parent
                shape: MaterialShape.Shape.Pentagon
                color: root.colDateContainer
            }

            // matus-text-keep: Titan One numeral from CookieClock.qml
            Text {
                anchors.centerIn: parent
                text: Qt.formatDate(clock.date, "d")
                color: root.colOnDateContainer
                font.family: Theming.fontFamilyDisplay
                font.pixelSize: 22
                font.bold: true
                renderType: Text.QtRendering
            }
        }

        // Hour Hand (classic style: framed rounded rectangle)
        Item {
            anchors.fill: parent
            rotation: -90 + (360 / 12) * (root.clockHour + root.clockMinute / 60)

            Behavior on rotation {
                enabled: root._clockActive

                RotationAnimation {
                    direction: RotationAnimation.Clockwise
                    duration: MatusMotion.durationMedium2
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveEmphasized
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: Math.round(parent.width / 2 - 5)
                width: 74
                height: 10
                radius: 5
                color: root.colHourHand
                border.color: Theming.withAlpha(root.colBackground, 0.8)
                border.width: 2
            }
        }

        // Minute Hand (classic style: flat bar with 15px tail past the pivot)
        Item {
            anchors.fill: parent
            rotation: -90 + (360 / 60) * root.clockMinute

            Behavior on rotation {
                enabled: root._clockActive

                RotationAnimation {
                    direction: RotationAnimation.Clockwise
                    duration: MatusMotion.durationMedium2
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveEmphasized
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: Math.round(parent.width / 2 - 2.5) - 15
                width: 95
                height: 5
                radius: 2.5
                color: root.colMinuteHand
            }
        }

        // Second Hand (line style)
        Item {
            anchors.fill: parent
            rotation: -90 + (360 / 60) * root.clockSecond

            Behavior on rotation {
                enabled: root._clockActive

                RotationAnimation {
                    direction: RotationAnimation.Clockwise
                    duration: MatusMotion.durationMedium1
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveStandardDecel
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: Math.round(parent.width / 2 - 1)
                width: 95
                height: 2
                radius: 1
                color: root.colSecondHand
            }
        }

        // Center pivot dot
        Rectangle {
            z: 12
            anchors.centerIn: parent
            width: 10
            height: 10
            radius: 5
            color: root.colMinuteHand
        }
    }
}
