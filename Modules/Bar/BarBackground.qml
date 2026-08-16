pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.Core
import qs.Components.Visual

// Status bar background renderer: handles float, waterdrop, and hugging modes.
// Positioned via the bar content property mappings.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property var targetScreen: null
    property bool frameRingVisible: false
    property real topThickness: 0

    // --- Bar Geometry Mappings ---
    readonly property bool hasBar: {
        if (!bar)
            return false;

        if (!bar.screen)
            return true;

        return bar.screen === targetScreen;
    }
    readonly property int barInset: MatusConfig.barMode === "connected" ? MatusConfig.screenFrameThickness : 0
    readonly property real barContentHeight: bar ? bar.contentHeight : 0
    readonly property real barWidth: bar ? bar.barWidth : 0
    readonly property real barTopPad: bar ? bar.topPad : 0
    readonly property real barTranslateY: bar ? bar.revealTranslateY : 0
    readonly property bool isFloat: bar && bar.isFloat
    readonly property bool isWaterdrop: bar && bar.isWaterdrop
    readonly property bool isHugging: bar && bar.isHugging
    readonly property real barRevealProgress: bar ? bar.revealProgress : 1
    readonly property color barColor: root.frameRingVisible ? Theming.surfaceContainer : (bar ? bar.barColor : Theming.surface)

    anchors.fill: parent

    // === Bar Backgrounds ===
    // Float mode: centered floating capsule.
    Item {
        id: floatBarBg

        visible: root.hasBar && root.isFloat
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: root.barInset + root.barTopPad
        width: root.barWidth
        height: root.barContentHeight

        transform: Translate {
            y: root.barTranslateY
        }

        Rectangle {
            anchors.fill: parent
            radius: MatusConfig.barFloatRadius
            color: root.barColor
        }
    }

    // Waterdrop mode: centered pill merging into the frame ring flush at y=0.
    Item {
        id: waterdropBarBgContainer

        visible: root.hasBar && root.isWaterdrop
        anchors.fill: parent

        Item {
            id: waterdropBarClip

            readonly property real pillWidth: root.barWidth + 2

            width: pillWidth + 2 * Theming.bulgeSizeSm
            // add Theming.bulgeSizeSm padding so bottom rounded corners aren't clipped by FBO boundaries when fully revealed
            height: (root.barContentHeight + Theming.bulgeSizeSm) * root.barRevealProgress
            x: (parent.width - width) / 2
            y: 0
            clip: true
            layer.enabled: true
            layer.smooth: true

            // Full-height content layer inside the animated clip — children keep
            // bar height while the clip above retracts
            Item {
                id: waterdropBarContent

                width: parent.width
                height: root.barContentHeight
                y: 0

                // Flat top (flush with screen edge / hidden behind frame ring), rounded bottom forms the drop.
                ClippingRectangle {
                    id: waterdropMainBody

                    x: Theming.bulgeSizeSm - 1
                    y: 0
                    width: waterdropBarClip.pillWidth + 2
                    height: parent.height
                    color: root.barColor
                    topLeftRadius: 0
                    topRightRadius: 0
                    bottomLeftRadius: root.barContentHeight / 2
                    bottomRightRadius: root.barContentHeight / 2
                }

                // Left concave rounded corner bridging pill to frame ring
                RoundCorner {
                    x: 0
                    y: root.topThickness - 1
                    implicitSize: Theming.bulgeSizeSm
                    corner: RoundCorner.CornerEnum.TopRight
                    color: root.barColor
                }

                // Right concave rounded corner bridging pill to frame ring
                RoundCorner {
                    x: parent.width - Theming.bulgeSizeSm
                    y: root.topThickness - 1
                    implicitSize: Theming.bulgeSizeSm
                    corner: RoundCorner.CornerEnum.TopLeft
                    color: root.barColor
                }
            }
        }
    }

    // Hugging (connected) mode: bar IS the top strip of the frame ring.
    // This bg is only needed when there is no frame ring active.
    Item {
        id: huggingBarBg

        visible: root.hasBar && root.isHugging && !root.frameRingVisible
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: root.barInset
        anchors.rightMargin: root.barInset
        anchors.topMargin: root.barInset
        height: root.barContentHeight

        transform: Translate {
            y: root.barTranslateY
        }

        Rectangle {
            anchors.fill: parent
            color: root.barColor
        }
    }
}
