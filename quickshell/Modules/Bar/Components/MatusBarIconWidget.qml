import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Modules.Bar

// Icon-only bar widget with bar sizing preset.
// Extends MatusIconButton with the standard bar icon dimensions.
// Chrome split: pills/none modes show the standalone cookie (or circle in simple mode);
// segmented mode goes flat so the group pill paints the slot and the icon rides it.
// In simple mode with groupStyle "none", the circle background is rendered invisible.
MatusIconButton {
    id: root

    // --- Mode State ---
    // Slot grouping mode — defaults to the master bar.groupStyle; MatusBarSection
    // rebinds it to the per-section resolved style on load.
    property string groupStyle: MatusConfig.bar.groupStyle
    readonly property bool grouped: groupStyle === "segmented"
    readonly property bool ungrouped: groupStyle === "none"
    property string widgetId: ""
    readonly property bool isSimple: root.widgetId === "" ? MatusConfig.bar.iconStyle === "simple" : MatusConfig.iconWidgetStyle(root.widgetId) === "simple"
    readonly property int padH: (groupStyle === "none" && !isSimple) ? Math.round(4 * Theming.paddingMultiplier) : 0
    readonly property bool selfChrome: true
    property real slotStartRadius: orientation === BarGeometry.Orientation.Vertical ? width / 2 : height / 2
    property real slotEndRadius: orientation === BarGeometry.Orientation.Vertical ? width / 2 : height / 2
    property int orientation: 0
    readonly property bool vertical: orientation === BarGeometry.Orientation.Vertical

    active: true
    buttonSize: Math.round(MatusConfig.bar.iconButtonSize * Theming.paddingMultiplier)
    iconSize: Theming.iconSize
    restShape: root.isSimple ? MaterialShape.Shape.Circle : MaterialShape.Shape.Cookie9Sided
    morphShape: root.isSimple ? MaterialShape.Shape.Circle : MaterialShape.Shape.Cookie9Sided
    engage: root.isSimple ? MatusIconButton.Engage.Morph : MatusIconButton.Engage.Leap
    leapOnActiveHover: !root.isSimple

    // In segmented mode, or simple style with none grouping, no background shape is drawn
    flat: root.grouped || (root.isSimple && root.ungrouped)
    topLeftRadius: root.slotStartRadius
    bottomLeftRadius: root.orientation === BarGeometry.Orientation.Vertical ? root.slotEndRadius : root.slotStartRadius
    topRightRadius: root.orientation === BarGeometry.Orientation.Vertical ? root.slotStartRadius : root.slotEndRadius
    bottomRightRadius: root.slotEndRadius
    bgColor: root.active ? Theming.primary : Theming.withAlpha(Theming.primary, 0.15)
    hoverColor: Theming.primary
    rippleColor: root.flat ? Theming.primary : (root.active ? Theming.primaryOn : Theming.primary)
    width: root.orientation === BarGeometry.Orientation.Vertical ? (root.grouped ? Theming.barPillHeight : buttonSize) : (buttonSize + root.padH * 2)
    implicitWidth: width
    height: root.orientation === BarGeometry.Orientation.Vertical ? (buttonSize + root.padH * 2) : (root.grouped ? Theming.barPillHeight : buttonSize)
    implicitHeight: height
}
