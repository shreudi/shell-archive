pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations

// Dynamic connected rectangle for notification cards (panel inner cards, toast popup deck items, footer segment).
// Corner radii smoothly interpolate between radiusTrack and radiusLg based on topFree and bottomFree edge freedom.
Rectangle {
    id: root

    // --- Public API ---
    property real topFree: 1.0
    property real bottomFree: 1.0
    property bool isCritical: false
    property color customColor: Qt.rgba(0, 0, 0, 0)
    property bool animateCorners: true

    // --- Bindings ---
    topLeftRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * root.topFree
    topRightRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * root.topFree
    bottomLeftRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * root.bottomFree
    bottomRightRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * root.bottomFree
    color: root.customColor.a > 0 ? root.customColor : root.isCritical ? Theming.withAlpha(Theming.errorContainer, MatusConfig.appearance.layerTransparency + 0.15) : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency + 0.35)

    Behavior on topLeftRadius {
        enabled: root.animateCorners

        MatusAnim {
            type: MatusAnim.FastEffects
        }
    }

    Behavior on topRightRadius {
        enabled: root.animateCorners

        MatusAnim {
            type: MatusAnim.FastEffects
        }
    }

    Behavior on bottomLeftRadius {
        enabled: root.animateCorners

        MatusAnim {
            type: MatusAnim.FastEffects
        }
    }

    Behavior on bottomRightRadius {
        enabled: root.animateCorners

        MatusAnim {
            type: MatusAnim.FastEffects
        }
    }
}
