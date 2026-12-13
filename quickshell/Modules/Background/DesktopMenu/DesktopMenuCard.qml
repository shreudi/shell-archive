pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Rows
import qs.Components.Visual

// Right-click desktop menu card. Corner anchors at the cursor; the host window
// clamps it against the screen edges.
Item {
    id: root

    property bool canEditDesktop: true
    property bool closing: false
    property bool shown: false

    readonly property int _rowWidth: Math.round(256 * Theming.paddingMultiplier)
    readonly property int _cardPad: Math.round(8 * Theming.paddingMultiplier)

    signal exitFinished

    function beginEnter() {
        exitDoneTimer.stop()
        root.shown = true
        cardPop.reset()
        Qt.callLater(cardPop.start)
    }

    implicitWidth: cardBg.width
    implicitHeight: cardBg.height
    width: implicitWidth
    height: implicitHeight
    opacity: root.shown ? 1.0 : 0.0

    onClosingChanged: {
        if (root.closing) {
            root.shown = false
            exitDoneTimer.restart()
        } else {
            exitDoneTimer.stop()
        }
    }

    Behavior on opacity {
        MatusAnim {
            type: MatusAnim.FastEffects
        }
    }

    // Behaviors have no completion callback; the exit duration matches the
    // effects leg, then the window unmaps.
    Timer {
        id: exitDoneTimer

        interval: MatusMotion.durationFastEffects
        onTriggered: root.exitFinished()
    }

    // Widget-add scale entrance; grows from the cursor corner it opened at
    PopAnim {
        id: cardPop

        target: cardBg
    }

    Rectangle {
        id: cardBg

        width: menuColumn.width + 2 * root._cardPad
        height: menuColumn.height + 2 * root._cardPad
        radius: Theming.radiusLg
        color: Theming.shellSurface
        opacity: 0.0
        scale: 0.9
        transformOrigin: Item.TopLeft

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
