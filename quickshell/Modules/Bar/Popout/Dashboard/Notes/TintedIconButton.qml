pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons

// Notes-dashboard icon button: Icon button with override colours
MatusIconButton {
    customBgColor: active ? Theming.primary : Theming.primaryContainer
    customHover: Theming.primary
    customIcon: Theming.primaryOn
    iconColor: Theming.primaryContainerOn
    leapOnActiveHover: true
}
