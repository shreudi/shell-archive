pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core

Item {
    id: root

    LazyLoader {
        // Only load if wallpaper enabled in config
        activeAsync: MatusConfig.configLoaded && MatusConfig.wallpaperEnabled

        WallpaperContent {}
    }
}
