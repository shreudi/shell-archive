pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core

// Screen corner loader, destroy if disabled in config
Item {
    id: root

    LazyLoader {
        // Wait for config to load before evaluating screenCornerMode — mode 0 means disabled.
        activeAsync: MatusConfig.configLoaded && MatusConfig.appearance.screenCornerMode > 0

        ScreenCornersContent {}
    }
}
