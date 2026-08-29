import QtQuick
import qs.Core
import qs.Components.Buttons

MatusIconButton {
    id: root

    // Panel entry point — declared directly on MatusIconButton (not via
    // MatusBarIconWidget) so sizing is its own static value. The always-on
    // cookie replays its spring leap on hover via MatusIconButton.
    buttonSize: Math.round(28 * Theming.paddingMultiplier)
    iconSize: Theming.iconSize
    variant: MatusIconButton.Variant.CookieAlways
    customBgColor: Theming.withAlpha(Theming.primary, 0.15)
    customHover: Theming.primary
    customIcon: Theming.primaryOn
    customRipple: Theming.primaryOn
    iconName: "settings"
    active: true
    onClicked: MatusOverlays.toggleHub()
}
