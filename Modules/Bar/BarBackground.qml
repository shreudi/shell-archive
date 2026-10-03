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
        opacity: Theming.floatSurfaceOpacity
        anchors.fill: parent

        transform: Translate {
            y: root.barTranslateY
        }

        // Left island
        Rectangle {
            id: leftIslandBg

            visible: root.bar ? root.bar.hasLeftSection : false
            anchors.top: parent.top
            anchors.topMargin: root.barInset + root.barTopPad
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
            anchors.top: parent.top
            anchors.topMargin: root.barInset + root.barTopPad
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
            anchors.top: parent.top
            anchors.topMargin: root.barInset + root.barTopPad
            anchors.right: parent.right
            anchors.rightMargin: root.barInset + (root.bar ? root.bar.islandSideMargin : 0)
            width: root.bar ? root.bar.rightIslandWidth : 0
            height: root.barContentHeight
            radius: MatusConfig.bar.floatRadius
            color: root.barColor
        }
    }

    // Waterdrop mode: centered pill merging into the frame ring flush at y=0.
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
                color: Theming.connectedSurface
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
            y: 0
            height: (root.barContentHeight + connectedIsolatedBarBg.hugRadius + 2) * root.barRevealProgress
            clip: true

            MatusConcavedRect {
                x: root.barInset + (root.bar ? root.bar.islandSideMargin : 0)
                y: 0
                width: (root.bar ? root.bar.leftIslandWidth : 0) + connectedIsolatedBarBg.hugRadius
                height: root.barContentHeight
                color: Theming.connectedSurface
                connectTop: true
                connectLeft: true
                connectRight: true
                bodyX: 0
                bodyWidth: width - connectedIsolatedBarBg.hugRadius
                bottomLeftRadius: 0
                bottomRightRadius: connectedIsolatedBarBg.hugRadius
                fillets: [
                    {
                        "x": width - connectedIsolatedBarBg.hugRadius,
                        "y": root.topThickness - 1,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.TopLeft
                    },
                    {
                        "x": 0,
                        "y": height,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.TopLeft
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
            y: 0
            height: (root.barContentHeight + connectedIsolatedBarBg.hugRadius + 2) * root.barRevealProgress
            clip: true

            MatusConcavedRect {
                anchors.horizontalCenter: parent.horizontalCenter
                y: 0
                width: (root.bar ? root.bar.middleIslandWidth : 0) + 2 * connectedIsolatedBarBg.hugRadius
                height: root.barContentHeight
                color: Theming.connectedSurface
                connectTop: true
                connectLeft: true
                connectRight: true
                bodyX: connectedIsolatedBarBg.hugRadius
                bodyWidth: width - 2 * connectedIsolatedBarBg.hugRadius
                bottomLeftRadius: connectedIsolatedBarBg.hugRadius
                bottomRightRadius: connectedIsolatedBarBg.hugRadius
                fillets: [
                    {
                        "x": 0,
                        "y": root.topThickness - 1,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.TopRight
                    },
                    {
                        "x": width - connectedIsolatedBarBg.hugRadius,
                        "y": root.topThickness - 1,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.TopLeft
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
            y: 0
            height: (root.barContentHeight + connectedIsolatedBarBg.hugRadius + 2) * root.barRevealProgress
            clip: true

            MatusConcavedRect {
                anchors.right: parent.right
                anchors.rightMargin: root.barInset + (root.bar ? root.bar.islandSideMargin : 0)
                y: 0
                width: (root.bar ? root.bar.rightIslandWidth : 0) + connectedIsolatedBarBg.hugRadius
                height: root.barContentHeight
                color: Theming.connectedSurface
                connectTop: true
                connectLeft: true
                connectRight: true
                bodyX: connectedIsolatedBarBg.hugRadius
                bodyWidth: width - connectedIsolatedBarBg.hugRadius
                bottomLeftRadius: connectedIsolatedBarBg.hugRadius
                bottomRightRadius: 0
                fillets: [
                    {
                        "x": 0,
                        "y": root.topThickness - 1,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.TopRight
                    },
                    {
                        "x": width - connectedIsolatedBarBg.hugRadius,
                        "y": height,
                        "size": connectedIsolatedBarBg.hugRadius,
                        "corner": MatusConcavedRect.CornerEnum.TopRight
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
            color: Theming.connectedSurface
        }
    }
}
