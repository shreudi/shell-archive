pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Animations

// Dashboard clock card content, ported from pedro's ClockHeaderCard: an
// oversized primary circle with 90 rotating ticks and a tertiary hand bleeding
// off the left edge, with time / weekday / date on the right. Every element
// enters with a staggered animation each time the dashboard opens; the
// reference's frosted corner blur is intentionally omitted.
// BACKUP DONT REMOVE
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Layout & Geometry ---
    // Time digits are width-bound like the reference, capped by a font-scaled max
    readonly property real timeSize: Math.min(Math.round(72 * Theming.fontMultiplier), Math.round(width * 0.13))
    readonly property real smallTextSize: Math.round(timeSize * 0.3)

    // --- Local State ---
    // Meridian split out of the formatted time, bar-clock style
    readonly property string timeString: Qt.formatTime(systemClock.date, MatusConfig.bar.widgets.clock.format)
    readonly property var timeParts: timeString.split(/[: ]/)
    readonly property string meridian: {
        for (const part of timeParts)
            if (/^(am|pm)$/i.test(part))
                return part;
        return "";
    }
    readonly property string displayTime: timeParts.filter(part => !/^(am|pm)$/i.test(part)).join(":")

    // --- Functions ---
    // Reset every element to its pre-entrance state — the warm loader keeps
    // this content alive between opens, so each open must restart cleanly
    function resetEntrance() {
        circleAnim.reset();
        handAnim.reset();
        timeAnim.reset();
        ampmAnim.reset();
        dayAnim.reset();
        dateAnim.reset();
    }

    function startEntrance() {
        circleAnim.start();
        handAnim.start();
        timeAnim.start();
        ampmAnim.start();
        dayAnim.start();
        dateAnim.start();
    }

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

        precision: SystemClock.Minutes
    }

    // Circle artwork, flattened through a rounded-rect mask: the oversized
    // circle reaches into the card's corner region, so a square clip would
    // leak color outside the rounded corners
    Item {
        id: artwork

        anchors.fill: parent
        layer.enabled: true
        layer.smooth: true
        layer.effect: MultiEffect {
            maskEnabled: true
            maskSource: artMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }

        // Invisible rounded-rect mask source; the layer flattens it to the
        // texture MultiEffect requires of a maskSource
        Rectangle {
            id: artMask

            anchors.fill: parent
            radius: Theming.radiusLg
            visible: false
            layer.enabled: true
            layer.smooth: true
        }

        // Oversized circle bleeding off the left edge (over half off-card)
        Item {
            id: clockCircle

            width: root.height * 1.53
            height: width
            opacity: 0.0

            anchors {
                left: parent.left
                leftMargin: -width * 0.52
                verticalCenter: parent.verticalCenter
            }

            transform: Translate {
                id: circleTranslate

                x: -Math.round(50 * Theming.paddingMultiplier)
            }

            // Solid face
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                color: Theming.primary
            }

            // Tick ring, one revolution per minute (decorative, not time-synced)
            Item {
                id: ticks

                anchors.fill: parent

                RotationAnimation on rotation {
                    from: 0
                    to: 360
                    duration: 60000
                    loops: Animation.Infinite
                    running: root.isOpen
                }

                Repeater {
                    model: 90

                    delegate: Rectangle {
                        id: tick

                        required property int index

                        width: Math.max(1, ticks.width * 0.01)
                        height: ticks.width / 2 * 0.17
                        color: Qt.rgba(1, 1, 1, 0.45)
                        antialiasing: true

                        x: ticks.width / 2 - width / 2
                        y: ticks.height / 2 - ticks.height / 2 * 0.95

                        transform: Rotation {
                            origin.x: tick.width / 2
                            origin.y: ticks.height / 2 * 0.95
                            angle: tick.index * 4
                        }
                    }
                }
            }

            // Fixed tertiary hand riding the circle's horizontal center
            Rectangle {
                id: clockHand

                width: clockCircle.width * 0.183
                height: Math.max(2, Math.round(4 * Theming.paddingMultiplier))
                radius: height / 2
                color: Theming.tertiary
                opacity: 0.0

                x: clockCircle.width - width + clockCircle.width * 0.06
                y: clockCircle.height / 2 - height / 2
            }

            SlideAnim {
                id: circleAnim

                target: clockCircle
                slide: circleTranslate
                offset: -Math.round(50 * Theming.paddingMultiplier)
                delayBase: 80
            }

            FadeAnim {
                id: handAnim

                target: clockHand
                delayBase: 200
            }
        }
    }

    // Time and date block, clear of the circle artwork
    ColumnLayout {
        anchors {
            left: parent.left
            leftMargin: clockCircle.width + clockCircle.anchors.leftMargin + Math.round(24 * Theming.paddingMultiplier)
            right: parent.right
            rightMargin: Math.round(20 * Theming.paddingMultiplier)
            verticalCenter: parent.verticalCenter
        }

        spacing: Math.round(-10 * Theming.fontMultiplier)

        // Time digits with the meridian split into a small suffix
        RowLayout {
            Layout.alignment: Qt.AlignHCenter

            spacing: Math.round(4 * Theming.fontMultiplier)

            Text {
                id: timeText

                text: root.displayTime
                color: Theming.primaryContainerOn
                font.family: Theming.fontFamily
                font.pixelSize: root.timeSize
                // wght 800 — the reference's maximum-bold digits (house Bold token is 700)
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

            Text {
                id: ampmText

                text: root.meridian
                visible: text !== ""
                color: Theming.primaryContainerOn
                font.family: Theming.fontFamily
                font.pixelSize: root.smallTextSize
                font.variableAxes: Theming.fontAxesRegular
                Layout.alignment: Qt.AlignBottom
                Layout.bottomMargin: Math.round(root.timeSize * 0.2)
                opacity: 0.0
                scale: 0.9

                PopAnim {
                    id: ampmAnim

                    target: ampmText
                    delayBase: 220
                }
            }
        }

        // Weekday + date row
        RowLayout {
            Layout.alignment: Qt.AlignHCenter

            spacing: Math.round(6 * Theming.fontMultiplier)

            Text {
                id: dayText

                text: Qt.formatDate(systemClock.date, "dddd")
                color: Theming.primaryContainerOn
                font.family: Theming.fontFamily
                font.pixelSize: root.smallTextSize
                font.variableAxes: Theming.fontAxesRegular
                opacity: 0.0

                transform: Translate {
                    id: dayTranslate

                    x: Math.round(20 * Theming.fontMultiplier)
                }

                SlideAnim {
                    id: dayAnim

                    target: dayText
                    slide: dayTranslate
                    offset: Math.round(20 * Theming.fontMultiplier)
                    delayBase: 280
                }
            }

            Text {
                id: dateText

                text: Qt.formatDate(systemClock.date, "dd MMMM")
                color: Theming.primaryContainerOn
                font.family: Theming.fontFamily
                font.pixelSize: root.smallTextSize
                font.variableAxes: Theming.fontAxesRegular
                opacity: 0.0

                transform: Translate {
                    id: dateTranslate

                    x: Math.round(20 * Theming.fontMultiplier)
                }

                SlideAnim {
                    id: dateAnim

                    target: dateText
                    slide: dateTranslate
                    offset: Math.round(20 * Theming.fontMultiplier)
                    delayBase: 320
                }
            }
        }
    }
}
