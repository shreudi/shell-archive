pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

// Status bar background renderer: handles float (free & isolated), waterdrop, and hugging modes.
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
    readonly property int barInset: MatusConfig.bar.mode === "connected" ? MatusConfig.bar.connectedFrameThickness : 0
    readonly property real barContentHeight: bar ? bar.contentHeight : 0
    readonly property real barWidth: bar ? bar.barWidth : 0
    readonly property real barTopPad: bar ? bar.topPad : 0
    readonly property real barTranslateY: bar ? bar.revealTranslateY : 0
    readonly property bool isFloat: bar && bar.isFloat
    readonly property bool isFloatFree: bar && bar.isFloatFree
    readonly property bool isFloatIsolated: bar && bar.isFloatIsolated
    readonly property bool isWaterdrop: bar && bar.isWaterdrop
    readonly property bool isHugging: bar && bar.isHugging
    readonly property real barRevealProgress: bar ? bar.revealProgress : 1
    readonly property color barColor: Theming.surface

    anchors.fill: parent

    // === Bar Backgrounds ===
    // Float free mode: centered floating capsule.
    Item {
        id: floatBarBg

        visible: root.hasBar && root.isFloatFree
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
            radius: MatusConfig.bar.floatRadius
            color: root.barColor
        }
    }

    // Isolated float mode: independent floating islands for left, middle, right sections.
    Item {
        id: isolatedBarBg

        visible: root.hasBar && root.isFloatIsolated
        anchors.fill: parent

        // Left island
        Item {
            id: leftIslandBg

            visible: root.bar ? root.bar.hasLeftSection : false
            anchors.top: parent.top
            anchors.topMargin: root.barInset + root.barTopPad
            x: root.barInset + (root.bar ? root.bar.islandSideMargin : 0)
            width: root.bar ? root.bar.leftIslandWidth : 0
            height: root.barContentHeight

            transform: Translate {
                y: root.barTranslateY
            }

            Rectangle {
                anchors.fill: parent
                radius: MatusConfig.bar.floatRadius
                color: root.barColor
            }
        }

        // Middle island
        Item {
            id: middleIslandBg

            visible: root.bar ? root.bar.hasMiddleSection : false
            anchors.top: parent.top
            anchors.topMargin: root.barInset + root.barTopPad
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.bar ? root.bar.middleIslandWidth : 0
            height: root.barContentHeight

            transform: Translate {
                y: root.barTranslateY
            }

            Rectangle {
                anchors.fill: parent
                radius: MatusConfig.bar.floatRadius
                color: root.barColor
            }
        }

        // Right island
        Item {
            id: rightIslandBg

            visible: root.bar ? root.bar.hasRightSection : false
            anchors.top: parent.top
            anchors.topMargin: root.barInset + root.barTopPad
            anchors.right: parent.right
            anchors.rightMargin: root.barInset + (root.bar ? root.bar.islandSideMargin : 0)
            width: root.bar ? root.bar.rightIslandWidth : 0
            height: root.barContentHeight

            transform: Translate {
                y: root.barTranslateY
            }

            Rectangle {
                anchors.fill: parent
                radius: MatusConfig.bar.floatRadius
                color: root.barColor
            }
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
            // same as drawer use clipping to hide it
            clip: true

            // Full-height concaved card pinned at the top of the animated clip —
            // the shape never moves. The clipping hides it when hiding.
            MatusConcavedRect {
                width: parent.width
                height: root.barContentHeight
                color: root.barColor
                connectTop: true
                connectLeft: true
                connectRight: true
                bodyX: Theming.bulgeSizeSm
                bodyWidth: width - 2 * Theming.bulgeSizeSm
                bottomLeftRadius: root.barContentHeight / 2
                bottomRightRadius: root.barContentHeight / 2
                fillets: [
                    {
                        "x": 0,
                        "y": root.topThickness - 1,
                        "size": Theming.bulgeSizeSm,
                        "corner": MatusConcavedRect.CornerEnum.TopRight
                    },
                    {
                        "x": width - Theming.bulgeSizeSm,
                        "y": root.topThickness - 1,
                        "size": Theming.bulgeSizeSm,
                        "corner": MatusConcavedRect.CornerEnum.TopLeft
                    }
                ]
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
