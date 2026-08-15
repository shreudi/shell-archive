import QtQuick
import Quickshell
import qs.Core

// BackgroundWidgets — container for all WlrLayer.Bottom background surfaces.
Item {
    // Cava audio frequency mountain-wave visualiser.
    LazyLoader {
        // Only load if visualiser enabled in config
        activeAsync: MatusConfig.configLoaded && MatusConfig.visualizerEnabled

        CavaVisualiser {}
    }
}
