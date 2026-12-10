pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Rows

// Right-click desktop menu card. Corner anchors at the cursor; the host window
// clamps it against the screen edges.
Item {
    id: root

    property bool canEditDesktop: true
    property bool closing: false
    property bool shown: false

    readonly property int _rowWidth: Math.round(256 * Theming.paddingMultiplier)
    readonly property int _cardPad: Math.round(8 * Theming.paddingMultiplier)

    signal dismissRequested
    signal exitFinished

    function beginEnter() {
        exitDoneTimer.stop()
        if (!root.shown) {
            root.shown = true
            return
        }
        root.shown = false
        Qt.callLater(() => {
            if (!root.closing)
                root.shown = true
        })
    }

    implicitWidth: cardBg.width
    implicitHeight: cardBg.height
    width: implicitWidth
    height: implicitHeight
    opacity: root.shown ? 1.0 : 0.0
    scale: root.shown ? 1.0 : 0.94
    transformOrigin: Item.TopLeft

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

    Behavior on scale {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    // Behaviors have no completion callback; the exit duration matches the
    // slower spatial leg, then the window unmaps.
    Timer {
        id: exitDoneTimer

        interval: MatusMotion.durationFastSpatial
        onTriggered: root.exitFinished()
    }

    Rectangle {
        id: cardBg

        anchors.centerIn: parent
        width: menuColumn.width + 2 * root._cardPad
        height: menuColumn.height + 2 * root._cardPad
        radius: Theming.radiusLg
        color: Theming.shellSurface

        Column {
            id: menuColumn

            anchors.centerIn: parent
            spacing: Math.round(2 * Theming.spacingMultiplier)

            // Edit Desktop (primary screen only for v1)
            MatusConnectedRow {
                width: root._rowWidth
                visible: root.canEditDesktop
                first: true
                active: true
                color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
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
                color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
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
                color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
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
