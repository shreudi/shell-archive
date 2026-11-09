import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Bar
import qs.Modules.Bar.Components

Item {
    id: root

    // --- Icon Resolution ---
    readonly property int iconSize: Theming.iconSizeLg

    readonly property string resolvedIconPath: {
        const p = MatusConfig.bar.widgets.osIcon.path
        return p.startsWith("~") ? Quickshell.env("HOME") + p.substring(1) : p
    }

    // Bundled brand icons (gemini/antigravity) — pre-rasterized PNGs because
    // the source SVGs rely on SVG filters Qt's renderer doesn't support.
    readonly property bool isPresetIcon: MatusConfig.bar.widgets.osIcon.mode === "gemini" || MatusConfig.bar.widgets.osIcon.mode === "antigravity"
    readonly property url presetIconSource: {
        if (MatusConfig.bar.widgets.osIcon.mode === "gemini")
            return Qt.resolvedUrl("../../../assets/icons/gemini.png")
        if (MatusConfig.bar.widgets.osIcon.mode === "antigravity")
            return Qt.resolvedUrl("../../../assets/icons/antigravity.png")
        return ""
    }

    // Single readiness check both looks render from; fallback glyph covers
    // auto-without-logo and custom-without-path.
    readonly property bool hasResolvedIcon: root.isPresetIcon || (MatusConfig.bar.widgets.osIcon.mode === "custom" && MatusConfig.bar.widgets.osIcon.path !== "") || (MatusConfig.bar.widgets.osIcon.mode === "auto" && MatusSystemService.osLogoResolved)

    readonly property bool materialLook: MatusConfig.bar.widgets.osIcon.style === "material"
    readonly property bool selfChrome: root.materialLook
    readonly property bool launcherActive: MatusOverlays.drawersContent ? MatusOverlays.drawersContent.launcherActive : false

    // Same content breathing room the old base shell provided
    readonly property int padH: Math.round(4 * Theming.paddingMultiplier)
    // Slot grouping mode — defaults to the master bar.groupStyle; MatusBarSection
    // rebinds it to the per-section resolved style on load.
    property string groupStyle: MatusConfig.bar.groupStyle
    property int orientation: 0
    // Deprecated alias of orientation; delete in Phase A3 (see vertical-bar-widget-orientation.md).
    readonly property bool vertical: orientation === BarGeometry.Orientation.Vertical
    // Segmented seam corners — MatusBarSection injects group radii into these
    property real slotStartRadius: orientation === BarGeometry.Orientation.Vertical ? height / 2 : width / 2
    property real slotEndRadius: orientation === BarGeometry.Orientation.Vertical ? height / 2 : width / 2

    implicitWidth: materialView.visible ? materialView.width : simpleView.implicitWidth
    implicitHeight: materialView.visible ? materialView.height : simpleView.implicitHeight
    width: implicitWidth
    height: implicitHeight

    // Simple look: bare icon on the group slot, slot ripple on press.
    MouseArea {
        id: simpleView

        // Same content breathing room the old base shell provided
        readonly property int padH: root.padH
        readonly property bool isPillMode: root.groupStyle === "pills"

        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        enabled: visible
        visible: !root.materialLook
        implicitWidth: root.orientation === BarGeometry.Orientation.Vertical ? Theming.barPillHeight : (isPillMode ? Theming.barPillHeight : root.iconSize + padH * 2)
        implicitHeight: root.orientation === BarGeometry.Orientation.Vertical ? (isPillMode ? Theming.barPillHeight : root.iconSize + padH * 2) : Theming.barPillHeight
        width: implicitWidth
        height: implicitHeight

        onPressed: function (mouse) {
            ripple.triggerRipple(mouse.x, mouse.y)
        }
        onClicked: MatusOverlays.toggleLauncher()

        MatusSlotRipple {
            id: ripple

            anchors.fill: parent
            vertical: root.orientation === BarGeometry.Orientation.Vertical
            slotStartRadius: root.slotStartRadius
            slotEndRadius: root.slotEndRadius
        }

        Item {
            width: root.iconSize
            height: root.iconSize
            anchors.centerIn: parent

            // Auto mode: distro icon tinted to theme color.
            Item {
                id: tintedIcon

                anchors.fill: parent
                visible: MatusConfig.bar.widgets.osIcon.mode === "auto" && MatusSystemService.osLogoResolved

                IconImage {
                    anchors.fill: parent
                    source: MatusSystemService.osLogo
                    layer.enabled: true
                    layer.effect: OsIconTint {}
                }
            }

            // Preset & custom mode: full-color image, optionally tinted to theme color.
            Image {
                id: customImage

                anchors.fill: parent
                visible: root.isPresetIcon || (MatusConfig.bar.widgets.osIcon.mode === "custom" && MatusConfig.bar.widgets.osIcon.path !== "")
                source: root.isPresetIcon ? root.presetIconSource : root.resolvedIconPath
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                sourceSize: Qt.size(root.iconSize * 2, root.iconSize * 2)
                layer.enabled: MatusConfig.bar.widgets.osIcon.tint
                layer.effect: OsIconTint {}
            }

            // Fallback: Material Symbol glyph when auto has no icon or custom has no path.
            MatusIcon {
                anchors.fill: parent
                visible: !tintedIcon.visible && !customImage.visible
                text: "dvr"
                color: Theming.primary
                font.pixelSize: root.iconSize
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
        }
    }

    // Material look: ii-p3drovfx expressive policies-panel button — a plain
    // circle chip with a smaller cookie button inside; the logo is knocked out
    // in the chip color. Launcher-open settles the pair into the container palette.
    Item {
        id: materialView

        readonly property bool grouped: root.groupStyle === "segmented"
        readonly property int padH: root.groupStyle === "none" ? Math.round(4 * Theming.paddingMultiplier) : 0
        readonly property int chipSize: Math.round(MatusConfig.bar.iconButtonSize * Theming.paddingMultiplier)
        readonly property color chipColor: root.launcherActive ? Theming.primaryContainer : Theming.primary
        readonly property color cookieColor: root.launcherActive ? Theming.primaryContainerOn : Theming.primaryOn
        // Knockout tint: the chip color on the cookie; plain primary when flat
        // on a segmented group pill.
        readonly property color iconTint: grouped ? Theming.primary : chipColor

        visible: root.materialLook
        enabled: visible
        width: root.orientation === BarGeometry.Orientation.Vertical ? (grouped ? Theming.barPillHeight : chipSize) : (chipSize + padH * 2)
        height: root.orientation === BarGeometry.Orientation.Vertical ? (chipSize + padH * 2) : (grouped ? Theming.barPillHeight : chipSize)

        // Circle chip
        Rectangle {
            anchors.centerIn: parent
            width: parent.chipSize
            height: width
            radius: width / 2
            visible: !parent.grouped
            color: parent.chipColor

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Cookie button riding the chip
        MatusIconButton {
            id: cookieButton

            anchors.centerIn: parent
            active: root.launcherActive
            iconName: ""
            buttonSize: Math.round(materialView.chipSize * 0.68)
            iconSize: Theming.fontSizeNormal
            restShape: MaterialShape.Shape.Cookie9Sided
            morphShape: MaterialShape.Shape.Clover4Leaf
            engage: MatusIconButton.Engage.Leap
            leapOnActiveHover: false
            flat: materialView.grouped
            bgColor: materialView.cookieColor
            hoverColor: materialView.cookieColor
            rippleColor: materialView.chipColor
            topLeftRadius: root.slotStartRadius
            bottomLeftRadius: root.orientation === BarGeometry.Orientation.Vertical ? root.slotEndRadius : root.slotStartRadius
            topRightRadius: root.orientation === BarGeometry.Orientation.Vertical ? root.slotStartRadius : root.slotEndRadius
            bottomRightRadius: root.slotEndRadius
            width: root.orientation === BarGeometry.Orientation.Vertical ? (materialView.grouped ? Theming.barPillHeight : buttonSize) : (buttonSize + materialView.padH * 2)
            height: root.orientation === BarGeometry.Orientation.Vertical ? (buttonSize + materialView.padH * 2) : (materialView.grouped ? Theming.barPillHeight : buttonSize)
            onClicked: MatusOverlays.toggleLauncher()
        }

        // Auto: distro icon via IconImage (the image://icon provider must not
        // run through a plain async Image — it builds a QPixmap off-thread).
        IconImage {
            anchors.centerIn: cookieButton
            width: Math.round(materialView.chipSize * 0.45)
            height: width
            visible: MatusConfig.bar.widgets.osIcon.mode === "auto" && MatusSystemService.osLogoResolved
            source: MatusSystemService.osLogo
            layer.enabled: true
            layer.effect: OsIconTint {
                tint: materialView.iconTint
            }
            z: 1
        }

        // Preset & custom: full-color image knocked out in the chip color
        Image {
            anchors.centerIn: cookieButton
            width: Math.round(materialView.chipSize * 0.45)
            height: width
            visible: root.isPresetIcon || (MatusConfig.bar.widgets.osIcon.mode === "custom" && MatusConfig.bar.widgets.osIcon.path !== "")
            source: root.isPresetIcon ? root.presetIconSource : root.resolvedIconPath
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            sourceSize: Qt.size(width * 2, height * 2)
            layer.enabled: true
            layer.effect: OsIconTint {
                tint: materialView.iconTint
            }
            z: 1
        }

        // Fallback glyph when auto has no icon or custom has no path.
        MatusIcon {
            anchors.centerIn: cookieButton
            visible: !root.hasResolvedIcon
            text: "dvr"
            color: materialView.iconTint
            font.pixelSize: Math.round(materialView.chipSize * 0.45)
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            z: 1
        }
    }

    // Shared theme tint — colorization preserves internal luminance/gradient
    // detail (vs an alpha-mask which flattens to a silhouette).
    component OsIconTint: MultiEffect {
        property color tint: Theming.primary

        colorization: 1.0
        colorizationColor: tint
        brightness: 0.5
    }
}
