import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual

Item {
    id: root

    // --- Look (mirrors OsIcon) ---
    readonly property int iconSize: Theming.iconSizeLg

    readonly property bool materialLook: MatusConfig.bar.widgets.powerMenu.style === "material"
    readonly property bool selfChrome: root.materialLook

    // Same content breathing room the old base shell provided
    readonly property int padH: Math.round(4 * Theming.paddingMultiplier)
    // Slot grouping mode — defaults to the master bar.groupStyle; MatusBarSection
    // rebinds it to the per-section resolved style on load.
    property string groupStyle: MatusConfig.bar.groupStyle
    property bool vertical: false
    // Segmented seam corners — MatusBarSection injects group radii into these
    property real slotStartRadius: width / 2
    property real slotEndRadius: width / 2

    implicitWidth: materialView.visible ? materialView.width : simpleView.implicitWidth
    implicitHeight: materialView.visible ? materialView.height : simpleView.implicitHeight
    width: implicitWidth
    height: implicitHeight

    // Simple look: bare glyph on the group slot, slot ripple on press.
    MouseArea {
        id: simpleView

        readonly property int padH: root.padH
        readonly property bool isPillMode: root.groupStyle === "pills"

        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        enabled: visible
        visible: !root.materialLook
        implicitWidth: isPillMode ? Theming.barPillHeight : root.iconSize + padH * 2
        implicitHeight: Theming.barPillHeight
        width: implicitWidth
        height: implicitHeight

        onPressed: function (mouse) {
            ripple.triggerRipple(mouse.x, mouse.y)
        }
        onClicked: MatusOverlays.togglePowerMenu()

        MatusSlotRipple {
            id: ripple

            anchors.fill: parent
            vertical: root.vertical
            slotStartRadius: root.slotStartRadius
            slotEndRadius: root.slotEndRadius
        }

        MatusIcon {
            anchors.centerIn: parent
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: "power_settings_new"
            color: Theming.primary
            font.pixelSize: root.iconSize
        }
    }

    // Material look: circle chip with a smaller cookie button riding it; the
    // glyph is knocked out in the chip color.
    Item {
        id: materialView

        readonly property bool grouped: root.groupStyle === "segmented"
        readonly property int padH: root.groupStyle === "none" ? Math.round(4 * Theming.paddingMultiplier) : 0
        readonly property int chipSize: Math.round(MatusConfig.bar.iconButtonSize * Theming.paddingMultiplier)
        // Knockout glyph color: the chip color on the cookie; plain primary when
        // flat on a segmented group pill.
        readonly property color iconTint: Theming.primary

        visible: root.materialLook
        enabled: visible
        width: chipSize + padH * 2
        height: grouped ? Theming.barPillHeight : chipSize

        // Circle chip
        Rectangle {
            anchors.centerIn: parent
            width: parent.chipSize
            height: width
            radius: width / 2
            visible: !parent.grouped
            color: Theming.primary
        }

        // Cookie button riding the chip
        MatusIconButton {
            id: cookieButton

            anchors.centerIn: parent
            iconName: ""
            buttonSize: Math.round(materialView.chipSize * 0.68)
            iconSize: Theming.fontSizeNormal
            restShape: MaterialShape.Shape.Cookie9Sided
            morphShape: MaterialShape.Shape.Clover4Leaf
            engage: MatusIconButton.Engage.Leap
            flat: materialView.grouped
            bgColor: Theming.primaryOn
            hoverColor: Theming.primaryOn
            rippleColor: Theming.primary
            topLeftRadius: root.slotStartRadius
            bottomLeftRadius: root.vertical ? root.slotEndRadius : root.slotStartRadius
            topRightRadius: root.vertical ? root.slotStartRadius : root.slotEndRadius
            bottomRightRadius: root.slotEndRadius
            width: buttonSize + materialView.padH * 2
            height: materialView.grouped ? Theming.barPillHeight : buttonSize
            onClicked: MatusOverlays.togglePowerMenu()
        }

        // Glyph knocked out in the chip color, centered on the cookie
        MatusIcon {
            anchors.centerIn: cookieButton
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            text: "power_settings_new"
            color: materialView.iconTint
            font.pixelSize: Math.round(materialView.chipSize * 0.45)
            z: 1
        }
    }
}
