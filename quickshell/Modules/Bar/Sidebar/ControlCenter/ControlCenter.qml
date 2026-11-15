pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Sidebar.ControlCenter.Components as Components
import qs.Modules.Bar.Sidebar.ControlCenter.Dialogs as Dialogs
import qs.Modules.Bar.Sidebar.ControlCenter.QuickToggles

// Control Center view in the sidebar: header, scrolling single-panel quick toggle grid,
// bottom tray for editing toggles, edit mode control hint pill, and encapsulated detail sheets.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property bool settingsOpen: false
    property var bar: null
    property alias editMode: quickGrid.editMode
    property string activeDialog: ""

    // --- Signals ---
    signal settingsRequested
    signal lockRequested
    signal powerRequested
    signal closeRequested
    signal snipRequested
    signal recordRequested
    signal colorPickerRequested

    // Ref held while the CC content tree is alive
    MatusServiceRef {
        service: MatusNightLightService
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theming.spacingMd

        ControlCenterHeader {
            Layout.fillWidth: true
            isOpen: root.isOpen
            editMode: quickGrid.editMode
            settingsOpen: root.settingsOpen
            onEditModeToggled: quickGrid.editMode = !quickGrid.editMode
            onSettingsRequested: root.settingsRequested()
            onLockRequested: root.lockRequested()
            onPowerRequested: root.powerRequested()
            onCloseRequested: root.closeRequested()
        }

        Flickable {
            id: gridScroll

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: contentCol.implicitHeight
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds
            clip: true
            layer.enabled: true
            layer.effect: MatusFadeEffect {
                view: gridScroll
            }

            ColumnLayout {
                id: contentCol

                width: gridScroll.width
                spacing: Theming.spacingMd

                QuickToggleGrid {
                    id: quickGrid

                    Layout.fillWidth: true
                    Layout.preferredHeight: quickGrid.implicitHeight
                    isOpen: root.isOpen
                    onOpenWifiDialog: root.activeDialog = "wifi"
                    onOpenBluetoothDialog: root.activeDialog = "bluetooth"
                    onOpenAudioOutputDialog: root.activeDialog = "audioOutput"
                    onOpenAudioInputDialog: root.activeDialog = "audioInput"
                    onSnipRequested: root.snipRequested()
                    onRecordRequested: root.recordRequested()
                    onColorPickerRequested: root.colorPickerRequested()
                }

                // Bottom scroll clearance when recording banner overlay is pinned
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: MatusRecorderService.isRecording ? Math.round(60 * Theming.paddingMultiplier) : 0
                    visible: MatusRecorderService.isRecording

                    Behavior on Layout.preferredHeight {
                        MatusAnim {
                            type: MatusAnim.FastSpatial
                        }
                    }
                }
            }
        }

        QuickToggleTray {
            id: toggleTray

            Layout.fillWidth: true
            editMode: quickGrid.editMode
            panel: quickGrid
            opacity: quickGrid.editMode ? 1.0 : 0.0
            visible: opacity > 0.01
            scale: quickGrid.editMode ? 1.0 : 0.96

            onOpenWifiDialog: root.activeDialog = "wifi"
            onOpenBluetoothDialog: root.activeDialog = "bluetooth"
            onOpenAudioOutputDialog: root.activeDialog = "audioOutput"
            onOpenAudioInputDialog: root.activeDialog = "audioInput"
            onSnipRequested: root.snipRequested()
            onRecordRequested: root.recordRequested()
            onColorPickerRequested: root.colorPickerRequested()

            transform: Translate {
                y: quickGrid.editMode ? 0 : Math.round(16 * Theming.spacingMultiplier)

                Behavior on y {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            Behavior on scale {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }
        }

        // Pinned bottom recording overlay banner container (surfaceContainerLow, floats over the grid)
        Rectangle {
            id: recordingContainer

            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: recordingBanner.implicitHeight + Theming.spacingSm * 2
            radius: Theming.radiusLg
            color: Theming.surfaceContainerLow
            z: 20

            opacity: MatusRecorderService.isRecording ? 1.0 : 0.0
            visible: opacity > 0.01

            transform: Translate {
                y: MatusRecorderService.isRecording ? 0 : Math.round(24 * Theming.spacingMultiplier)

                Behavior on y {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            Components.RecordingSection {
                id: recordingBanner

                anchors.fill: parent
                anchors.margins: Theming.spacingSm
            }
        }

        // Modal In-View Detail Dialog Overlay
        Dialogs.DialogHost {
            id: dialogHost

            activeDialog: root.activeDialog
            bar: root.bar
            onCloseRequested: root.activeDialog = ""
        }
    }
}
