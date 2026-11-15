pragma ComponentBehavior: Bound

import QtQuick
import qs.Services

// Wallpaper visual: resolves any wallpaper path (local still, video, or
// Wallpaper Engine item) to its skwd thumb/poster URL and self-heals via the
// daemon's ensure_thumb/ensure_poster when the file isn't generated yet.
Image {
    id: root

    property string path: ""
    property bool poster: false
    property size decodeSize: Qt.size(MatusWallpaperService.thumbDecodeSize, MatusWallpaperService.thumbDecodeSize)

    function applySource() {
        if (!root.path) {
            source = ""
            return
        }
        var u = root.poster ? MatusWallpaperService.posterUrlFor(root.path) : MatusWallpaperService.thumbUrl(root.path)
        if (source === u)
            source = ""
        source = u
    }

    asynchronous: true
    cache: false
    fillMode: Image.PreserveAspectCrop
    visible: status === Image.Ready
    sourceSize: root.decodeSize

    onPathChanged: applySource()
    Component.onCompleted: applySource()
    onStatusChanged: if (status === Image.Error) {
        if (root.poster)
            MatusWallpaperService.ensurePoster(root.path)
        else
            MatusWallpaperService.ensureThumb(root.path)
    }

    // Reload once the skwd thumb lands
    Connections {
        function onThumbReady(readyPath) {
            if (MatusWallpaperService.cleanPath(readyPath) === MatusWallpaperService.cleanPath(root.path))
                root.applySource()
        }

        target: MatusWallpaperService
    }
}
