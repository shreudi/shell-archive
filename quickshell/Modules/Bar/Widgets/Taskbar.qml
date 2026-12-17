pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Overlays
import qs.Modules.Bar
import qs.Modules.Drawers.Dock as Dock

Item {
    id: root

    property int orientation: 0

    readonly property bool _isVertical: root.orientation === BarGeometry.Orientation.Vertical
    readonly property bool _materialStyle: MatusConfig.bar.widgets.taskbar.style === "material"
    readonly property int _pad: Math.round(4 * Theming.paddingMultiplier)
    readonly property int _itemSpacing: Math.round(Theming.spacingXs * Theming.paddingMultiplier)
    readonly property int _containerSize: Theming.barPillHeight - Math.round(4 * Theming.paddingMultiplier)
    readonly property real _iconSize: Math.round(Theming.barPillHeight * 0.58)
    readonly property bool _edgeAtStart: MatusConfig.bar.position === "top" || MatusConfig.bar.position === "left"
    readonly property bool _previewCardHovered: MatusOverlays.taskbarPreviewPopup ? MatusOverlays.taskbarPreviewPopup.cardHovered : false

    property string _pendingUnpinAppId: ""
    property var _previewCandidate: null
    property var _previewApp: null

    function _reportPreviewHover(entry, hovered) {
        if (!MatusConfig.bar.widgets.taskbar.previewEnabled)
            return
        if (!hovered) {
            if (root._previewCandidate === entry)
                root._previewCandidate = null
            return
        }

        root._previewCandidate = entry
        if (root._previewApp !== null) {
            if (entry.appIsRunning) {
                root._previewApp = entry.appToplevel
                MatusOverlays.showTaskbarPreview(entry, entry.appToplevel)
            } else {
                root._previewApp = null
                MatusOverlays.hideTaskbarPreview()
            }
        } else if (entry.appIsRunning) {
            previewDelayTimer.restart()
        }
    }

    visible: MatusTaskbarService.apps.length > 0
    implicitWidth: visible ? (_isVertical ? Theming.barPillHeight : itemsGrid.implicitWidth + _pad * 2) : 0
    implicitHeight: visible ? (_isVertical ? itemsGrid.implicitHeight + _pad * 2 : Theming.barPillHeight) : 0
    width: implicitWidth
    height: implicitHeight

    Component.onDestruction: {
        if (root._previewApp !== null)
            MatusOverlays.hideTaskbarPreview()
    }

    Connections {
        function onPreviewEnabledChanged() {
            if (!MatusConfig.bar.widgets.taskbar.previewEnabled) {
                root._previewCandidate = null
                root._previewApp = null
                MatusOverlays.hideTaskbarPreview()
            }
        }

        target: MatusConfig.bar.widgets.taskbar
    }

    // Open preview after a 600ms dwell on a running app icon
    Timer {
        id: previewDelayTimer

        interval: 600
        running: root._previewCandidate !== null && root._previewCandidate.appIsRunning && root._previewApp === null
        onTriggered: {
            if (root._previewCandidate && root._previewCandidate.appIsRunning) {
                root._previewApp = root._previewCandidate.appToplevel
                MatusOverlays.showTaskbarPreview(root._previewCandidate, root._previewCandidate.appToplevel)
            }
        }
    }

    // Close preview 150ms after leaving both the icon and the preview card
    Timer {
        id: previewHideTimer

        interval: 150
        running: root._previewApp !== null && root._previewCandidate === null && !root._previewCardHovered
        onTriggered: {
            root._previewApp = null
            MatusOverlays.hideTaskbarPreview()
        }
    }

    // Taskbar app strip
    GridLayout {
        id: itemsGrid

        anchors.centerIn: parent
        columns: root._isVertical ? 1 : -1
        rows: root._isVertical ? -1 : 1
        columnSpacing: root._itemSpacing
        rowSpacing: root._itemSpacing

        Repeater {
            model: MatusTaskbarService.apps

            delegate: Dock.DockContent {
                id: appEntry

                required property var modelData

                Layout.alignment: Qt.AlignCenter
                appToplevel: modelData
                orientation: root.orientation
                edgeAtStart: root._edgeAtStart
                edgeOffset: 0
                iconSize: root._iconSize
                materialStyle: root._materialStyle
                containerSize: root._containerSize
                iconStyle: MatusConfig.bar.widgets.taskbar.iconStyle
                iconTint: 90
                iconSaturation: MatusConfig.bar.widgets.taskbar.iconStyle === 2 ? -100 : 0
                iconContrast: MatusConfig.bar.widgets.taskbar.iconStyle === 2 ? 25 : 0
                iconBrightness: MatusConfig.bar.widgets.taskbar.iconStyle === 2 ? -25 : 15
                dotSize: Math.max(2, Math.round(3 * Theming.paddingMultiplier))
                activeDotOpacity: 0.75
                inactiveDotOpacity: 0.25
                separatorThickness: Math.round(6 * Theming.paddingMultiplier)

                Component.onDestruction: {
                    if (root._previewCandidate === appEntry)
                        root._previewCandidate = null
                    if (root._previewApp === appEntry.appToplevel) {
                        root._previewApp = null
                        MatusOverlays.hideTaskbarPreview()
                    }
                }

                onUnpinRequested: function (appId) {
                    root._pendingUnpinAppId = appId
                    unpinPopup.show("Unpin App", "", "Are you sure you want to remove this app from the taskbar?", "Unpin")
                }

                onPreviewHoverChanged: function (hovered) {
                    root._reportPreviewHover(appEntry, hovered)
                }
            }
        }
    }

    // Confirm popup for unpinning
    MatusConfirmPopup {
        id: unpinPopup

        bar: ({
                "screen": MatusOverlays.barContent?.screen ?? null
            })
        confirmColor: Theming.error
        confirmTextColor: Theming.errorOn
        onConfirmed: {
            if (root._pendingUnpinAppId !== "")
                MatusTaskbarService.togglePin(root._pendingUnpinAppId)
        }
    }
}
