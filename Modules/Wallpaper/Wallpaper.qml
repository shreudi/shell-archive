pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Overlays

Item {
    id: root

    MatusDestroyableLoader {
        active: MatusConfig.wallpaperEnabled
        asynchronous: true
        sourceComponent: WallpaperContent {}
    }
}
