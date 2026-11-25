pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Modules.Hub

// Floating popup container with decoupled shadow FBO and click sink.
Item {
    id: root

    default property alias contentData: contentCol.data
    property int minWidth: Math.round(290 * Theming.paddingMultiplier)
    property var tone: null
    readonly property var effTone: tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(0)

    implicitWidth: Math.max(root.minWidth, contentCol.implicitWidth + (Theming.spacingMd * 2))
    implicitHeight: contentCol.implicitHeight + (Theming.spacingMd * 2)

    // Decoupled background & shadow (gotchas §23), gated on visible
    Rectangle {
        anchors.fill: parent
        radius: Math.round(22 * Theming.radiusMultiplier)
        // Deliberate transparency exception: skip layerTransparency/alpha so popup controls stay legible over dense wallpaper thumbnails.
        color: root.effTone.surfaceContHigh
        layer.enabled: root.visible && MatusConfig.appearance.shadowsEnabled
        layer.smooth: true

        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theming.modalShadowColor
            shadowOpacity: Theming.modalShadowOpacity
            shadowBlur: Theming.modalShadowBlur
            shadowVerticalOffset: Math.round(4 * Theming.paddingMultiplier)
        }
    }

    // Consume clicks inside the popup card so outside click-catcher does not dismiss it
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
    }

    ColumnLayout {
        id: contentCol

        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingSm
    }
}
