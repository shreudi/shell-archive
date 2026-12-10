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
    readonly property int _wellPad: Math.round(6 * Theming.paddingMultiplier)

    signal exitFinished

    function beginEnter() {
        exitDoneTimer.stop()
        root.shown = true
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

    Rectangle {
        id: cardBg

        width: menuWell.width + 2 * root._cardPad
        height: menuWell.height + 2 * root._cardPad
        radius: Theming.radiusLg
        color: Theming.shellSurface

        // Tier-2 well separating connected action rows from shellSurface
        Rectangle {
            id: menuWell

            anchors.centerIn: parent
            width: menuColumn.width + 2 * root._wellPad
            height: menuColumn.height + 2 * root._wellPad
            radius: Theming.radiusMd
            color: Theming.withAlpha(Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)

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
}
