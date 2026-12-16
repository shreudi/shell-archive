pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Rows
import qs.Components.Visual

// Right-click desktop menu card. Corner anchors at the cursor; the host window
// clamps it against the screen edges.
Item {
    id: root

    property bool canEditDesktop: true
    property bool closing: false

    readonly property int _rowWidth: Math.round(256 * Theming.paddingMultiplier)
    readonly property int _cardPad: Math.round(8 * Theming.paddingMultiplier)
    readonly property real _scaleCollapsed: 0.94
    readonly property real _animationOffset: 12

    property bool _isOpen: false
    property bool _animating: false
    property real _openProgress: _isOpen ? 1 : 0

    readonly property real _animY: _animationOffset * (1 - _openProgress)
    readonly property real _scaleValue: _scaleCollapsed + (1.0 - _scaleCollapsed) * _openProgress
    readonly property real _opacityValue: _isOpen ? 1 : Math.min(1, _openProgress)

    signal exitFinished

    function beginEnter() {
        Qt.callLater(function () {
            if (root.closing)
                return
            root._isOpen = true
        })
    }

    implicitWidth: cardBg.width
    implicitHeight: cardBg.height
    width: implicitWidth
    height: implicitHeight

    onClosingChanged: {
        if (root.closing) {
            if (root._openProgress <= 0 && !root._animating)
                root.exitFinished()
            else
                root._isOpen = false
        }
    }

    on_IsOpenChanged: {
        _animating = true
        _openProgress = _isOpen ? 1 : 0
    }

    Behavior on _openProgress {
        NumberAnimation {
            duration: root._isOpen ? MatusMotion.durationDefaultEffects : MatusMotion.durationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: root._isOpen ? MatusMotion.curveDefaultEffects : MatusMotion.curveFastEffects
            onRunningChanged: {
                if (!running && root._animating) {
                    root._animating = false
                    if (!root._isOpen)
                        root.exitFinished()
                }
            }
        }
    }

    Rectangle {
        id: cardBg

        width: menuColumn.width + 2 * root._cardPad
        height: menuColumn.height + 2 * root._cardPad
        radius: Theming.radiusLg
        color: Theming.shellSurface
        opacity: root._opacityValue
        scale: root._scaleValue
        y: root._animY
        transformOrigin: Item.Center

        Column {
            id: menuColumn

            anchors.centerIn: parent
            spacing: Math.round(2 * Theming.spacingMultiplier)

            // Current wallpaper header with active palette tiles beside it
            Item {
                width: root._rowWidth
                height: Math.round(80 * Theming.paddingMultiplier)
                visible: MatusConfig.wallpaper.enabled

                Row {
                    anchors.fill: parent
                    anchors.margins: Math.round(6 * Theming.paddingMultiplier)
                    spacing: Math.round(4 * Theming.paddingMultiplier)

                    ClippingRectangle {
                        width: Math.round(112 * Theming.paddingMultiplier)
                        height: parent.height
                        radius: Theming.radiusSm
                        color: Theming.withAlpha(Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)

                        MatusWallVisual {
                            anchors.fill: parent
                            path: MatusWallpaperService.currentPath
                        }
                    }

                    // Active palette: direct theme roles, widest first
                    Rectangle {
                        width: Math.round(56 * Theming.paddingMultiplier)
                        height: parent.height
                        radius: Theming.radiusSm
                        color: Theming.primary
                    }

                    Rectangle {
                        width: Math.round(40 * Theming.paddingMultiplier)
                        height: parent.height
                        radius: Theming.radiusSm
                        color: Theming.primaryContainer
                    }

                    Rectangle {
                        width: Math.round(24 * Theming.paddingMultiplier)
                        height: parent.height
                        radius: Theming.radiusSm
                        color: Theming.secondaryContainer
                    }
                }
            }

            Item {
                width: 1
                height: Theming.spacingSm
                visible: MatusConfig.wallpaper.enabled
            }

            // Edit Desktop (primary screen only for v1)
            MatusConnectedRow {
                width: root._rowWidth
                visible: root.canEditDesktop
                first: true
                active: true
                nudgeOnHover: false
                iconName: "edit"
                title: "Edit Desktop"
                onClicked: {
                    var targetScreen = MatusEditMode.desktopMenuScreen
                    MatusEditMode.finishDesktopMenuClose()
                    MatusEditMode.openEditMode(targetScreen)
                }
            }

            // Change wallpaper
            MatusConnectedRow {
                width: root._rowWidth
                first: !root.canEditDesktop
                active: true
                nudgeOnHover: false
                iconName: "wallpaper"
                title: "Change Wallpaper"
                onClicked: {
                    MatusEditMode.finishDesktopMenuClose()
                    MatusOverlays.toggleWallpaperPicker()
                }
            }

            // Settings
            MatusConnectedRow {
                width: root._rowWidth
                last: true
                active: true
                nudgeOnHover: false
                iconName: "settings"
                title: "Settings"
                onClicked: {
                    MatusEditMode.finishDesktopMenuClose()
                    MatusOverlays.toggleHub()
                }
            }
        }
    }
}
