pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Services
import qs.Components.Visual

// Free text on the desktop, end4 CustomTextWidget port. Content is edited
// from the Hub (the bottom-layer canvas never takes keyboard focus, so
// in-canvas TextEdit editing can't work here); the gear handle deep-links to
// its settings. Raw sizes preserved — bgwidgets don't use design tokens.
Item {
    id: root

    // --- Local State ---
    readonly property var cfg: MatusConfig.backgroundWidgets.customText
    readonly property color textColor: root.cfg.color === "" ? Theming.surfaceOn : Theming.roleColor(root.cfg.color)
    readonly property real widgetScale: MatusConfig.backgroundWidgets.customText.scale ?? 1.0
    readonly property real globalScale: MatusConfig.backgroundWidgets.globalScale ?? 1.0
    readonly property real effectiveScale: root.widgetScale * root.globalScale
    readonly property real renderScale: Math.max(1.0, Math.min(3.0, root.effectiveScale))

    implicitWidth: displayText.implicitWidth + 32
    implicitHeight: displayText.implicitHeight + 32
    width: implicitWidth
    height: implicitHeight

    // Soft drop shadow so free text reads over bright wallpapers
    layer.enabled: true
    layer.smooth: true
    layer.textureSize: Qt.size(Math.round(width * root.renderScale), Math.round(height * root.renderScale))

    layer.effect: MultiEffect {
        shadowEnabled: true
        shadowColor: Theming.withAlpha(Theming.shadow, 0.45)
        shadowBlur: 0.4
        shadowVerticalOffset: 2
    }

    MatusText {
        id: displayText

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        // Optical centering: variable-font line boxes carry excess space
        // below the baseline (same reason StackedClock pulls lines up)
        anchors.verticalCenterOffset: Math.round(-root.cfg.fontSize * 0.1)
        renderType: Text.NativeRendering
        text: root.cfg.content !== "" ? root.cfg.content : "Your text"
        color: root.textColor
        opacity: root.cfg.content !== "" ? 1.0 : 0.5
        size: root.cfg.fontSize
        weight: MatusText.Weight.Medium
        horizontalAlignment: root.cfg.alignment === "left" ? Text.AlignLeft : (root.cfg.alignment === "right" ? Text.AlignRight : Text.AlignHCenter)
        elide: Text.ElideRight
    }
}
