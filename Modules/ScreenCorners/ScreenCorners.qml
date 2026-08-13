pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core

Item {
    id: root

    LazyLoader {
        // Wait for config to load before evaluating screenCornerMode — mode 0 means disabled.
        activeAsync: MatusConfig.configLoaded && MatusConfig.screenCornerMode > 0

        ScreenCornersContent {}
    }
}
