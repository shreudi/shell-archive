pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Rows

// Standardized percentage scale slider row for desktop background widget subpages.
MatusSliderRow {
    id: root

    // --- Public API ---
    property real scaleValue: 1.0

    signal scaleCommitted(real newScale)

    // --- Bindings ---
    iconName: "photo_size_select_large"
    title: "Widget scale"
    subtitle: "Scale size on desktop canvas"
    value: Math.round(root.scaleValue * 100)
    minValue: 50
    maxValue: 200
    unit: "%"
    defaultValue: 100

    onSliderValueChanged: function (newValue) {
        root.scaleCommitted(newValue / 100.0)
    }

    onResetClicked: {
        root.scaleCommitted(1.0)
    }
}
