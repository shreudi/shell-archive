pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Animations

// Clock face card for the Clock dashboard progress column: circular analog
// dial (hour / minute / second hands) on a primaryContainer card, paired with
// the digital time, meridian badge, and date. Elements enter with staggered
// animations each time the dashboard opens.
Rectangle {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Colors & Styling ---
    readonly property color colFace: Theming.withAlpha(Theming.primaryContainerOn, 0.08)
    readonly property color colOnFace: Theming.primaryContainerOn

    // --- Layout & Geometry ---
    readonly property int dialSize: Math.round(120 * Theming.paddingMultiplier)

    // --- Local State ---
    readonly property int clockHour: systemClock.date.getHours() % 12
    readonly property int clockMinute: systemClock.date.getMinutes()
    readonly property int clockSecond: systemClock.date.getSeconds()

    readonly property string timeString: Qt.formatTime(systemClock.date, MatusConfig.bar.widgets.clock.format)
    // Meridian split out of the formatted time, bar-clock style
    readonly property string meridian: {
        for (const part of timeString.split(/[: ]/))
            if (/^(am|pm)$/i.test(part))
                return part;
        return "";
    }
    // Strip only the meridian token — formats without ":" separators must
    // reach the label verbatim
    readonly property string displayTime: root.meridian !== "" ? timeString.split(root.meridian).join("").trim() : timeString

    // --- Functions ---
    // Warm-loader restart pattern (see HomeClock): reset to pre-entrance
    // state, then start on every open
    function resetEntrance() {
        dialAnim.reset();
        timeAnim.reset();
        meridianAnim.reset();
        dateAnim.reset();
    }

    function startEntrance() {
        dialAnim.start();
        timeAnim.start();
        meridianAnim.start();
        dateAnim.start();
    }

    implicitWidth: dialSize + timeCol.implicitWidth + Theming.panelPadding * 3
    implicitHeight: dialSize + Theming.panelPadding * 2
    radius: Theming.radiusLg
    color: Theming.withAlpha(Theming.primaryContainer, MatusConfig.appearance.layerTransparency)

    onIsOpenChanged: {
        if (!isOpen)
            return;
        resetEntrance();
        Qt.callLater(startEntrance);
    }

    // Safety net in case construction happens while already open (initial
    // binding evaluation may not deliver the isOpen edge to the handler above)
    Component.onCompleted: {
        if (isOpen)
            Qt.callLater(startEntrance);
    }

    SystemClock {
        id: systemClock

        precision: SystemClock.Seconds
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.panelPadding

        // Analog dial: face ring, hour ticks, hour & minute hands, second hand
        Item {
            id: dial

            readonly property real hourLength: width * 0.22
            readonly property real hourWidth: Math.max(3, width * 0.05)
            readonly property real minuteLength: width * 0.33
            readonly property real minuteWidth: Math.max(2, width * 0.03)
            readonly property real secondLength: width * 0.35
            readonly property real secondWidth: Math.max(1.5, width * 0.015)

            Layout.preferredWidth: root.dialSize
            Layout.preferredHeight: root.dialSize
            opacity: 0.0

            transform: Translate {
                id: dialTranslate

                x: -Math.round(30 * Theming.paddingMultiplier)
            }

            SlideAnim {
                id: dialAnim

                target: dial
                slide: dialTranslate
                offset: -Math.round(30 * Theming.paddingMultiplier)
                delayBase: 80
            }

            // Face ring
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: root.colFace
            }

            // Hour ticks, bolder on the quarters
            Repeater {
                model: 12

                delegate: Item {
                    required property int index

                    anchors.fill: parent
                    rotation: 30 * index

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: Math.round(root.dialSize * 0.07)
                        width: root.dialSize * 0.018
                        height: root.dialSize * 0.05
                        radius: width / 2
                        color: Theming.withAlpha(root.colOnFace, index % 3 === 0 ? 0.7 : 0.35)
                        antialiasing: true
                    }
                }
            }

            // Hour hand
            Item {
                anchors.fill: parent
                rotation: 30 * (root.clockHour + root.clockMinute / 60)

                Behavior on rotation {
                    enabled: root.isOpen

                    RotationAnimation {
                        direction: RotationAnimation.Clockwise
                        duration: MatusMotion.durationMedium2
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveEmphasized
                    }
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.verticalCenter
                    width: dial.hourWidth
                    height: dial.hourLength
                    radius: width / 2
                    color: Theming.withAlpha(root.colOnFace, 0.75)
                    antialiasing: true
                }
            }

            // Minute hand
            Item {
                anchors.fill: parent
                rotation: 6 * (root.clockMinute + root.clockSecond / 60)

                Behavior on rotation {
                    enabled: root.isOpen

                    RotationAnimation {
                        direction: RotationAnimation.Clockwise
                        duration: MatusMotion.durationMedium2
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveEmphasized
                    }
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.verticalCenter
                    width: dial.minuteWidth
                    height: dial.minuteLength
                    radius: width / 2
                    color: root.colOnFace
                    antialiasing: true
                }
            }

            // Line second hand, tertiary accent
            Item {
                anchors.fill: parent
                rotation: 6 * root.clockSecond

                Behavior on rotation {
                    enabled: root.isOpen

                    RotationAnimation {
                        direction: RotationAnimation.Clockwise
                        duration: MatusMotion.durationMedium1
                        easing.type: Easing.OutQuad
                    }
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.verticalCenter
                    width: dial.secondWidth
                    height: dial.secondLength
                    radius: width / 2
                    color: Theming.tertiary
                    antialiasing: true
                }
            }

            // Center pivot dot
            Rectangle {
                anchors.centerIn: parent
                width: Math.max(4, root.dialSize * 0.045)
                height: width
                radius: width / 2
                color: root.colOnFace
                antialiasing: true
            }
        }

        // Digital time, meridian badge, and date column
        ColumnLayout {
            id: timeCol

            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: Theming.spacingSm

            RowLayout {
                spacing: Theming.spacingSm

                Text {
                    id: timeText

                    text: root.displayTime
                    color: root.colOnFace
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeDisplay
                    font.variableAxes: ({
                            "wght": 800,
                            "wdth": 100
                        })
                    opacity: 0.0
                    scale: 0.9

                    PopAnim {
                        id: timeAnim

                        target: timeText
                        delayBase: 160
                    }
                }

                Rectangle {
                    id: meridianPill

                    visible: root.meridian !== ""
                    implicitWidth: meridianText.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(20 * Theming.paddingMultiplier)
                    radius: Theming.radiusPill
                    color: Theming.withAlpha(root.colOnFace, 0.15)
                    Layout.alignment: Qt.AlignVCenter
                    opacity: 0.0
                    scale: 0.9

                    PopAnim {
                        id: meridianAnim

                        target: meridianPill
                        delayBase: 220
                    }

                    Text {
                        id: meridianText

                        anchors.centerIn: parent
                        text: root.meridian.toUpperCase()
                        color: root.colOnFace
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmallest
                        font.variableAxes: Theming.fontAxesBold
                    }
                }
            }

            Text {
                id: dateText

                text: Qt.formatDate(systemClock.date, "dddd, d MMMM")
                color: Theming.withAlpha(root.colOnFace, Theming.opacitySecondary)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallie
                font.variableAxes: Theming.fontAxesMedium
                opacity: 0.0

                transform: Translate {
                    id: dateTranslate

                    x: Math.round(20 * Theming.paddingMultiplier)
                }

                SlideAnim {
                    id: dateAnim

                    target: dateText
                    slide: dateTranslate
                    offset: Math.round(20 * Theming.paddingMultiplier)
                    delayBase: 260
                }
            }
        }
    }
}
