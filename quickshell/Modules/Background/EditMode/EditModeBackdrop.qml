pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Services

Item {
    id: root

    property string posterUrl: MatusWallpaperService.stillImageUrl !== "" ? MatusWallpaperService.stillImageUrl : root.posterUrl

    readonly property size _backdropSize: Qt.size(Math.max(1, Math.round(width / 5)), Math.max(1, Math.round(height / 5)))

    opacity: Math.min(1.0, MatusEditMode.progress * 1.4)
    visible: MatusEditMode.presented

    Component.onCompleted: {
        var p = MatusWallpaperService.resolvedPath()
        if (p && p.length > 0)
            MatusWallpaperService.ensurePoster(p, 0)
    }

    // Solid fallback behind the blurred wallpaper
    Rectangle {
        anchors.fill: parent
        color: Theming.surface
    }

    // Low-res wallpaper decode sampled once for fullscreen frosted backdrop
    Image {
        id: backdropImage

        anchors.fill: parent
        source: root.posterUrl
        fillMode: Image.PreserveAspectCrop
        cache: true
        asynchronous: true
        sourceSize: root._backdropSize
        visible: false
    }

    ShaderEffectSource {
        id: backdropSource

        anchors.fill: parent
        sourceItem: backdropImage
        textureSize: root._backdropSize
        live: true
        smooth: true
        visible: false
    }

    MultiEffect {
        anchors.fill: parent
        source: backdropSource
        autoPaddingEnabled: true
        blurEnabled: true
        blurMax: 48
        blur: 1.0
        visible: root.posterUrl !== "" && backdropImage.status === Image.Ready
    }

    // Subtle dim scrim separating the desktop sandbox card from the backdrop
    Rectangle {
        anchors.fill: parent
        color: Theming.withAlpha(Theming.surfaceContainerLowest, 0.32)
    }
}
