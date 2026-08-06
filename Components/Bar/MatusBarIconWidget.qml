import QtQuick
import qs.Core
import qs.Components.Buttons

// Icon-only bar widget with bar sizing preset.
// Extends MatusIconButton with the standard bar icon dimensions.
MatusIconButton {
    buttonSize: Math.round(Theming.iconCircleSize * 0.82)
    iconSize: Theming.fontSizeNormal
    variant: MatusIconButton.Variant.CookieAlways
    customBgColor: Theming.withAlpha(Theming.primary, 0.15)
    customHover: Theming.primary
    customIcon: Theming.primaryOn
    customRipple: Theming.primaryOn
}
