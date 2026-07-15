import QtQuick
import qs.Core

// BackgroundWidgets — container for all WlrLayer.Bottom background surfaces.
// Each child widget is self-contained (owns its PanelWindow(s) via Variants)
// and gated by its own MatusConfig flag.
//
// Adding a new background widget:
//   1. Create NewWidget.qml in this directory.
//   2. Add a Loader below with its config flag.
Item {
    // Cava audio frequency mountain-wave visualizer.
    Loader {
        active: MatusConfig.visualizerEnabled
        sourceComponent: CavaVisualizer {}
    }
}
