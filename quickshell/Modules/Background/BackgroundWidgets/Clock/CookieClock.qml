pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Shapes

// Cookie clock widget — M3 Expressive morphing cookie clock with configurable dial, hands, and date.
// ALOT OF THE STUFF HERE ARE UNSCALED TO PRESERVE LOOK
Item {
    id: root

    // --- Public API ---
    readonly property real implicitSize: 230

    // --- Surface Visibility ---
    readonly property bool surfaceHidden: QsWindow.window ? !QsWindow.window.visible : false

    // --- Colors & Styling ---
    readonly property color colBackground: Theming.withAlpha(Theming.primaryContainer, 0.95)
    readonly property color colOnBackground: Theming.primaryContainerOn
    readonly property color colHourHand: Theming.primary
    readonly property color colMinuteHand: Theming.tertiary
    readonly property color colSecondHand: Theming.secondary
    readonly property color colDateContainer: Theming.secondaryContainer
    readonly property color colOnDateContainer: Theming.secondaryContainerOn

    // --- Clock Time & Angles ---
    readonly property int clockHour: clock.date.getHours() % 12
    readonly property int clockMinute: clock.date.getMinutes()
    readonly property int clockSecond: clock.date.getSeconds()

    implicitWidth: implicitSize
    implicitHeight: implicitSize
    width: implicitWidth
    height: implicitHeight

    SystemClock {
        id: clock

        precision: MatusConfig.backgroundWidgets.clock.analog.cookie.secondHandStyle !== "hide" ? SystemClock.Seconds : SystemClock.Minutes
    }

    // Cookie shape background container with optional continuous rotation
    Item {
        id: cookieContainer

        // Ambient spin accumulator, kept in [0, 360); unwinds back to upright on disable
        property real ambientRotation: 0

        // Settle back to the default orientation — fresh revolution from upright
        // while continuous rotation is on, animated unwind otherwise. Called on
        // the config toggle and on surface hide/reveal (spin pauses while covered).
        function settleRotation() {
            ambientSpin.stop();
            if (root.surfaceHidden)
                return;
            if (MatusConfig.backgroundWidgets.clock.analog.cookie.constantlyRotate) {
                ambientReset.stop();  // snaps any mid-unwind value back to 0
                ambientSpin.start();
            } else if (ambientRotation > 0.5) {
                ambientReset.to = ambientRotation > 180 ? 360 : 0;
                ambientReset.restart();
            }
        }

        Component.onCompleted: {
            if (MatusConfig.backgroundWidgets.clock.analog.cookie.constantlyRotate && !root.surfaceHidden)
                ambientSpin.start();
        }

        anchors.fill: parent
        rotation: ambientRotation

        // Continuous ambient spin — always restarts from upright on enable
        RotationAnimation on ambientRotation {
            id: ambientSpin

            running: false
            // 30s full revolution — deliberate raw value, no motion-ladder token for ambient loops
            duration: 30000
            from: 0
            to: 360
            loops: Animation.Infinite
        }

        // Settle to upright when switched off, taking the shortest way (360 ≡ 0)
        NumberAnimation {
            id: ambientReset

            target: cookieContainer
            property: "ambientRotation"
            duration: MatusMotion.durationLong2
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveEmphasized
            onStopped: cookieContainer.ambientRotation = 0
        }

        Connections {
            function onConstantlyRotateChanged() {
                cookieContainer.settleRotation();
            }

            target: MatusConfig.backgroundWidgets.clock.analog.cookie
        }

        // Resume the spin (or finish the unwind) once the surface is visible again
        Connections {
            function onSurfaceHiddenChanged() {
                cookieContainer.settleRotation();
            }

            target: root
        }

        // Drop shadow behind cookie shape
        MultiEffect {
            anchors.fill: parent
            source: cookieShape
            shadowEnabled: true
            shadowColor: Theming.withAlpha(Theming.shadow, 0.3)
            shadowBlur: 0.6
        }

        MaterialShape {
            id: cookieShape

            anchors.fill: parent
            color: root.colBackground
            shapeString: MatusConfig.backgroundWidgets.clock.analog.cookie.shape
        }
    }

    // Outer minute/hour dial markings
    MinuteMarks {
        anchors.fill: parent
        color: root.colOnBackground
        style: MatusConfig.backgroundWidgets.clock.analog.cookie.dialNumberStyle
    }

    // Digital time column in the center — fade with zoom settle (grow away, shrink in)
    TimeColumn {
        anchors.centerIn: parent
        color: Theming.withAlpha(root.colOnBackground, 0.4)
        hour: root.clockHour
        minute: root.clockMinute
        opacity: MatusConfig.backgroundWidgets.clock.analog.cookie.timeIndicators ? 1 : 0
        visible: opacity > 0
        scale: 1.4 - 0.4 * opacity

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.DefaultEffects
            }
        }

        Behavior on scale {
            MorphAnim {}
        }
    }

    // Minute hand
    FadeGroup {
        anchors.fill: parent
        shown: minuteHand.style !== "hide"

        MinuteHand {
            id: minuteHand

            anchors.fill: parent
            clockMinute: root.clockMinute
            color: root.colMinuteHand
            style: MatusConfig.backgroundWidgets.clock.analog.cookie.minuteHandStyle
        }
    }

    // Hour hand
    FadeGroup {
        anchors.fill: parent
        shown: hourHand.style !== "hide"

        HourHand {
            id: hourHand

            anchors.fill: parent
            clockHour: root.clockHour
            clockMinute: root.clockMinute
            color: root.colHourHand
            style: MatusConfig.backgroundWidgets.clock.analog.cookie.hourHandStyle
        }
    }

    // Second hand
    FadeGroup {
        anchors.fill: parent
        shown: secondHand.style !== "hide"

        SecondHand {
            id: secondHand

            anchors.fill: parent
            clockSecond: root.clockSecond
            color: root.colSecondHand
            style: MatusConfig.backgroundWidgets.clock.analog.cookie.secondHandStyle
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

    // Date indicator
    FadeGroup {
        anchors.fill: parent
        shown: dateIndicator.style !== "hide"

        DateIndicator {
            id: dateIndicator

            anchors.fill: parent
            color: root.colDateContainer
            date: clock.date
            onColor: root.colOnDateContainer
            style: MatusConfig.backgroundWidgets.clock.analog.cookie.dateStyle
        }
    }

    // --- Inline Component Definitions ---

    // 300ms emphasized morph — end4 "elementResize" timing for style/geometry transitions
    component MorphAnim: NumberAnimation {
        duration: MatusMotion.durationMedium2
        easing.type: Easing.BezierSpline
        easing.bezierCurve: MatusMotion.curveEmphasized
    }

    // Opacity-fade show/hide container — end4 FadeLoader pattern
    component FadeGroup: Item {
        default property alias content: fadeHolder.data

        property bool shown: true

        opacity: shown ? 1 : 0
        visible: opacity > 0

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.DefaultEffects
            }
        }

        Item {
            id: fadeHolder

            anchors.fill: parent
        }
    }

    // Dial marks: dots, numbers, full lines, or none — crossfades between styles
    component MinuteMarks: Item {
        id: marksRoot

        property color color: Theming.primaryContainerOn
        property string style: "numbers"

        // 12-3-6-9 big subtle hour numbers
        FadeGroup {
            anchors.fill: parent
            shown: marksRoot.style === "numbers"

            Repeater {
                model: 4

                Item {
                    id: numRotator

                    required property int index

                    anchors.fill: parent
                    rotation: (360 / 4) * (index + 1)

                    Item {
                        anchors {
                            top: parent.top
                            horizontalCenter: parent.horizontalCenter
                            topMargin: 12
                        }
                        width: 60
                        height: 60

                        // matus-text-keep: Titan One clock numeral (font.bold on display font).
                        Text {
                            anchors.centerIn: parent
                            rotation: -numRotator.rotation
                            text: String((numRotator.index + 1) * 3)
                            color: Theming.withAlpha(marksRoot.color, 0.22)
                            font.family: Theming.fontFamilyDisplay
                            font.pixelSize: Math.round(52 * Theming.fontMultiplier)
                            font.bold: true
                        }
                    }
                }
            }
        }

        // 12 Dots
        FadeGroup {
            anchors.fill: parent
            shown: marksRoot.style === "dots"

            Repeater {
                model: 12

                Item {
                    required property int index

                    anchors.fill: parent
                    rotation: (360 / 12) * index

                    Rectangle {
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        width: 6
                        height: 6
                        radius: 3
                        color: Theming.withAlpha(marksRoot.color, 0.6)
                    }
                }
            }
        }

        // Full hour & minute tick lines
        FadeGroup {
            anchors.fill: parent
            shown: marksRoot.style === "full"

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
                        color: Theming.withAlpha(marksRoot.color, 0.6)
                    }
                }
            }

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
                        color: Theming.withAlpha(marksRoot.color, 0.3)
                    }
                }
            }
        }
    }

    // Digital time column
    component TimeColumn: Column {
        id: colRoot

        property int hour: 0
        property int minute: 0
        property color color: Theming.primaryContainerOn

        spacing: -8

        // matus-text-keep: Titan One clock numeral (font.bold on display font).
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: ("0" + (colRoot.hour === 0 ? 12 : colRoot.hour)).slice(-2)
            color: colRoot.color
            font.family: Theming.fontFamilyDisplay
            font.pixelSize: Math.round(36 * Theming.fontMultiplier)
            font.bold: true
        }

        // matus-text-keep: Titan One clock numeral (font.bold on display font).
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: ("0" + colRoot.minute).slice(-2)
            color: colRoot.color
            font.family: Theming.fontFamilyDisplay
            font.pixelSize: Math.round(36 * Theming.fontMultiplier)
            font.bold: true
        }
    }

    // Hour hand — hollow is an alpha fade of the fill on a border-always rect (end4 pattern)
    component HourHand: Item {
        id: hourHandRoot

        required property int clockHour
        required property int clockMinute
        property string style: "fill"
        property color color: Theming.primary

        readonly property real handLength: 74
        readonly property real handWidth: style === "classic" ? 10 : 20

        // Fill color fades out in the hollow style; border stays for the outlined look
        property real fillColorAlpha: style === "hollow" ? 0 : 1

        rotation: -90 + (360 / 12) * (clockHour + clockMinute / 60)

        Behavior on fillColorAlpha {
            MorphAnim {}
        }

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
            x: Math.round(parent.width / 2 - hourHandRoot.handWidth / 2)
            width: hourHandRoot.handLength
            height: hourHandRoot.handWidth
            radius: height / 2
            color: Qt.rgba(hourHandRoot.color.r, hourHandRoot.color.g, hourHandRoot.color.b, hourHandRoot.fillColorAlpha)
            border.color: hourHandRoot.color
            border.width: 4

            Behavior on x {
                MorphAnim {}
            }

            Behavior on height {
                MorphAnim {}
            }
        }
    }

    // Minute hand — classic is end4's flat bar: thin, low rounding, tail past the pivot
    component MinuteHand: Item {
        id: minuteHandRoot

        required property int clockMinute
        property string style: "medium"
        property color color: Theming.tertiary

        readonly property real handLength: 95
        readonly property real handWidth: style === "bold" ? 20 : (style === "medium" ? 14 : (style === "classic" ? 5 : 6))

        rotation: -90 + (360 / 60) * clockMinute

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
            x: Math.round(parent.width / 2 - minuteHandRoot.handWidth / 2) - (minuteHandRoot.style === "classic" ? 15 : 0)
            width: minuteHandRoot.handLength
            height: minuteHandRoot.handWidth
            radius: height / 2
            color: minuteHandRoot.color

            Behavior on x {
                MorphAnim {}
            }

            Behavior on height {
                MorphAnim {}
            }
        }
    }

    // Second hand — line retracts into the pivot, tip dot scales away (end4 geometry morphs)
    component SecondHand: Item {
        id: secondHandRoot

        required property int clockSecond
        property string style: "dot"
        property color color: Theming.secondary

        readonly property real dotSize: 18

        rotation: -90 + (360 / 60) * clockSecond

        Behavior on rotation {
            RotationAnimation {
                direction: RotationAnimation.Clockwise
                duration: MatusMotion.durationMedium1
                easing.type: Easing.OutQuad
            }
        }

        // Line style
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: Math.round(parent.width / 2 - 1)
            width: secondHandRoot.style === "dot" ? 0 : 95
            height: 2
            radius: 1
            color: secondHandRoot.color
            visible: width > 0

            Behavior on width {
                MorphAnim {}
            }
        }

        // Dot or satellite style
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: Math.round(parent.width / 2 + 92 - secondHandRoot.dotSize / 2)
            width: secondHandRoot.dotSize
            height: secondHandRoot.dotSize
            radius: secondHandRoot.dotSize / 2
            scale: secondHandRoot.style === "line" ? 0 : 1
            color: secondHandRoot.color
            visible: scale > 0

            Behavior on scale {
                MorphAnim {}
            }
        }
    }

    // Date indicator: bubble, rect, border, or hide — crossfades between styles
    component DateIndicator: Item {
        id: dateRoot

        property var date: new Date()
        property string style: "bubble"
        property color color: Theming.secondaryContainer
        property color onColor: Theming.secondaryContainerOn

        // Bubble style: Day of month top-left, Month bottom-right
        FadeGroup {
            anchors.fill: parent
            shown: dateRoot.style === "bubble"

            // Day bubble
            Item {
                z: 10
                width: 52
                height: 52
                x: 2
                y: 2

                MaterialShape {
                    anchors.fill: parent
                    shape: MaterialShape.Shape.Pentagon
                    color: Theming.tertiaryContainer
                }

                // matus-text-keep: Titan One clock numeral (font.bold on display font).
                Text {
                    anchors.centerIn: parent
                    text: Qt.formatDate(dateRoot.date, "d")
                    color: Theming.tertiaryContainerOn
                    font.family: Theming.fontFamilyDisplay
                    font.pixelSize: Math.round(22 * Theming.fontMultiplier)
                    font.bold: true
                }
            }

            // Month bubble
            Item {
                z: 10
                width: 52
                height: 52
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: 2
                anchors.bottomMargin: 2

                MaterialShape {
                    anchors.fill: parent
                    shape: MaterialShape.Shape.Pill
                    color: Theming.secondaryContainer
                }

                // matus-text-keep: Titan One clock numeral (font.bold on display font).
                Text {
                    anchors.centerIn: parent
                    text: Qt.formatDate(dateRoot.date, "MM")
                    color: Theming.secondaryContainerOn
                    font.family: Theming.fontFamilyDisplay
                    font.pixelSize: Math.round(20 * Theming.fontMultiplier)
                    font.bold: true
                }
            }
        }

        // Rect / border style: single date badge on the right
        FadeGroup {
            anchors.fill: parent
            shown: dateRoot.style === "rect" || dateRoot.style === "border"

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                anchors.right: parent.right
                anchors.rightMargin: 16
                width: 36
                height: 28
                radius: 6
                color: dateRoot.style === "rect" ? dateRoot.color : "transparent"
                border.color: dateRoot.style === "border" ? dateRoot.color : "transparent"
                border.width: dateRoot.style === "border" ? 2 : 0

                // matus-text-keep: Titan One clock numeral (font.bold on display font).
                Text {
                    anchors.centerIn: parent
                    text: Qt.formatDate(dateRoot.date, "d")
                    color: dateRoot.onColor
                    font.family: Theming.fontFamilyDisplay
                    font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                    font.bold: true
                }
            }
        }
    }
}
