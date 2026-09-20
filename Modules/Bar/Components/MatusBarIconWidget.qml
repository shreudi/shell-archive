import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Shapes

// Icon-only bar widget with bar sizing preset.
// Extends MatusIconButton with the standard bar icon dimensions.
// Chrome split: pills/none modes show the standalone cookie; segmented mode
// goes flat so the group pill paints the slot and the icon rides it.
MatusIconButton {
    id: root

    // --- Mode State ---
    readonly property bool grouped: MatusConfig.bar.groupStyle === "segmented"
    readonly property bool ungrouped: MatusConfig.bar.groupStyle === "none"
    readonly property int padH: MatusConfig.bar.groupStyle === "none" ? Math.round(Theming.spacingSm * Theming.paddingMultiplier) : 0
    readonly property bool selfChrome: true

    // size is slightly smaller when ungrouped
    buttonSize: root.ungrouped ? Math.round(Theming.iconCircleSize * 0.82) : Math.round(Theming.iconCircleSize * 0.88)
    iconSize: Theming.fontSizeNormal
    restShape: MaterialShape.Shape.Cookie9Sided
    morphShape: MaterialShape.Shape.Cookie9Sided

    // in segmented mode no background cookie drawn
    flat: root.grouped
    customBgColor: Theming.withAlpha(Theming.primary, 0.15)
    customHover: Theming.primary
    customIcon: Theming.primaryOn
    customRipple: Theming.primaryOn
    width: buttonSize + root.padH * 2
    implicitWidth: width
    height: root.grouped ? Theming.barPillHeight : buttonSize
}
