import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Shapes

// Icon-only bar widget with bar sizing preset.
// Extends MatusIconButton with the standard bar icon dimensions.
// Chrome split: pills/none modes show the standalone cookie; grouped mode
// goes flat so the group pill paints the slot and the icon rides it.
MatusIconButton {
    id: root

    // --- Mode State ---
    readonly property bool grouped: MatusConfig.bar.groupStyle === "grouped"
    // Duck-typed by MatusBarSection: the group paints this slot's chrome in
    // grouped mode only — pills/none keep the standalone cookie.
    readonly property bool selfChrome: true

    buttonSize: Math.round(Theming.iconCircleSize * 0.82)
    iconSize: Theming.fontSizeNormal
    restShape: MaterialShape.Shape.Cookie9Sided
    morphShape: MaterialShape.Shape.Cookie9Sided
    flat: root.grouped
    customBgColor: Theming.withAlpha(Theming.primary, 0.15)
    customHover: Theming.primary
    customIcon: Theming.primaryOn
    customRipple: Theming.primaryOn
    // Uniform slot height in grouped mode; standalone cookie sizing otherwise
    height: root.grouped ? Theming.barPillHeight : buttonSize
}
