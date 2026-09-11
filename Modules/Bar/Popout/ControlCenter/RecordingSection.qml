pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Popout.ControlCenter.Components

// Recording status section for Control Center popout.
// Displays live recording state, duration timer, and quick pause/stop controls.
Rectangle {
    id: root

    // --- Public API ---
    property real buttonHeight: Theming.rowHeight

    // --- Local State ---
    readonly property bool paused: MatusRecorderService.isPaused
    // Purposely hardcoded
    readonly property color recordRed: "#e53935"
    readonly property color recordWhite: "#ffffff"
    readonly property color recordDotOverlay: Theming.withAlpha(recordWhite, 0.2)

    width: parent.width
    height: Theming.rowHeightTall
    implicitHeight: height
    radius: height / 2
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

    // Main layout container with padding within outer rectangle
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacing
        anchors.rightMargin: Theming.spacing
        anchors.topMargin: Theming.spacingSm
        anchors.bottomMargin: Theming.spacingSm
        spacing: Theming.spacingSm

        // Inner status pill badge — adapts width dynamically based on text content
        Rectangle {
            id: statusPill

            Layout.fillHeight: true
            Layout.preferredWidth: innerRow.implicitWidth + Theming.spacing + Theming.spacingLg
            radius: height / 2
            color: root.paused ? Theming.secondaryContainer : root.recordRed

            Behavior on Layout.preferredWidth {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }

            RowLayout {
                id: innerRow

                anchors.fill: parent
                anchors.leftMargin: Theming.spacing
                anchors.rightMargin: Theming.spacingLg
                spacing: Theming.spacingSm

                // Status Icon / Recording Indicator
                Item {
                    Layout.preferredWidth: Theming.iconCircleSize
                    Layout.preferredHeight: Theming.iconCircleSize

                    Rectangle {
                        id: dotBg

                        anchors.fill: parent
                        radius: width / 2
                        color: root.paused ? Theming.withAlpha(Theming.secondaryContainerOn, 0.15) : root.recordDotOverlay

                        Behavior on color {
                            MatusColorAnim {
                                type: MatusAnim.FastEffects
                            }
                        }
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        fill: 1
                        text: root.paused ? "pause" : "fiber_manual_record"
                        color: root.paused ? Theming.secondaryContainerOn : root.recordWhite
                        font.pixelSize: root.paused ? Theming.iconSizeSm : Theming.iconSize

                        SequentialAnimation on opacity {
                            running: !root.paused
                            loops: Animation.Infinite

                            NumberAnimation {
                                to: Theming.opacityDisabled
                                duration: MatusMotion.durationLong2
                                easing.type: Easing.InOutQuad
                            }

                            NumberAnimation {
                                to: 1.0
                                duration: MatusMotion.durationLong2
                                easing.type: Easing.InOutQuad
                            }
                        }
                    }
                }

                // Status Label & Timer Column
                ColumnLayout {
                    spacing: 0

                    Text {
                        text: root.paused ? "Paused" : "Recording"
                        color: root.paused ? Theming.secondaryContainerOn : root.recordWhite
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmallie
                        font.variableAxes: Theming.fontAxesDemiBold

                        Behavior on color {
                            MatusColorAnim {
                                type: MatusAnim.FastEffects
                            }
                        }
                    }

                    Text {
                        text: MatusRecorderService.formattedElapsed
                        color: root.paused ? Theming.withAlpha(Theming.secondaryContainerOn, Theming.opacitySecondary) : root.recordWhite
                        font.family: Theming.fontFamilyMono
                        font.pixelSize: Theming.fontSizeSmall
                        font.weight: Font.DemiBold

                        Behavior on color {
                            MatusColorAnim {
                                type: MatusAnim.FastEffects
                            }
                        }
                    }
                }
            }
        }

        // Action Controls (Pause stretches, Stop is a 1:1 circle)
        QuickActionButton {
            id: pauseButton

            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            buttonHeight: root.buttonHeight
            color: !root.paused ? Theming.primaryContainer : Theming.primary
            iconColor: !root.paused ? Theming.primaryContainerOn : Theming.primaryOn
            iconName: !root.paused ? "pause" : "play_arrow"
            active: root.paused
            onClicked: MatusRecorderService.togglePause()
        }

        QuickActionButton {
            id: stopButton

            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: root.buttonHeight
            buttonHeight: root.buttonHeight
            color: root.recordRed
            iconColor: root.recordWhite
            iconName: "stop"
            onClicked: MatusRecorderService.stopRecording()
        }
    }
}
