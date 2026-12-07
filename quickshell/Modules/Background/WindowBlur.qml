pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Components.Animations

// Fullscreen frost overlay
Item {
    id: root

    property Item sourceItem: null
    // Visible region of sourceItem in its own coordinates (parallax planes are oversized)
    property rect sourceRect: sourceItem ? Qt.rect(0, 0, sourceItem.width, sourceItem.height) : Qt.rect(0, 0, 0, 0)
    // Host-computed gate: config enabled + windows on workspace + readiness
    property bool blurActive: false

    visible: blurActive
    opacity: 0

    // Hide is instant by design — fading out re-blurs the surface on every workspace switch
    onBlurActiveChanged: {
        if (blurActive)
            fadeIn.restart()
        else
            root.opacity = 0
    }

    // Config-driven duration doesn't fit the MatusAnim preset grid
    NumberAnimation {
        id: fadeIn

        target: root
        property: "opacity"
        to: 1
        duration: MatusMotion.scaledMs(MatusConfig.wallpaper.windowBlur.fadeMs)
        easing.type: Easing.BezierSpline
        easing.bezierCurve: MatusMotion.curveSlowEffects
    }

    // Effect subtree only resident while active (zero idle GPU cost)
    Loader {
        anchors.fill: parent
        active: root.blurActive

        sourceComponent: Item {
            anchors.fill: parent

            // Overscale hides the blur fringe at the screen edges
            scale: 1.03

            ShaderEffectSource {
                id: capture

                anchors.fill: parent
                sourceItem: root.sourceItem
                sourceRect: root.sourceRect
                textureSize: Qt.size(Math.max(1, Math.round(width / 2)), Math.max(1, Math.round(height / 2)))
                live: true
                smooth: true
                visible: false
            }

            MultiEffect {
                anchors.fill: parent
                source: capture
                autoPaddingEnabled: false
                blurEnabled: true
                blurMax: 64
                blur: MatusConfig.wallpaper.windowBlur.radius / 100.0

                // Dim tint over the frost
                Rectangle {
                    anchors.fill: parent
                    visible: MatusConfig.wallpaper.windowBlur.dim
                    color: Theming.withAlpha(Theming.surface, 0.6)
                }
            }
        }
    }
}
