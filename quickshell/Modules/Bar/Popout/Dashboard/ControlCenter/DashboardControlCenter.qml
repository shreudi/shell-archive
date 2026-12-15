pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Sidebar.ControlCenter
import qs.Modules.Bar.Sidebar.Dialogs as Dialogs
import qs.Modules.Bar.Sidebar.ControlCenter.Components as Components
import qs.Modules.Bar.Sidebar.ControlCenter.QuickToggles

Item {
    id: root

    property bool isOpen: false
    property bool settingsOpen: false
    property var bar: null
    property real maxHeight: 0
    property alias editMode: quickGrid.editMode

    property string _activeDialog: ""
    readonly property real _naturalHeight: header.implicitHeight + Theming.spacingMd + contentCol.implicitHeight
    readonly property real _clampedNaturalHeight: root.maxHeight > 0 ? Math.min(root._naturalHeight, root.maxHeight) : root._naturalHeight
    readonly property real _dialogMinHeight: root._activeDialog !== "" ? Math.round(420 * Theming.paddingMultiplier) : 0
    readonly property real _targetHeight: Math.max(root._naturalHeight, root._dialogMinHeight)

    signal closeRequested
    signal dispatchAfterCloseRequested(var actionFn)

    function openDialog(dialogId: string): void {
        root._activeDialog = dialogId
    }

    function closeDialog(): void {
        root._activeDialog = ""
    }

    function resetSession(): void {
        quickGrid.editMode = false
        root._activeDialog = ""
    }

    implicitWidth: Math.round(720 * Theming.paddingMultiplier)
    implicitHeight: root.maxHeight > 0 ? Math.min(root._targetHeight, root.maxHeight) : root._targetHeight

    Keys.onEscapePressed: event => {
        if (dialogHost.isOpen) {
            root.closeDialog()
            event.accepted = true
            return
        }
        if (quickGrid.editMode) {
            quickGrid.editMode = false
            event.accepted = true
        }
    }

    MatusServiceRef {
        service: MatusNightLightService
    }

    // Main landscape stack: pinned header + scrollable grid & edit tray.
    // Sized to _clampedNaturalHeight instead of anchors.fill so opening a dialog
    // never resizes mainLayout while its MultiEffect blur layer is active.
    ColumnLayout {
        id: mainLayout

        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        height: root._clampedNaturalHeight
        spacing: Theming.spacingMd

        layer.enabled: dialogHost.openProgress > 0.001
        layer.smooth: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blurMax: 32
            blur: dialogHost.openProgress
        }

        // Pinned header spanning the landscape width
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

        // Scrollable viewport for the 8-column quick toggle grid and edit-mode tray
        MatusFadeFlickable {
            id: gridScroll

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: contentCol.implicitHeight
            flickableDirection: Flickable.VerticalFlick
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: contentCol

                width: gridScroll.width
                spacing: Theming.spacingMd

                QuickToggleGrid {
                    id: quickGrid

                    Layout.fillWidth: true
                    Layout.preferredHeight: quickGrid.implicitHeight
                    config: MatusConfig.bar.dashboard.quickToggles
                    defaultPages: MatusConfig.defaultDashboardPages
                    isOpen: root.isOpen
                    onOpenDialogRequested: dialogId => root.openDialog(dialogId)
                    onDispatchAfterCloseRequested: fn => root.dispatchAfterCloseRequested(fn)
                }

                QuickToggleTray {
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
                    visible: opacity > 0.01
                    scale: quickGrid.editMode ? 1.0 : 0.96

                    onOpenDialogRequested: dialogId => root.openDialog(dialogId)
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

    // Inline detail dialog host for Wi-Fi, Bluetooth, and Audio device selection
    Dialogs.SidebarDialogHost {
        id: dialogHost

        anchors.fill: parent
        activeDialog: root._activeDialog
        effectiveMode: "float"
        bar: root.bar
        cardWidth: Math.min(Math.round(width * 0.88), Math.round(540 * Theming.paddingMultiplier))
        cardHeight: Math.min(Math.round(height * 0.88), Math.round(440 * Theming.paddingMultiplier))
        onCloseRequested: root.closeDialog()
    }
}
