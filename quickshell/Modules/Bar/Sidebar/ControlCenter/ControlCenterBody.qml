pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Sidebar.ControlCenter.Components as Components
import qs.Modules.Bar.Sidebar.ControlCenter.QuickToggles

// Shared Control Center body: header, scrollable quick toggle grid, edit tray,
// and pinned bottom recording banner. Parameterized for Sidebar vs Dashboard hosts.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property bool settingsOpen: false
    property var bar: null
    property var gridConfig: (MatusConfig.sidebar && MatusConfig.sidebar.quickToggles) ? MatusConfig.sidebar.quickToggles : null
    property var defaultPages: MatusConfig.defaultSidebarPages
    property bool fillGridHeight: false
    property bool fadeOnOverflow: false
    property bool scrollableTray: false
    property real clampedHeight: -1
    property real blurProgress: 0
    property alias editMode: quickGrid.editMode
    readonly property real naturalHeight: header.implicitHeight + Theming.spacingMd + contentCol.implicitHeight

    // --- Signals ---
    signal openDialogRequested(string dialogId)
    signal dispatchAfterCloseRequested(var actionFn)
    signal closeRequested

    // Ref held while the CC content tree is alive
    MatusServiceRef {
        service: MatusNightLightService
    }

    // Main vertical stack: pinned header, scrollable grid, and optional pinned edit tray.
    // When clampedHeight >= 0, height is pinned explicitly so MultiEffect blur never resizes mid-fade.
    ColumnLayout {
        id: mainLayout

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: root.clampedHeight < 0 ? parent.bottom : undefined
        height: root.clampedHeight >= 0 ? root.clampedHeight : implicitHeight
        spacing: Theming.spacingMd

        layer.enabled: root.blurProgress > 0.001
        layer.smooth: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blurMax: 32
            blur: root.blurProgress
        }

        // Pinned header
        ControlCenterHeader {
            id: header

            Layout.fillWidth: true
            isOpen: root.isOpen
            editMode: quickGrid.editMode
            settingsOpen: root.settingsOpen
            onEditModeToggled: quickGrid.editMode = !quickGrid.editMode
            onDispatchAfterCloseRequested: fn => root.dispatchAfterCloseRequested(fn)
            onCloseRequested: root.closeRequested()
        }

        // Scrollable quick toggle grid viewport
        MatusFadeFlickable {
            id: gridScroll

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: contentCol.implicitHeight
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds
            // Gate on settled overflow only when fadeOnOverflow is enabled
            layer.enabled: root.fadeOnOverflow && (quickGrid.naturalHeight > height || recordingSpacer.visible)

            ColumnLayout {
                id: contentCol

                width: gridScroll.width
                spacing: Theming.spacingMd

                QuickToggleGrid {
                    id: quickGrid

                    Layout.fillWidth: true
                    Layout.preferredHeight: quickGrid.implicitHeight
                    config: root.gridConfig
                    defaultPages: root.defaultPages
                    minHeight: root.fillGridHeight ? gridScroll.height : 0
                    isOpen: root.isOpen
                    onOpenDialogRequested: dialogId => root.openDialogRequested(dialogId)
                    onDispatchAfterCloseRequested: fn => root.dispatchAfterCloseRequested(fn)
                }

                // Scrollable edit-mode tray (Dashboard landscape layout)
                Tray {
                    visible: root.scrollableTray && opacity > 0.01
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

        // Pinned bottom edit-mode tray (Sidebar portrait layout)
        Tray {
            visible: !root.scrollableTray && opacity > 0.01
        }
    }

    // Pinned bottom recording overlay banner container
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

    component Tray: QuickToggleTray {
        id: toggleTray

        Layout.fillWidth: true
        Layout.preferredHeight: toggleTray.implicitHeight
        clip: true
        editMode: quickGrid.editMode
        panel: quickGrid
        headerStyle: MatusConfig.sidebar.headerStyle
        onHeaderStyleSelected: style => MatusConfig.sidebar.headerStyle = style
        onDoneRequested: quickGrid.editMode = false
        opacity: quickGrid.editMode ? 1.0 : 0.0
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
