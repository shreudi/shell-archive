pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Time-progress column for the Clock dashboard: a "Today" hero card with a
// 24-hour segment strip and remaining-time readout on top, and a "Rhythm"
// card with week / month / year progress rows below. Publishes its own
// footprint — DashboardContent sizes the popout around the active view.
ColumnLayout {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Layout & Geometry ---
    readonly property int stripCellWidth: Math.round(9 * Theming.paddingMultiplier)
    readonly property int stripWidth: 24 * stripCellWidth + 23 * Theming.spacingXs
    readonly property int columnWidth: stripWidth + Theming.panelPadding * 2

    // --- Time State ---
    readonly property var now: systemClock.date
    readonly property real dayFraction: (now.getHours() * 60 + now.getMinutes()) / 1440
    // Monday-start week: (getDay() + 6) % 7 gives Mon=0 … Sun=6
    readonly property real weekFraction: ((now.getDay() + 6) % 7 + dayFraction) / 7
    readonly property int daysInMonth: new Date(now.getFullYear(), now.getMonth() + 1, 0).getDate()
    readonly property real monthFraction: (now.getDate() - 1 + dayFraction) / daysInMonth
    readonly property int dayOfYear: Math.floor((Date.UTC(now.getFullYear(), now.getMonth(), now.getDate()) - Date.UTC(now.getFullYear(), 0, 1)) / 86400000)
    readonly property int daysInYear: ((now.getFullYear() % 4 === 0 && now.getFullYear() % 100 !== 0) || now.getFullYear() % 400 === 0) ? 366 : 365
    readonly property real yearFraction: (dayOfYear + dayFraction) / daysInYear
    readonly property int minutesLeft: 1440 - now.getHours() * 60 - now.getMinutes()
    readonly property string timeLeftText: {
        const h = Math.floor(minutesLeft / 60);
        const m = minutesLeft % 60;
        if (h === 0)
            return m + " m";
        if (m === 0)
            return h + " h";
        return h + " h " + m + " m";
    }
    readonly property var rhythmRows: [
        {
            "label": "This week",
            "fraction": weekFraction,
            "color": Theming.primary
        },
        {
            "label": "This month",
            "fraction": monthFraction,
            "color": Theming.secondary
        },
        {
            "label": "This year",
            "fraction": yearFraction,
            "color": Theming.tertiary
        }
    ]

    // --- Local State ---
    // Animated 0→1 on open — strip cells with index <= reveal * 24 are
    // visible, producing the left-to-right fill sweep
    property real stripReveal: 0

    // --- Functions ---
    // Warm-loader restart pattern (see HomeClock): reset to pre-entrance
    // state, then start on every open
    function resetEntrance() {
        heroAnim.reset();
        rhythmAnim.reset();
        stripRevealAnim.stop();
        stripReveal = 0;
    }

    function startEntrance() {
        heroAnim.start();
        rhythmAnim.start();
        stripRevealAnim.restart();
    }

    spacing: Theming.spacingMd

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

    // Entrance animations
    PopAnim {
        id: heroAnim

        target: heroCard
    }

    PopAnim {
        id: rhythmAnim

        target: rhythmCard
        delayBase: 120
    }

    SequentialAnimation {
        id: stripRevealAnim

        PauseAnimation {
            duration: MatusMotion.scaledMs(180)
        }

        NumberAnimation {
            target: root
            property: "stripReveal"
            from: 0
            to: 1
            duration: MatusMotion.durationLong2
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveStandardDecel
        }
    }

    // Top Today hero card: percent elapsed + 24-hour strip + time-left footer
    Rectangle {
        id: heroCard

        Layout.preferredWidth: root.columnWidth
        Layout.fillHeight: true
        radius: Theming.radiusLg
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Theming.panelPadding
            spacing: Theming.spacing

            // Header: today icon + title + big percent elapsed
            RowLayout {
                Layout.fillWidth: true
                spacing: Theming.spacingSm

                Rectangle {
                    implicitWidth: Theming.iconCircleSize
                    implicitHeight: Theming.iconCircleSize
                    radius: width / 2
                    color: Theming.primaryContainer

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "today"
                        color: Theming.primaryContainerOn
                        font.pixelSize: Theming.iconSizeSm
                    }
                }

                Text {
                    text: "Today"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                    font.variableAxes: Theming.fontAxesDemiBold
                }

                Item {
                    Layout.fillWidth: true
                }

                Text {
                    text: Math.round(root.dayFraction * 100) + "%"
                    color: Theming.primary
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeDisplay
                    font.variableAxes: Theming.fontAxesBold
                }
            }

            Item {
                Layout.fillHeight: true
            }

            // 24-hour segment strip: past hours fill in, the current hour
            // pulses, future hours stay faint
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Theming.spacingXs

                Repeater {
                    model: 24

                    delegate: Rectangle {
                        id: stripCell

                        required property int index

                        readonly property bool isPast: index < root.now.getHours()
                        readonly property bool isNow: index === root.now.getHours()

                        Layout.preferredWidth: root.stripCellWidth
                        Layout.preferredHeight: Math.round(14 * Theming.paddingMultiplier)
                        radius: height / 2
                        color: isNow ? Theming.tertiary : isPast ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover)
                        opacity: index <= root.stripReveal * 24 ? 1 : 0

                        // Gentle heartbeat on the current hour
                        SequentialAnimation on scale {
                            running: root.isOpen && stripCell.isNow
                            loops: Animation.Infinite
                            alwaysRunToEnd: true

                            NumberAnimation {
                                to: 1.3
                                duration: MatusMotion.durationMedium2
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: MatusMotion.curveStandard
                            }

                            NumberAnimation {
                                to: 1
                                duration: MatusMotion.durationMedium2
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: MatusMotion.curveStandard
                            }
                        }
                    }
                }
            }

            Item {
                Layout.fillHeight: true
            }

            // Footer: remaining time readout
            RowLayout {
                Layout.fillWidth: true
                spacing: Theming.spacingSm

                MatusIcon {
                    text: "schedule"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    font.pixelSize: Theming.iconSizeSm
                }

                Text {
                    Layout.fillWidth: true
                    text: root.timeLeftText + " of today left"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                }
            }
        }
    }

    // Bottom Rhythm card: week / month / year progress rows
    Rectangle {
        id: rhythmCard

        Layout.preferredWidth: root.columnWidth
        radius: Theming.radiusLg
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
        implicitHeight: rhythmInner.implicitHeight + Theming.panelPadding * 2

        ColumnLayout {
            id: rhythmInner

            anchors.fill: parent
            anchors.margins: Theming.panelPadding
            spacing: Theming.spacingMd

            // Card header
            RowLayout {
                Layout.fillWidth: true
                spacing: Theming.spacingSm

                MatusIcon {
                    text: "waves"
                    color: Theming.primary
                    font.pixelSize: Theming.iconSizeSm
                }

                Text {
                    text: "Rhythm"
                    color: Theming.surfaceOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    font.variableAxes: Theming.fontAxesDemiBold
                }

                Item {
                    Layout.fillWidth: true
                }
            }

            Repeater {
                model: root.rhythmRows

                delegate: ColumnLayout {
                    id: rhythmRow

                    required property int index
                    required property var modelData

                    Layout.fillWidth: true
                    spacing: Theming.spacingSm

                    // Label + percent
                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: rhythmRow.modelData.label
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmallie
                            font.variableAxes: Theming.fontAxesMedium
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        Text {
                            text: Math.round(rhythmRow.modelData.fraction * 100) + "%"
                            color: rhythmRow.modelData.color
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmallie
                            font.variableAxes: Theming.fontAxesDemiBold
                        }
                    }

                    MatusProgressIndicator {
                        Layout.fillWidth: true
                        progress: rhythmRow.modelData.fraction
                        progressColor: rhythmRow.modelData.color
                    }
                }
            }
        }
    }
}
