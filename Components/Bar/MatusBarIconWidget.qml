import qs.Components.Buttons
import qs.Core
import QtQuick

// Icon-only bar widget with bar sizing preset.
// Extends MatusIconButton with the standard bar icon dimensions.
// Naming family: MatusBarWidget (base) → MatusBarIconWidget (icon variant)
MatusIconButton {
    buttonSize: Math.round(Theming.iconCircleSize * 0.8125)
    iconSize: Theming.fontSizeNormal
}
