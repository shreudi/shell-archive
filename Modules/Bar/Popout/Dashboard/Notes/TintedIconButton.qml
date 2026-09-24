pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons

// Notes-dashboard icon button: primaryContainer rest tile with a
// primaryContainerOn glyph, hovering to the full primary tile — the same
// tinted read as the bar's icon widgets (ColorPicker et al).
MatusIconButton {
    customBgColor: Theming.withAlpha(Theming.primaryContainer, MatusConfig.appearance.layerTransparency)
    customHover: Theming.primary
    customIcon: Theming.primaryOn
    customRipple: Theming.primaryOn
    iconColor: Theming.primaryContainerOn
}
