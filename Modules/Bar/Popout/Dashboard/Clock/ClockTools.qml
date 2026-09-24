pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Right card container for the Clock dashboard: top 4-tab bar (Pomodoro,
// Stopwatch, Timer, Alarm) and the active tool viewport.
Rectangle {
    id: root

    // --- Public API ---
    property bool isOpen: false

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

    implicitWidth: Math.round(360 * Theming.paddingMultiplier)
    implicitHeight: Math.round(380 * Theming.paddingMultiplier)
    radius: Theming.radiusLg
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
    clip: true

    ColumnLayout {
        anchors.fill: parent
        spacing: 0

        // ── Top Tab Bar ──
        Item {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(56 * Theming.paddingMultiplier)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theming.spacingSm
                anchors.rightMargin: Theming.spacingSm
                spacing: 0

                Repeater {
                    model: root.tabModel

                    delegate: Item {
                        required property int index
                        required property var modelData

                        readonly property bool isActive: root.currentTab === index
                        readonly property bool isHovered: tabMa.containsMouse

                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 2

                            MatusIcon {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.icon
                                font.pixelSize: Theming.iconSizeSm
                                color: isActive ? Theming.primary : isHovered ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)

                                Behavior on color {
                                    MatusColorAnim {
                                        type: MatusAnim.FastEffects
                                    }
                                }
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: modelData.name
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmallie
                                font.variableAxes: isActive ? Theming.fontAxesBold : Theming.fontAxesMedium
                                color: isActive ? Theming.primary : isHovered ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)

                                Behavior on color {
                                    MatusColorAnim {
                                        type: MatusAnim.FastEffects
                                    }
                                }
                            }
                        }

                        // Active bottom bar indicator
                        Rectangle {
                            anchors.bottom: parent.bottom
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: Math.round(32 * Theming.paddingMultiplier)
                            height: 3
                            radius: 1.5
                            color: Theming.primary
                            opacity: isActive ? 1 : 0

                            Behavior on opacity {
                                MatusAnim {
                                    type: MatusAnim.FastEffects
                                }
                            }
                        }

                        MouseArea {
                            id: tabMa

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.currentTab = index
                        }
                    }
                }
            }
        }

        // Thin divider
        MatusDivider {
            Layout.fillWidth: true
        }

        // ── Active Viewport ──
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
            }
        }
    }
}
