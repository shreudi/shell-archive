pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core

// Fullscreen frost overlay
Item {
    id: root

    property Item sourceItem: null
    // Visible region of sourceItem in its own coordinates (parallax planes are oversized)
    property rect sourceRect: sourceItem ? Qt.rect(0, 0, sourceItem.width, sourceItem.height) : Qt.rect(0, 0, 0, 0)
    // Host-computed gate: config enabled + windows on workspace + readiness
    property bool blurActive: false
    // Capture policy: true only while the source animates continuously. When
    // false the texture stays frozen (zero capture/blur cost per frame) and
    // hosts refresh it on discrete changes via refreshCapture().
    property bool liveCapture: false
    property var _capture: null
    // Coalesces bursts (layout, sourceRect animation frames) into one update
    property bool _refreshQueued: false

    function refreshCapture() {
        _queueRefresh()
    }

    function _queueRefresh() {
        if (liveCapture || _refreshQueued || _capture === null)
            return
        _refreshQueued = true
        Qt.callLater(_applyRefresh)
    }

    function _applyRefresh() {
        _refreshQueued = false
        if (!liveCapture && _capture !== null)
            _capture.scheduleUpdate()
    }

    visible: blurActive
    opacity: 0

    // Hide is instant by design — fading out re-blurs the surface on every workspace switch
    onBlurActiveChanged: {
        if (blurActive)
            fadeIn.restart()
        else
            root.opacity = 0
    }

    // Final resting frame once continuous animation stops
    onLiveCaptureChanged: {
        if (!liveCapture)
            _queueRefresh()
    }

    onSourceItemChanged: _queueRefresh()
    onSourceRectChanged: _queueRefresh()
    onWidthChanged: _queueRefresh()
    onHeightChanged: _queueRefresh()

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

            ShaderEffectSource {
                id: capture

                anchors.fill: parent
                sourceItem: root.sourceItem
                sourceRect: root.sourceRect
                textureSize: Qt.size(Math.max(1, Math.round(width / 2)), Math.max(1, Math.round(height / 2)))
                live: root.liveCapture
                smooth: true
                visible: false

                Component.onCompleted: {
                    root._capture = capture
                    root._queueRefresh()
                }
                Component.onDestruction: {
                    if (root._capture === capture)
                        root._capture = null
                }
            }

            // autoPaddingEnabled grows the blur quad past the item so the kernel
            // spread (edge fringe) lands outside the window instead of banding
            // the screen edges — position-neutral per Qt's padding mechanics
            MultiEffect {
                anchors.fill: parent
                source: capture
                autoPaddingEnabled: true
                blurEnabled: true
                blurMax: 64
                blur: MatusConfig.wallpaper.windowBlur.radius / 100.0

                // Dim tint over the frost
                Rectangle {
                    anchors.fill: parent
                    visible: MatusConfig.wallpaper.windowBlur.dimStrength > 0
                    color: Theming.withAlpha(Theming.surface, 0.6 * MatusConfig.wallpaper.windowBlur.dimStrength / 100.0)
                }
            }
        }
    }
}
