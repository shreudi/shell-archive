pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core

Item {
    id: root

    LazyLoader {
        // Wait for config to load before evaluating wallpaperEnabled — defaults are true,
        // so without this guard a disabled wallpaper would still load on startup.
        activeAsync: MatusConfig.configLoaded && MatusConfig.wallpaperEnabled

        WallpaperContent {}
    }
}
