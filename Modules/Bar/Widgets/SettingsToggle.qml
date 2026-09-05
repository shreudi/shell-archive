import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Shapes

MatusIconButton {
    id: root

    buttonSize: Math.round(28 * Theming.paddingMultiplier)
    iconSize: Theming.iconSize
    restShape: MaterialShape.Shape.Cookie9Sided
    active: true // always active
    leapOnActiveHover: true
    customRipple: Theming.primaryOn
    iconName: "settings"
    onClicked: MatusOverlays.toggleHub()
}
