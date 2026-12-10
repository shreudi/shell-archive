pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Modules.Background.BackgroundWidgets.Components

// Edit-mode card underlay: sharp wallpaper, clipped blueprint grid, and sweep
// band scaled in lockstep with the desktop stack and shell stage.
Item {
    id: root

    property var editTransform: ({
            scale: 1.0,
            x: 0.0,
            y: 0.0
        })
    property int gridSize: 24
    property bool gridVisible: false
    property bool centerXActive: false
    property bool centerYActive: false
    // Retained poster URL: stillImageUrl briefly empties during refresh
    property string posterUrl: MatusWallpaperService.stillImageUrl !== "" ? MatusWallpaperService.stillImageUrl : root.posterUrl

    readonly property real _safeScale: Math.max(0.1, root.scale)
    readonly property real cardCornerRadius: MatusEditMode.cardRadius * MatusEditMode.progress / root._safeScale

    x: root.editTransform.x
    y: root.editTransform.y
    width: parent ? parent.width : 0
    height: parent ? parent.height : 0
    scale: root.editTransform.scale
    transformOrigin: Item.TopLeft
    visible: MatusEditMode.presented

    Component.onCompleted: {
        var p = MatusWallpaperService.resolvedPath()
        if (p && p.length > 0)
            MatusWallpaperService.ensurePoster(p, 0)
    }

    // Floating desktop card shadow
    RectangularShadow {
        anchors.fill: parent
        radius: root.cardCornerRadius
        color: Theming.withAlpha(Theming.shadow, 0.45 * MatusEditMode.progress)
        blur: Math.round(30 * MatusEditMode.progress / root._safeScale)
        spread: Math.round(10 * MatusEditMode.progress / root._safeScale)
        visible: MatusConfig.appearance.shadowsEnabled && MatusEditMode.progress > 0.05
    }

    // Fixed-size rounded card clip (animates via scale, zero FBO reallocation)
    ClippingRectangle {
        anchors.fill: parent
        radius: root.cardCornerRadius
        color: Theming.surface

        Image {
            id: posterImage

            anchors.fill: parent
            source: root.posterUrl
            fillMode: Image.PreserveAspectCrop
            cache: true
            asynchronous: true
            sourceSize: Qt.size(Math.round(Math.max(1, width) * Screen.devicePixelRatio), Math.round(Math.max(1, height) * Screen.devicePixelRatio))
            visible: root.posterUrl !== ""
        }

        // Clipped alignment grid sweeping left-to-right across the card
        Loader {
            anchors.fill: parent
            active: root.gridVisible

            sourceComponent: WidgetGridLines {
                gridSize: root.gridSize
                centerXActive: root.centerXActive
                centerYActive: root.centerYActive
                reveal: MatusEditMode.reveal
            }
        }

        // Nebula pass-of-light sweep band clipped inside the desktop card
        Rectangle {
            id: sweepBand

            width: parent.width * MatusMotion.editRevealBand
            height: parent.height
            x: -width + MatusEditMode.reveal * (parent.width + width)
            visible: MatusEditMode.reveal > 0.001 && MatusEditMode.reveal < 0.999
            opacity: Math.min(1, Math.min(MatusEditMode.reveal, 1 - MatusEditMode.reveal) * 8)

            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0.0
                    color: "transparent"
                }

                GradientStop {
                    position: 0.55
                    color: Theming.withAlpha(Theming.primary, 0.22)
                }

                GradientStop {
                    position: 1.0
                    color: "transparent"
                }
            }
        }
    }

    // Subtle card boundary ring separating card from frosted backdrop
    Rectangle {
        anchors.fill: parent
        radius: root.cardCornerRadius
        color: "transparent"
        border.width: Math.max(1, 1.2 / root._safeScale)
        border.color: Theming.withAlpha(Theming.outline, 0.28 * MatusEditMode.progress)
        visible: MatusEditMode.progress > 0.05
    }
}
