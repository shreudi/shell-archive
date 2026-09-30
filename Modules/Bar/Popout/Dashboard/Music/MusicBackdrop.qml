pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core

// Blurred album artwork backdrop for the Dashboard music view: one art
// surface masked to the controls deck + stage card shapes (not the hero
// card)
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property var player: null
    property int leftColWidth: 0
    property int rightColWidth: 0
    property int topRowHeight: 0
    property int bottomRowHeight: 0
    // Stage card height: fills the right column above the tabs strip
    property int stageHeight: 0

    // --- Local State ---
    readonly property string artUrl: root.player ? (root.player.trackArtUrl || "") : ""
    readonly property bool hasArt: root.artUrl.length > 0
    readonly property bool barConnected: MatusConfig.bar.mode === "connected"
    readonly property color chromeColor: root.barConnected ? Theming.connectedSurface : Theming.surface
    readonly property real chromeOpacity: root.barConnected && Theming.bezelActive ? 1 : MatusConfig.appearance.baseTransparency

    layer.enabled: root.isOpen && root.hasArt
    layer.smooth: true
    layer.effect: MultiEffect {
        maskEnabled: true
        maskSource: cardMask
        maskSpreadAtMin: 1.0
        maskThresholdMin: 0.5
    }

    // Dual-card mask: controls deck (bottom-left) + stage (right, below tabs)
    Item {
        id: cardMask

        anchors.fill: parent
        visible: false
        layer.enabled: root.isOpen && root.hasArt
        layer.smooth: true

        Rectangle {
            x: 0
            y: root.topRowHeight + Theming.spacingMd
            width: root.leftColWidth
            height: root.bottomRowHeight
            radius: Theming.radiusLg
            color: "black"
        }

        Rectangle {
            x: root.leftColWidth + Theming.spacingMd
            y: 0
            width: root.rightColWidth
            height: root.stageHeight
            radius: Theming.radiusLg
            color: "black"
        }
    }

    // Base card surface: keeps the plain look when no art is available
    Rectangle {
        anchors.fill: parent
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
    }

    // Album art: source for the blur MultiEffect only, never rendered directly.
    // Capped decode size — the backdrop is fully blurred so full-res art is wasted VRAM.
    Image {
        id: bgArt

        anchors.fill: parent
        source: root.artUrl
        sourceSize.height: 300
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        visible: false
    }

    MultiEffect {
        anchors.fill: bgArt
        source: bgArt
        opacity: root.chromeOpacity
        blurEnabled: true
        blur: 1
        saturation: 0.3
        brightness: -0.3
        visible: root.hasArt
    }

    // Tinted scrim above the art for legible foreground content (popout pattern)
    Rectangle {
        anchors.fill: parent
        color: Theming.withAlpha(root.chromeColor, root.chromeOpacity * 0.70)
        visible: root.hasArt
    }
}
