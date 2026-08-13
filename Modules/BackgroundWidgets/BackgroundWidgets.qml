import QtQuick
import Quickshell
import qs.Core

// BackgroundWidgets — container for all WlrLayer.Bottom background surfaces.
// Each child widget is self-contained (owns its PanelWindow(s) via Variants)
// and gated by its own MatusConfig flag.
//
// Adding a new background widget:
//   1. Create NewWidget.qml in this directory.
//   2. Add a LazyLoader below with its config flag.
Item {
    // Cava audio frequency mountain-wave visualizer.
    LazyLoader {
        // Wait for config to load before evaluating visualizerEnabled — defaults are true,
        // so without this guard a disabled visualizer would still load on startup.
        activeAsync: MatusConfig.configLoaded && MatusConfig.visualizerEnabled

        CavaVisualizer {}
    }
}
