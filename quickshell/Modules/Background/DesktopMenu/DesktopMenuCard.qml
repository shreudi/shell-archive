pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons

// Right-click desktop menu card. Corner anchors at the cursor; the host window
// clamps it against the screen edges.
Item {
    id: root

    property bool closing: false
    property bool shown: false

    signal dismissRequested
    signal exitFinished

    function beginEnter() {
        root.shown = false
        root.shown = true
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
        width: menuColumn.width + 2 * Math.round(8 * Theming.paddingMultiplier)
        height: menuColumn.height + 2 * Math.round(8 * Theming.paddingMultiplier)
        radius: Theming.radiusLg
        color: Theming.shellSurface

        Column {
            id: menuColumn

            anchors.centerIn: parent
            spacing: Math.round(4 * Theming.spacingMultiplier)

            // Edit Desktop
            MatusButton {
                width: Math.round(220 * Theming.paddingMultiplier)
                iconName: "edit"
                text: "Edit Desktop"
                textAlignment: Text.AlignLeft
                size: MatusButton.Size.M
                nudgeOnHover: false
                onClicked: {
                    MatusEditMode.openEditMode(MatusEditMode.desktopMenuScreen)
                    root.dismissRequested()
                }
            }

            // Change wallpaper
            MatusButton {
                width: Math.round(220 * Theming.paddingMultiplier)
                iconName: "wallpaper"
                text: "Change Wallpaper"
                textAlignment: Text.AlignLeft
                size: MatusButton.Size.M
                nudgeOnHover: false
                onClicked: {
                    MatusOverlays.toggleWallpaperPicker()
                    root.dismissRequested()
                }
            }

            // Settings
            MatusButton {
                width: Math.round(220 * Theming.paddingMultiplier)
                iconName: "settings"
                text: "Settings"
                textAlignment: Text.AlignLeft
                size: MatusButton.Size.M
                nudgeOnHover: false
                onClicked: {
                    MatusOverlays.toggleHub()
                    root.dismissRequested()
                }
            }
        }
    }
}
