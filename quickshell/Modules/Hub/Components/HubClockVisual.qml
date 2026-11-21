pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Components.Animations
import qs.Components.Shapes

// HubClockVisual — Miniature exact recreation of CookieClock.qml on its classic setting.
// Features Cookie9Sided shape, full minute/hour dial ticks, central display time numerals,
// classic framed hour hand, classic minute hand with tail, line second hand, and pentagon date bubble.
Item {
    id: root

    // --- Public API ---
    property var tone: null
    property color colBackground: effTone ? Theming.withAlpha(effTone.acc, 0.22) : Theming.withAlpha(Theming.primaryContainer, 0.95)
    property color colOnBackground: effTone ? effTone.on : Theming.primaryContainerOn
    property color colHourHand: effTone ? effTone.acc : Theming.primary
    property color colMinuteHand: effTone ? effTone.on : Theming.tertiary
    property color colSecondHand: effTone ? effTone.acc : Theming.secondary
    property color colDateContainer: effTone ? effTone.well : Theming.secondaryContainer
    property color colOnDateContainer: effTone ? effTone.on : Theming.secondaryContainerOn
    property bool showDate: false

    // --- Local State ---
    readonly property var effTone: root.tone

    // --- Local State ---
    readonly property real baseSize: 230
    readonly property int clockHour: clock.date.getHours() % 12
    readonly property int clockMinute: clock.date.getMinutes()
    readonly property int clockSecond: clock.date.getSeconds()

    // --- Bindings ---
    implicitWidth: Math.round(140 * Theming.spacingMultiplier)
    implicitHeight: Math.round(140 * Theming.spacingMultiplier)

    // --- Child Objects ---
    SystemClock {
        id: clock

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
            shadowEnabled: true
            shadowColor: Theming.withAlpha(root.effTone ? root.effTone.bg : Theming.shadow, 0.3)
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
                    anchors.leftMargin: Math.round(12 * Theming.paddingMultiplier)
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(12 * Theming.paddingMultiplier)
                    height: Math.round(3 * Theming.paddingMultiplier)
                    radius: Math.round(1.5 * Theming.radiusMultiplier)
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
                    anchors.leftMargin: Math.round(12 * Theming.paddingMultiplier)
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(5 * Theming.paddingMultiplier)
                    height: Math.round(1.5 * Theming.paddingMultiplier)
                    radius: Math.round(0.75 * Theming.radiusMultiplier)
                    color: Theming.withAlpha(root.colOnBackground, 0.3)
                }
            }
        }

        // Digital time column in the center
        Column {
            anchors.centerIn: parent
            spacing: Math.round(-15 * Theming.spacingMultiplier)

            // matus-text-keep: Titan One display numerals from CookieClock.qml
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: ("0" + (root.clockHour === 0 ? 12 : root.clockHour)).slice(-2)
                color: Theming.withAlpha(root.colOnBackground, 0.35)
                font.family: Theming.fontFamilyDisplay
                font.pixelSize: Math.round(70 * Theming.fontMultiplier)
                font.weight: Font.Medium
                font.letterSpacing: 4
                renderType: Text.QtRendering
            }

            // matus-text-keep: Titan One display numerals from CookieClock.qml
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: ("0" + root.clockMinute).slice(-2)
                color: Theming.withAlpha(root.colOnBackground, 0.35)
                font.family: Theming.fontFamilyDisplay
                font.pixelSize: Math.round(70 * Theming.fontMultiplier)
                font.weight: Font.Medium
                font.letterSpacing: 4
                renderType: Text.QtRendering
            }
        }

        // Date indicator bubble (Pentagon at top-left)
        Item {
            visible: root.showDate
            z: 10
            width: Math.round(52 * Theming.paddingMultiplier)
            height: Math.round(52 * Theming.paddingMultiplier)
            x: Math.round(4 * Theming.paddingMultiplier)
            y: Math.round(4 * Theming.paddingMultiplier)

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
                font.pixelSize: Math.round(22 * Theming.fontMultiplier)
                font.bold: true
                renderType: Text.QtRendering
            }
        }

        // Hour Hand (classic style: framed rounded rectangle)
        Item {
            anchors.fill: parent
            rotation: -90 + (360 / 12) * (root.clockHour + root.clockMinute / 60)

            Behavior on rotation {
                RotationAnimation {
                    direction: RotationAnimation.Clockwise
                    duration: MatusMotion.durationMedium2
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveEmphasized
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: Math.round(parent.width / 2 - 5 * Theming.paddingMultiplier)
                width: Math.round(74 * Theming.paddingMultiplier)
                height: Math.round(10 * Theming.paddingMultiplier)
                radius: Math.round(5 * Theming.radiusMultiplier)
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
                RotationAnimation {
                    direction: RotationAnimation.Clockwise
                    duration: MatusMotion.durationMedium2
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveEmphasized
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: Math.round(parent.width / 2 - 2.5 * Theming.paddingMultiplier) - Math.round(15 * Theming.paddingMultiplier)
                width: Math.round(95 * Theming.paddingMultiplier)
                height: Math.round(5 * Theming.paddingMultiplier)
                radius: Math.round(2.5 * Theming.radiusMultiplier)
                color: root.colMinuteHand
            }
        }

        // Second Hand (line style)
        Item {
            anchors.fill: parent
            rotation: -90 + (360 / 60) * root.clockSecond

            Behavior on rotation {
                RotationAnimation {
                    direction: RotationAnimation.Clockwise
                    duration: MatusMotion.durationMedium1
                    easing.type: Easing.OutQuad
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: Math.round(parent.width / 2 - 1 * Theming.paddingMultiplier)
                width: Math.round(95 * Theming.paddingMultiplier)
                height: Math.round(2 * Theming.paddingMultiplier)
                radius: Math.round(1 * Theming.radiusMultiplier)
                color: root.colSecondHand
            }
        }

        // Center pivot dot
        Rectangle {
            z: 12
            anchors.centerIn: parent
            width: Math.round(10 * Theming.paddingMultiplier)
            height: Math.round(10 * Theming.paddingMultiplier)
            radius: Math.round(5 * Theming.radiusMultiplier)
            color: root.colMinuteHand
        }
    }
}
