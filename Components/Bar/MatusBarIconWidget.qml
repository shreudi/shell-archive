import QtQuick
import qs.Core
import qs.Components.Buttons

// Icon-only bar widget with bar sizing preset.
// Extends MatusIconButton with the standard bar icon dimensions.
// Naming family: MatusBarWidget (base) → MatusBarIconWidget (icon variant)
MatusIconButton {
    active: false
    buttonSize: Math.round(Theming.iconCircleSize * 0.8125)
    iconSize: Theming.fontSizeNormal
}
