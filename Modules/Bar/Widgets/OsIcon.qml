import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Bar
import qs.Components.Visual

MatusBarWidget {
    id: root

    // --- Layout State ---
    readonly property int iconSize: Theming.iconSizeLg

    readonly property string resolvedIconPath: {
        var p = MatusConfig.osIconPath;
        return p.startsWith("~") ? Quickshell.env("HOME") + p.substring(1) : p;
    }

    onClicked: MatusOverlays.toggleLauncher()

    Item {
        width: root.iconSize
        height: root.iconSize

        // Auto mode: distro icon tinted to theme color via MultiEffect
        // colorization. Preserves internal luminance/gradient detail (vs an
        // alpha-mask which flattens to a silhouette). Brightness lift
        // approximates Caelestia's `1 - dominantHslLightness` heuristic for
        // the common case of dark-on-transparent distro SVGs.
        Item {
            id: tintedIcon

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: -0.3

            visible: MatusConfig.osIconMode === "auto" && MatusSystemService.osLogoResolved

            IconImage {
                anchors.fill: parent
                source: MatusSystemService.osLogo
                layer.enabled: true
                layer.effect: MultiEffect {
                    colorization: 1.0
                    colorizationColor: MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary
                    brightness: 0.5
                }
            }
        }

        // Custom mode: full-color image, optionally tinted to theme color.
        Image {
            id: customImage

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: -0.3

            visible: MatusConfig.osIconMode === "custom" && MatusConfig.osIconPath !== ""
            source: root.resolvedIconPath
            fillMode: Image.PreserveAspectFit
            sourceSize: Qt.size(root.iconSize * 2, root.iconSize * 2)
            layer.enabled: MatusConfig.osIconTint
            layer.effect: MultiEffect {
                colorization: 1.0
                colorizationColor: MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary
                brightness: 0.5
            }
        }

        // Fallback: Material Symbol glyph when auto has no icon or custom has no path.
        MatusIcon {
            anchors.fill: parent
            visible: !tintedIcon.visible && !customImage.visible
            text: "dvr"
            color: MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary
            font.pixelSize: root.iconSize
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
}
