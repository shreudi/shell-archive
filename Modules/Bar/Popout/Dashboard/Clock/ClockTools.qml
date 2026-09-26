pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Tool suite card for the Clock dashboard: primary container chrome with a
// sliding primary pill tab bar (Pomodoro, Stopwatch, Timer, Alarm) on top and
// an inset surface "screen" panel hosting the active tool viewport.
Rectangle {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property var bar: null

    // --- Local State ---
    property int currentTab: 0

    readonly property var tabModel: [
        {
            "icon": "av_timer",
            "name": "Pomodoro"
        },
        {
            "icon": "timer",
            "name": "Stopwatch"
        },
        {
            "icon": "hourglass_bottom",
            "name": "Timer"
        },
        {
            "icon": "access_alarms",
            "name": "Alarm"
        }
    ]

    // --- Layout & Geometry ---
    readonly property int tabWidth: tabStrip.width / root.tabModel.length
    readonly property int pillInset: Math.round(4 * Theming.paddingMultiplier)

    implicitWidth: Math.round(430 * Theming.paddingMultiplier)
    implicitHeight: Math.round(400 * Theming.paddingMultiplier)
    radius: Theming.radiusLg
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
    clip: true

    ColumnLayout {
        anchors.fill: parent
        spacing: Theming.spacingSm

        // ── Tab strip: sliding primary pill over primary container chrome ──
        Item {
            id: tabStrip

            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(52 * Theming.paddingMultiplier)

            transform: Translate {
                id: stripSlide
            }

            RevealAnim {
                target: tabStrip
                trigger: root.isOpen
                slide: stripSlide
                vertical: true
                offset: -Math.round(32 * Theming.paddingMultiplier)
            }

            // Sliding active-tab pill (spring overshoot in expressive mode)
            Rectangle {
                id: pill

                width: root.tabWidth - root.pillInset * 2
                height: parent.height - root.pillInset * 2
                x: root.currentTab * root.tabWidth + root.pillInset
                y: root.pillInset
                radius: height / 2
                color: Theming.primary

                RevealAnim {
                    target: pill
                    trigger: root.isOpen
                    fromScale: 0.6
                    delayBase: 100
                }

                Behavior on x {
                    NumberAnimation {
                        duration: MatusMotion.durationDefaultSpatial
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveDefaultSpatial
                    }
                }
            }

            RowLayout {
                anchors.fill: parent
                spacing: 0
                z: 1

                Repeater {
                    model: root.tabModel

                    delegate: Item {
                        id: tab

                        required property int index
                        required property var modelData

                        readonly property bool isActive: root.currentTab === index
                        readonly property bool isHovered: tabMa.containsMouse

                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: Theming.spacingXs

                            MatusIcon {
                                Layout.alignment: Qt.AlignHCenter
                                text: tab.modelData.icon
                                font.pixelSize: Theming.iconSizeSm
                                color: tab.isActive ? Theming.primaryOn : tab.isHovered ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)

                                Behavior on color {
                                    MatusColorAnim {
                                        type: MatusAnim.FastEffects
                                    }
                                }
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: tab.modelData.name
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmaller
                                font.variableAxes: tab.isActive ? Theming.fontAxesBold : Theming.fontAxesMedium
                                color: tab.isActive ? Theming.primaryOn : tab.isHovered ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)

                                Behavior on color {
                                    MatusColorAnim {
                                        type: MatusAnim.FastEffects
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: tabMa

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.currentTab = tab.index
                        }

                        RevealAnim {
                            target: tab
                            trigger: root.isOpen
                            delayBase: 60 + tab.index * 40
                        }
                    }
                }
            }
        }

        // ── Active viewport: tools fill the card edge-to-edge ──
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            PomodoroTab {
                anchors.fill: parent
                isOpen: root.isOpen && root.currentTab === 0
                visible: root.currentTab === 0
            }

            StopwatchTab {
                anchors.fill: parent
                isOpen: root.isOpen && root.currentTab === 1
                visible: root.currentTab === 1
            }

            TimerTab {
                anchors.fill: parent
                isOpen: root.isOpen && root.currentTab === 2
                visible: root.currentTab === 2
            }

            AlarmTab {
                anchors.fill: parent
                isOpen: root.isOpen && root.currentTab === 3
                visible: root.currentTab === 3
                bar: root.bar
            }
        }
    }
}
