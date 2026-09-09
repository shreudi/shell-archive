import QtQuick
import Quickshell
import qs.Core
import qs.Services

// BackgroundWidgets — container for all WlrLayer.Bottom background surfaces.
Item {
    // Background visualiser for the bottom layer.
    LazyLoader {
        // Only load if visualiser enabled in config and Cava service is enabled
        activeAsync: MatusConfig.configLoaded && MatusConfig.visualiser.enabled && MatusCavaService.enabled

        BackgroundVisualiser {}
    }
}
