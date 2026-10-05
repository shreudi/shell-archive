pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Productivity timers widget, end4 TimerWidget port: pomodoro, stopwatch and
// countdown cards backed by the shared timer services. Orientation comes from
// config (Hub toggle). Raw sizes preserved — bgwidgets don't use tokens.
Item {
    id: root

    // --- Public API ---
    property bool vertical: false

    readonly property real widgetWidth: 420
    readonly property real cardSpacing: 12
    readonly property real cardHeight: 120
    readonly property real cardWidth: (root.widgetWidth - root.cardSpacing * 2) / 3

    // --- Layout & Geometry ---

    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    width: implicitWidth
    height: implicitHeight

    Grid {
        id: row

        columns: root.vertical ? 1 : 3
        rows: root.vertical ? 3 : 1
        spacing: root.cardSpacing

        Behavior on columns {
            MatusAnim {
                type: MatusAnim.StandardSmall
            }
        }

        // Pomodoro
        TimerCard {
            icon: MatusPomodoroService.mode === 1 ? "coffee" : "visibility"
            value: MatusPomodoroService.timeString
            label: MatusPomodoroService.modeName
            running: MatusPomodoroService.active
            bgColor: Theming.tertiaryContainer
            shapeColor: Theming.tertiary
            shape: MaterialShape.Shape.Flower
            onToggle: () => {
                if (MatusPomodoroService.active)
                    MatusPomodoroService.pause();
                else
                    MatusPomodoroService.start();
            }
            onReset: () => MatusPomodoroService.reset()
        }

        // Stopwatch
        TimerCard {
            icon: "timer"
            value: MatusStopwatchService.timeString
            label: "Stopwatch"
            running: MatusStopwatchService.active
            shape: MaterialShape.Shape.Sunny
            bgColor: Theming.secondaryContainer
            shapeColor: Theming.secondary
            onToggle: () => {
                if (MatusStopwatchService.active)
                    MatusStopwatchService.pause();
                else
                    MatusStopwatchService.start();
            }
            onReset: () => MatusStopwatchService.reset()
        }

        // Countdown
        TimerCard {
            icon: "hourglass_top"
            value: MatusTimerService.timeString
            label: "Countdown"
            running: MatusTimerService.active
            shape: MaterialShape.Shape.Bun
            onToggle: () => {
                if (MatusTimerService.active)
                    MatusTimerService.pause();
                else
                    MatusTimerService.start();
            }
            onReset: () => MatusTimerService.reset()

            RowLayout {
                anchors.fill: parent
                spacing: 4

                Repeater {
                    model: [1, 5]

                    delegate: Rectangle {
                        required property int modelData

                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: 999
                        color: Theming.withAlpha(Theming.primaryContainerOn, 0.15)

                        MatusText {
                            anchors.centerIn: parent
                            text: "+" + modelData + "m"
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.DemiBold
                            color: Theming.primaryContainerOn
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                for (let i = 0; i < modelData; i++)
                                    MatusTimerService.addMinute();
                            }
                        }
                    }
                }
            }
        }
    }
    // One timer card: shape action button, big value, dim label
    component TimerCard: Rectangle {
        id: timerCard

        property string icon: ""
        property string value: ""
        property string label: ""
        property bool running: false
        property int shape: MaterialShape.Shape.Cookie12Sided
        property color bgColor: Theming.primaryContainer
        property color shapeColor: Theming.primary
        property var onToggle: () => {}
        property var onReset: () => {}
        default property alias extraContent: extraSlot.data

        implicitWidth: root.cardWidth
        implicitHeight: root.cardHeight
        radius: 30
        color: timerCard.bgColor

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: timerCard.onReset()
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: -4

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Item {
                    Layout.fillWidth: true
                }

                Item {
                    implicitWidth: 34
                    implicitHeight: 34

                    MaterialShape {
                        anchors.fill: parent
                        shapeString: {
                            const s = MaterialShape.Shape;
                            if (timerCard.shape === s.Flower)
                                return "Flower";
                            if (timerCard.shape === s.Sunny)
                                return "Sunny";
                            if (timerCard.shape === s.Bun)
                                return "Bun";
                            return "Cookie12Sided";
                        }
                        color: timerCard.shapeColor
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        text: timerCard.running ? "pause" : timerCard.icon
                        font.pixelSize: 18
                        fill: 1
                        color: Theming.primaryOn
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: timerCard.onToggle()
                    }
                }
            }

            Item {
                Layout.fillHeight: true
            }

            ColumnLayout {
                Layout.leftMargin: 2
                Layout.topMargin: -40
                spacing: -4

                MatusText {
                    text: timerCard.value
                    size: Theming.fontSizeLarge
                    weight: MatusText.Weight.Bold
                    features: ({
                            "tnum": 1
                        })
                    color: Theming.primaryContainerOn
                }

                MatusText {
                    text: timerCard.label
                    size: Theming.fontSizeSmall
                    color: Theming.primaryContainerOn
                    opacity: 0.6
                }
            }

            Item {
                id: extraSlot

                Layout.fillWidth: true
                Layout.preferredHeight: children.length > 0 ? 22 : 0
                Layout.topMargin: children.length > 0 ? 6 : 0
            }
        }
    }
}
