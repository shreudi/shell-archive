pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Sidebar.ControlCenter.Components as Components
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

    // --- Signals ---
    signal openDialogRequested(string dialogId)
    signal dispatchAfterCloseRequested(var actionFn)
    signal closeRequested

    // Ref held while the CC content tree is alive
    MatusServiceRef {
        service: MatusNightLightService
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theming.spacingMd

        // Pinned header: always keeps its own (style) height; the grid below fills what remains and follows it
        ControlCenterHeader {
            Layout.fillWidth: true
            isOpen: root.isOpen
            editMode: quickGrid.editMode
            settingsOpen: root.settingsOpen
            onEditModeToggled: quickGrid.editMode = !quickGrid.editMode
            onDispatchAfterCloseRequested: fn => root.dispatchAfterCloseRequested(fn)
            onCloseRequested: root.closeRequested()
        }

        MatusFadeFlickable {
            id: gridScroll

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: contentCol.implicitHeight
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds
            // Gate on settled overflow only: fill makes settled height max(natural, viewport), so overflow iff natural content (or the recording clearance) exceeds the viewport — transient animation heights must not toggle the fade
            layer.enabled: quickGrid.naturalHeight > height || recordingSpacer.visible

            ColumnLayout {
                id: contentCol

                width: gridScroll.width
                spacing: Theming.spacingMd

                QuickToggleGrid {
                    id: quickGrid

                    Layout.fillWidth: true
                    Layout.preferredHeight: quickGrid.implicitHeight
                    minHeight: gridScroll.height
                    isOpen: root.isOpen
                    onOpenDialogRequested: dialogId => root.openDialogRequested(dialogId)
                    onDispatchAfterCloseRequested: fn => root.dispatchAfterCloseRequested(fn)
                }

                // Bottom scroll clearance when recording banner overlay is pinned
                Item {
                    id: recordingSpacer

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
            // Animated layout height so the grid viewport (and its filled card) eases instead of snapping when the tray takes space
            Layout.preferredHeight: toggleTray.implicitHeight
            clip: true
            editMode: quickGrid.editMode
            panel: quickGrid
            headerStyle: MatusConfig.sidebar.headerStyle
            onHeaderStyleSelected: style => MatusConfig.sidebar.headerStyle = style
            onDoneRequested: quickGrid.editMode = false
            opacity: quickGrid.editMode ? 1.0 : 0.0
            visible: opacity > 0.01
            scale: quickGrid.editMode ? 1.0 : 0.96

            onOpenDialogRequested: dialogId => root.openDialogRequested(dialogId)
            onDispatchAfterCloseRequested: fn => root.dispatchAfterCloseRequested(fn)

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

            Behavior on Layout.preferredHeight {
                MatusAnim {
                    type: quickGrid.editMode ? MatusAnim.FastSpatial : MatusAnim.FastEffects
                }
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
}
