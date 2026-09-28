pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons

// Notes-dashboard icon button: primaryContainer rest tile with a
// primaryContainerOn glyph, hovering to the full primary tile
MatusIconButton {
    customBgColor: Theming.primaryContainer
    customHover: Theming.primary
    customIcon: Theming.primaryOn
    customRipple: Theming.primaryOn
    iconColor: Theming.primaryContainerOn
}
