pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services

// Edit-mode card underlay: still poster of the current wallpaper sitting
// beneath the transformed widget canvas. Sized from MatusEditMode.viewport.
Item {
    id: root

    readonly property var geometry: MatusEditMode.viewport
    readonly property real progress: MatusEditMode.progress

    // Retained poster URL: stillImageUrl briefly empties during refresh —
    // keep the last known value to avoid a flash on entry
    property string posterUrl: MatusWallpaperService.stillImageUrl !== "" ? MatusWallpaperService.stillImageUrl : root.posterUrl

    x: geometry ? MatusEditMode.currentCardX : 0
    y: geometry ? geometry.y : 0
    width: geometry ? geometry.width : 0
    height: geometry ? geometry.height : 0
    opacity: root.progress
    visible: opacity > 0.001

    Component.onCompleted: {
        var p = MatusWallpaperService.resolvedPath()
        if (p && p.length > 0)
            MatusWallpaperService.ensurePoster(p, 0)
    }

    // Drop shadow for floating canvas (matches OverviewWindow)
    RectangularShadow {
        anchors.fill: parent
        radius: Math.round(28 * Theming.radiusMultiplier)
        color: Theming.withAlpha(Theming.shadow, 0.45 * root.progress)
        blur: Math.round(30 * root.progress)
        spread: Math.round(10 * root.progress)
        visible: root.progress > 0.05
    }

    ClippingRectangle {
        anchors.fill: parent
        radius: Math.round(24 * Theming.radiusMultiplier)
        color: Theming.surface

        Image {
            id: posterImage

            anchors.fill: parent
            source: root.posterUrl
            fillMode: Image.PreserveAspectCrop
            visible: root.posterUrl !== ""
        }
    }

    // Card border ring
    Rectangle {
        anchors.fill: parent
        radius: Math.round(24 * Theming.radiusMultiplier)
        color: "transparent"
    }
}
