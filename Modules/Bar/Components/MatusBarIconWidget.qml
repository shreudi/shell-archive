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
    // Slot grouping mode — defaults to the master bar.groupStyle; MatusBarSection
    // rebinds it to the per-section resolved style on load.
    property string groupStyle: MatusConfig.bar.groupStyle
    readonly property bool grouped: groupStyle === "segmented"
    readonly property bool ungrouped: groupStyle === "none"
    readonly property int padH: groupStyle === "none" ? Math.round(4 * Theming.paddingMultiplier) : 0
    readonly property bool selfChrome: true
    property real slotStartRadius: height / 2
    property real slotEndRadius: height / 2

    buttonSize: Math.round(MatusConfig.bar.iconButtonSize * Theming.paddingMultiplier)
    iconSize: Theming.fontSizeNormal
    restShape: MaterialShape.Shape.Cookie9Sided
    morphShape: MaterialShape.Shape.Cookie9Sided

    // in segmented mode no background cookie drawn
    flat: root.grouped
    topLeftRadius: root.slotStartRadius
    bottomLeftRadius: root.slotStartRadius
    topRightRadius: root.slotEndRadius
    bottomRightRadius: root.slotEndRadius
    customBgColor: root.active ? Theming.primary : Theming.withAlpha(Theming.primary, 0.15)
    customHover: Theming.primary
    customIcon: Theming.primaryOn
    customRipple: Theming.primaryOn
    width: buttonSize + root.padH * 2
    implicitWidth: width
    height: root.grouped ? Theming.barPillHeight : buttonSize
    implicitHeight: height
}
