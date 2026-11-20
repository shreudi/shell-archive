pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Clickable swatch tile chrome shared by the Style page pickers — scrim,
// ripple, pressed radius morph, hover scale/z. The tile's content (swatch,
// icon + label, ...) is injected by the consumer into the default property.
Rectangle {
    id: tile

    // --- Public API ---
    property bool active: false
    property bool clickEnabled: true
    property var customColor: undefined
    property var customActiveColor: undefined

    default property alias content: contentHost.data

    // --- Local State ---
    readonly property var _hubTone: QsWindow.window?.currentTone ?? null
    readonly property real pressedRadius: Math.round(8 * Theming.radiusMultiplier)

    readonly property real stateOpacity: !enabled ? 0 : ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0

    signal clicked

    radius: ma.containsPress ? tile.pressedRadius : Theming.radiusLg
    color: tile.active ? (customActiveColor !== undefined ? customActiveColor : (_hubTone ? _hubTone.acc : Theming.secondaryContainer)) : (customColor !== undefined ? customColor : (_hubTone ? _hubTone.well : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)))
    scale: enabled && ma.containsMouse ? 1.02 : 1.0
    z: enabled && ma.containsMouse ? 1 : 0

    // Hover/press state scrim over the tile color
    Rectangle {
        anchors.fill: parent
        radius: tile.radius
        color: Theming.withAlpha(tile.active ? (_hubTone ? _hubTone.accOn : Theming.primaryOn) : (_hubTone ? _hubTone.acc : Theming.primary), tile.stateOpacity)

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    MatusRipple {
        id: ripple

        anchors.fill: parent
        cornerRadius: tile.radius
        rippleColor: tile.active ? (_hubTone ? _hubTone.accOn : Theming.primaryOn) : (_hubTone ? _hubTone.acc : Theming.primary)
    }

    // Consumer content, laid out by the consumer itself — above the scrim,
    // below the click handling.
    Item {
        id: contentHost

        anchors.fill: parent
    }

    MouseArea {
        id: ma

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        enabled: tile.clickEnabled
        onPressed: function (mouse) {
            ripple.triggerRipple(mouse.x, mouse.y)
        }
        onClicked: tile.clicked()
    }

    Behavior on radius {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    Behavior on color {
        MatusColorAnim {
            type: MatusAnim.FastEffects
        }
    }

    Behavior on scale {
        MatusAnim {
            type: MatusAnim.FastEffects
        }
    }
}
