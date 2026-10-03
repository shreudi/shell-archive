import QtQuick
import qs.Core

// Material Symbols icon text element with variable-font axes.
// Override color, text, font.pixelSize, font.weight, Layout.* as needed.
// Use fill: 1 for filled icons (default 0 = outlined).
// matus-text-keep: icon primitive with FILL/GRAD/opsz axes — not body text, never migrate to MatusText.
Text {
    property real fill: 0
    property int grad: Theming.fontIconGrad

    renderType: Text.NativeRendering
    font.family: Theming.fontFamilyIcon
    font.hintingPreference: Font.PreferNoHinting
    font.variableAxes: ({
            "FILL": fill.toFixed(1),
            "GRAD": grad,
            "opsz": fontInfo.pixelSize,
            "wght": fontInfo.weight
        })
}
