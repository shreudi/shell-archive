pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

// Status bar background renderer: handles float (free & isolated), waterdrop,
// connected-isolated (M3-hug), and hugging modes.
// Positioned via the bar content property mappings.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property var targetScreen: null
    property bool frameRingVisible: false
    property real frameThickness: 0

    // --- Bar Geometry Mappings ---
    readonly property bool hasBar: {
        if (!bar)
            return false;

        if (!bar.screen)
            return true;

        return bar.screen === targetScreen;
    }
    readonly property bool isBottom: bar ? bar.isBottom : (MatusConfig.bar.position === "bottom")
    readonly property int barInset: MatusConfig.bar.mode === "connected" ? MatusConfig.bar.connectedFrameThickness : 0
    readonly property real barContentHeight: bar ? bar.contentHeight : 0
    readonly property real barWidth: bar ? bar.barWidth : 0
    readonly property real barTopPad: bar ? (isBottom ? bar.bottomPad : bar.topPad) : 0
    readonly property real barTranslateY: bar ? bar.revealTranslateY : 0
    readonly property bool isFloat: bar && bar.isFloat
    readonly property bool isFloatFree: bar && bar.isFloatFree
    readonly property bool isFloatIsolated: bar && bar.isFloatIsolated
    readonly property bool isWaterdrop: bar && bar.isWaterdrop
    readonly property bool isHugging: bar && bar.isHugging
    readonly property bool isConnectedIsolated: bar && bar.isConnectedIsolated
    readonly property real barRevealProgress: bar ? bar.revealProgress : 1
    readonly property color barColor: Theming.surface

    anchors.fill: parent

    // === Bar Backgrounds ===
    // Float free mode: centered floating capsule.
    Item {
        id: floatBarBg

        visible: root.hasBar && root.isFloatFree
        opacity: Theming.floatSurfaceOpacity
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: !root.isBottom ? parent.top : undefined
        anchors.bottom: root.isBottom ? parent.bottom : undefined
        anchors.topMargin: !root.isBottom ? (root.barInset + root.barTopPad) : 0
        anchors.bottomMargin: root.isBottom ? (root.barInset + root.barTopPad) : 0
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
        opacity: Theming.floatSurfaceOpacity
        anchors.fill: parent

        transform: Translate {
            y: root.barTranslateY
        }

        // Left island
        Rectangle {
            id: leftIslandBg

            visible: root.bar ? root.bar.hasLeftSection : false
            anchors.top: !root.isBottom ? parent.top : undefined
            anchors.bottom: root.isBottom ? parent.bottom : undefined
            anchors.topMargin: !root.isBottom ? (root.barInset + root.barTopPad) : 0
            anchors.bottomMargin: root.isBottom ? (root.barInset + root.barTopPad) : 0
            x: root.barInset + (root.bar ? root.bar.islandSideMargin : 0)
            width: root.bar ? root.bar.leftIslandWidth : 0
            height: root.barContentHeight
            radius: MatusConfig.bar.floatRadius
            color: root.barColor
        }

        // Middle island
        Rectangle {
            id: middleIslandBg

            visible: root.bar ? root.bar.hasMiddleSection : false
            anchors.top: !root.isBottom ? parent.top : undefined
            anchors.bottom: root.isBottom ? parent.bottom : undefined
            anchors.topMargin: !root.isBottom ? (root.barInset + root.barTopPad) : 0
            anchors.bottomMargin: root.isBottom ? (root.barInset + root.barTopPad) : 0
            anchors.horizontalCenter: parent.horizontalCenter
            width: root.bar ? root.bar.middleIslandWidth : 0
            height: root.barContentHeight
            radius: MatusConfig.bar.floatRadius
            color: root.barColor
        }

        // Right island
        Rectangle {
            id: rightIslandBg

            visible: root.bar ? root.bar.hasRightSection : false
            anchors.top: !root.isBottom ? parent.top : undefined
            anchors.bottom: root.isBottom ? parent.bottom : undefined
            anchors.topMargin: !root.isBottom ? (root.barInset + root.barTopPad) : 0
            anchors.bottomMargin: root.isBottom ? (root.barInset + root.barTopPad) : 0
            anchors.right: parent.right
            anchors.rightMargin: root.barInset + (root.bar ? root.bar.islandSideMargin : 0)
            width: root.bar ? root.bar.rightIslandWidth : 0
            height: root.barContentHeight
            radius: MatusConfig.bar.floatRadius
            color: root.barColor
        }
    }

    // Waterdrop mode: centered pill merging into the frame ring flush at y=0 or bottom.
    Item {
        id: waterdropBarBgContainer

        visible: root.hasBar && root.isWaterdrop
        // Faded once by the shellBackground layer — fading here double-blends the
        // connect bleeds into dark 1px junction seams
        anchors.fill: parent

        Item {
            id: waterdropBarClip

            readonly property real pillWidth: root.barWidth + 2

            width: pillWidth + 2 * Theming.bulgeSizeSm
            // add Theming.bulgeSizeSm padding so bottom/top rounded corners aren't clipped by FBO boundaries when fully revealed
            height: (root.barContentHeight + Theming.bulgeSizeSm) * root.barRevealProgress
            x: (parent.width - width) / 2
            y: !root.isBottom ? 0 : (parent.height - height)
            // same as drawer use clipping to hide it
            clip: true

            // Full-height concaved card pinned at the top/bottom of the animated clip —
            // the shape never moves. The clipping hides it when hiding.
            MatusConcavedRect {
                anchors.top: !root.isBottom ? parent.top : undefined
                anchors.bottom: root.isBottom ? parent.bottom : undefined
                width: parent.width
                height: root.barContentHeight
                color: Theming.connectedSurface
                connectTop: !root.isBottom
                connectBottom: root.isBottom
                connectLeft: true
                connectRight: true
                bodyX: Theming.bulgeSizeSm
                bodyWidth: width - 2 * Theming.bulgeSizeSm
                bottomLeftRadius: !root.isBottom ? (root.barContentHeight / 2) : 0
                bottomRightRadius: !root.isBottom ? (root.barContentHeight / 2) : 0
                topLeftRadius: root.isBottom ? (root.barContentHeight / 2) : 0
                topRightRadius: root.isBottom ? (root.barContentHeight / 2) : 0
                fillets: !root.isBottom ? [
                    {
                        "x": 0,
                        "y": root.frameThickness - 1,
                        "size": Theming.bulgeSizeSm,
                        "corner": MatusConcavedRect.CornerEnum.TopRight
                    },
                    {
                        "x": width - Theming.bulgeSizeSm,
                        "y": root.frameThickness - 1,
                        "size": Theming.bulgeSizeSm,
                        "corner": MatusConcavedRect.CornerEnum.TopLeft
                    }
                ] : [
                    {
                        "x": 0,
                        "y": height - root.frameThickness - Theming.bulgeSizeSm + 1,
                        "size": Theming.bulgeSizeSm,
                        "corner": MatusConcavedRect.CornerEnum.BottomRight
                    },
                    {
                        "x": width - Theming.bulgeSizeSm,
                        "y": height - root.frameThickness - Theming.bulgeSizeSm + 1,
                        "size": Theming.bulgeSizeSm,
                        "corner": MatusConcavedRect.CornerEnum.BottomLeft
                    }
                ]
            }
        }
    }

    // 3. Connected Isolated
    Item {
        id: connectedIsolatedBarBg

        readonly property real hugRadius: MatusConfig.appearance.screenCornerRadius

        visible: root.hasBar && root.isConnectedIsolated
        anchors.fill: parent

        // Left island
        Item {
            id: leftIslandClip

            visible: root.bar ? root.bar.hasLeftSection : false
            anchors.left: parent.left
            anchors.right: parent.right
            y: !root.isBottom ? 0 : (parent.height - height)
            height: (root.barContentHeight + connectedIsolatedBarBg.hugRadius + 2) * root.barRevealProgress
            clip: true

            MatusConcavedRect {
                anchors.top: !root.isBottom ? parent.top : undefined
                anchors.bottom: root.isBottom ? parent.bottom : undefined
                x: root.barInset + (root.bar ? root.bar.islandSideMargin : 0)
                width: (root.bar ? root.bar.leftIslandWidth : 0) + connectedIsolatedBarBg.hugRadius
                height: root.barContentHeight
                color: Theming.connectedSurface
                connectTop: !root.isBottom
                connectBottom: root.isBottom
                connectLeft: true
                connectRight: true
                bodyX: 0
                bodyWidth: width - connectedIsolatedBarBg.hugRadius
                topLeftRadius: 0
                topRightRadius: root.isBottom ? connectedIsolatedBarBg.hugRadius : 0
                bottomLeftRadius: 0
                bottomRightRadius: !root.isBottom ? connectedIsolatedBarBg.hugRadius : 0
                fillets: !root.isBottom ? [
                    {
                        "x": width - connectedIsolatedBarBg.hugRadius,
                        "y": root.frameThickness - 1,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.TopLeft
                    },
                    {
                        "x": 0,
                        "y": height,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.TopLeft
                    }
                ] : [
                    {
                        "x": width - connectedIsolatedBarBg.hugRadius,
                        "y": height - root.frameThickness - connectedIsolatedBarBg.hugRadius + 1,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.BottomLeft
                    },
                    {
                        "x": 0,
                        "y": -connectedIsolatedBarBg.hugRadius,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.BottomLeft
                    }
                ]
            }
        }

        // Middle island
        Item {
            id: middleIslandClip

            visible: root.bar ? root.bar.hasMiddleSection : false
            anchors.left: parent.left
            anchors.right: parent.right
            y: !root.isBottom ? 0 : (parent.height - height)
            height: (root.barContentHeight + connectedIsolatedBarBg.hugRadius + 2) * root.barRevealProgress
            clip: true

            MatusConcavedRect {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: !root.isBottom ? parent.top : undefined
                anchors.bottom: root.isBottom ? parent.bottom : undefined
                width: (root.bar ? root.bar.middleIslandWidth : 0) + 2 * connectedIsolatedBarBg.hugRadius
                height: root.barContentHeight
                color: Theming.connectedSurface
                connectTop: !root.isBottom
                connectBottom: root.isBottom
                connectLeft: true
                connectRight: true
                bodyX: connectedIsolatedBarBg.hugRadius
                bodyWidth: width - 2 * connectedIsolatedBarBg.hugRadius
                topLeftRadius: root.isBottom ? connectedIsolatedBarBg.hugRadius : 0
                topRightRadius: root.isBottom ? connectedIsolatedBarBg.hugRadius : 0
                bottomLeftRadius: !root.isBottom ? connectedIsolatedBarBg.hugRadius : 0
                bottomRightRadius: !root.isBottom ? connectedIsolatedBarBg.hugRadius : 0
                fillets: !root.isBottom ? [
                    {
                        "x": 0,
                        "y": root.frameThickness - 1,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.TopRight
                    },
                    {
                        "x": width - connectedIsolatedBarBg.hugRadius,
                        "y": root.frameThickness - 1,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.TopLeft
                    }
                ] : [
                    {
                        "x": 0,
                        "y": height - root.frameThickness - connectedIsolatedBarBg.hugRadius + 1,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.BottomRight
                    },
                    {
                        "x": width - connectedIsolatedBarBg.hugRadius,
                        "y": height - root.frameThickness - connectedIsolatedBarBg.hugRadius + 1,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.BottomLeft
                    }
                ]
            }
        }

        // Right island
        Item {
            id: rightIslandClip

            visible: root.bar ? root.bar.hasRightSection : false
            anchors.left: parent.left
            anchors.right: parent.right
            y: !root.isBottom ? 0 : (parent.height - height)
            height: (root.barContentHeight + connectedIsolatedBarBg.hugRadius + 2) * root.barRevealProgress
            clip: true

            MatusConcavedRect {
                anchors.right: parent.right
                anchors.rightMargin: root.barInset + (root.bar ? root.bar.islandSideMargin : 0)
                anchors.top: !root.isBottom ? parent.top : undefined
                anchors.bottom: root.isBottom ? parent.bottom : undefined
                width: (root.bar ? root.bar.rightIslandWidth : 0) + connectedIsolatedBarBg.hugRadius
                height: root.barContentHeight
                color: Theming.connectedSurface
                connectTop: !root.isBottom
                connectBottom: root.isBottom
                connectLeft: true
                connectRight: true
                bodyX: connectedIsolatedBarBg.hugRadius
                bodyWidth: width - connectedIsolatedBarBg.hugRadius
                topLeftRadius: root.isBottom ? connectedIsolatedBarBg.hugRadius : 0
                topRightRadius: 0
                bottomLeftRadius: !root.isBottom ? connectedIsolatedBarBg.hugRadius : 0
                bottomRightRadius: 0
                fillets: !root.isBottom ? [
                    {
                        "x": 0,
                        "y": root.frameThickness - 1,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.TopRight
                    },
                    {
                        "x": width - connectedIsolatedBarBg.hugRadius,
                        "y": height,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.TopRight
                    }
                ] : [
                    {
                        "x": 0,
                        "y": height - root.frameThickness - connectedIsolatedBarBg.hugRadius + 1,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.BottomRight
                    },
                    {
                        "x": width - connectedIsolatedBarBg.hugRadius,
                        "y": -connectedIsolatedBarBg.hugRadius,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.BottomRight
                    }
                ]
            }
        }
    }

    // 4. Hugging
    Item {
        id: huggingBarBg

        // Faded once by the shellBackground layer overlaps the frame ring
        visible: root.hasBar && root.isHugging && !root.frameRingVisible
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: !root.isBottom ? parent.top : undefined
        anchors.bottom: root.isBottom ? parent.bottom : undefined
        anchors.leftMargin: root.barInset
        anchors.rightMargin: root.barInset
        anchors.topMargin: !root.isBottom ? root.barInset : 0
        anchors.bottomMargin: root.isBottom ? root.barInset : 0
        height: root.barContentHeight

        transform: Translate {
            y: root.barTranslateY
        }

        Rectangle {
            anchors.fill: parent
            color: Theming.connectedSurface
        }
    }
}
