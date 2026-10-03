import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Visual

MouseArea {
    id: root

    // --- Icon Resolution ---
    readonly property int iconSize: Theming.iconSizeLg

    readonly property string resolvedIconPath: {
        const p = MatusConfig.appearance.osIconPath;
        return p.startsWith("~") ? Quickshell.env("HOME") + p.substring(1) : p;
    }

    // Bundled brand icons (gemini/antigravity) — pre-rasterized PNGs because
    // the source SVGs rely on SVG filters Qt's renderer doesn't support.
    readonly property bool isPresetIcon: MatusConfig.appearance.osIconMode === "gemini" || MatusConfig.appearance.osIconMode === "antigravity"
    readonly property url presetIconSource: {
        if (MatusConfig.appearance.osIconMode === "gemini")
            return Qt.resolvedUrl("../../../assets/icons/gemini.png");
        if (MatusConfig.appearance.osIconMode === "antigravity")
            return Qt.resolvedUrl("../../../assets/icons/antigravity.png");
        return "";
    }

    // Same content breathing room the old base shell provided
    readonly property int padH: Math.round(4 * Theming.paddingMultiplier)
    // Slot grouping mode — defaults to the master bar.groupStyle; MatusBarSection
    // rebinds it to the per-section resolved style on load.
    property string groupStyle: MatusConfig.bar.groupStyle
    readonly property bool isPillMode: groupStyle === "pills"
    // Segmented seam corners — MatusBarSection injects group radii into these
    property alias slotStartRadius: ripple.slotStartRadius
    property alias slotEndRadius: ripple.slotEndRadius

    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    implicitWidth: isPillMode ? Theming.barPillHeight : root.iconSize + root.padH * 2
    implicitHeight: Theming.barPillHeight
    width: implicitWidth
    height: implicitHeight

    onPressed: function (mouse) {
        ripple.triggerRipple(mouse.x, mouse.y);
    }
    onClicked: MatusOverlays.toggleLauncher()

    MatusSlotRipple {
        id: ripple

        anchors.fill: parent
    }

    Item {
        width: root.iconSize
        height: root.iconSize
        anchors.centerIn: parent

        // Auto mode: distro icon tinted to theme color.
        Item {
            id: tintedIcon

            anchors.fill: parent
            anchors.topMargin: -0.3

            visible: MatusConfig.appearance.osIconMode === "auto" && MatusSystemService.osLogoResolved

            IconImage {
                anchors.fill: parent
                source: MatusSystemService.osLogo
                layer.enabled: true
                layer.effect: TintEffect {}
            }
        }

        // Preset & custom mode: full-color image, optionally tinted to theme color.
        Image {
            id: customImage

            anchors.fill: parent
            anchors.topMargin: -0.3

            visible: root.isPresetIcon || (MatusConfig.appearance.osIconMode === "custom" && MatusConfig.appearance.osIconPath !== "")
            source: root.isPresetIcon ? root.presetIconSource : root.resolvedIconPath
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            sourceSize: Qt.size(root.iconSize * 2, root.iconSize * 2)
            layer.enabled: MatusConfig.appearance.osIconTint
            layer.effect: TintEffect {}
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

    // Shared theme tint — colorization preserves internal luminance/gradient
    // detail (vs an alpha-mask which flattens to a silhouette).
    component TintEffect: MultiEffect {
        colorization: 1.0
        colorizationColor: Theming.primary
        brightness: 0.5
    }
}
