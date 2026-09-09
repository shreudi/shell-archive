pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Services

Item {
    id: root

    LazyLoader {
        // Only load if wallpaper enabled in config and service is enabled
        activeAsync: MatusConfig.configLoaded && MatusConfig.wallpaper.enabled && MatusWallpaperService.enabled

        WallpaperContent {}
    }
}
