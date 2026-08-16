import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Components

MatusBarWidget {
    id: root

    // --- Icon Resolution ---
    readonly property int iconSize: Theming.iconSizeLg

    readonly property string resolvedIconPath: {
        const p = MatusConfig.osIconPath;
        return p.startsWith("~") ? Quickshell.env("HOME") + p.substring(1) : p;
    }

    onClicked: MatusOverlays.toggleLauncher()

    Item {
        width: root.iconSize
        height: root.iconSize

        // Auto mode: distro icon tinted to theme color. Brightness lift
        // approximates Caelestia's `1 - dominantHslLightness` heuristic for
        // the common case of dark-on-transparent distro SVGs.
        Item {
            id: tintedIcon

            anchors.fill: parent
            anchors.topMargin: -0.3

            visible: MatusConfig.osIconMode === "auto" && MatusSystemService.osLogoResolved

            IconImage {
                anchors.fill: parent
                source: MatusSystemService.osLogo
                layer.enabled: true
                layer.effect: TintEffect {}
            }
        }

        // Custom mode: full-color image, optionally tinted to theme color.
        Image {
            id: customImage

            anchors.fill: parent
            anchors.topMargin: -0.3

            visible: MatusConfig.osIconMode === "custom" && MatusConfig.osIconPath !== ""
            source: root.resolvedIconPath
            fillMode: Image.PreserveAspectFit
            sourceSize: Qt.size(root.iconSize * 2, root.iconSize * 2)
            layer.enabled: MatusConfig.osIconTint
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
