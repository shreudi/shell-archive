pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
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
            return false

        if (!bar.screen)
            return true

        return bar.screen === targetScreen
    }
    readonly property bool isBottom: bar ? bar.isBottom : (MatusConfig.bar.position === "bottom")
    readonly property bool isVertical: bar ? bar.isVertical : false
    readonly property bool isLeftBar: bar ? bar.isLeftBar : false
    readonly property bool isRightBar: bar ? bar.isRightBar : false
    readonly property int barInset: MatusConfig.bar.mode === "connected" ? MatusConfig.bar.connectedFrameThickness : 0
    readonly property real barContentHeight: bar ? bar.contentHeight : 0
    readonly property real barWidth: bar ? bar.barWidth : 0
    readonly property real barLength: bar ? bar.barLength : 0
    readonly property real barContentWidth: bar ? bar.contentWidth : 0
    readonly property real barTopPad: bar ? (isBottom ? bar.bottomPad : bar.topPad) : 0
    readonly property real barSidePad: bar ? (isLeftBar ? bar.leftPad : bar.rightPad) : 0
    readonly property real barTranslateY: bar ? bar.revealTranslateY : 0
    readonly property real barTranslateX: bar ? bar.revealTranslateX : 0
    readonly property real barOffsetX: bar ? bar.orientationOffsetX : 0
    readonly property real barOffsetY: bar ? bar.orientationOffsetY : 0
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
        x: root.isVertical ? (root.isLeftBar ? (root.barInset + root.barSidePad) : (parent.width - width - (root.barInset + root.barSidePad))) : ((parent.width - width) / 2)
        y: root.isVertical ? ((parent.height - height) / 2) : (!root.isBottom ? (root.barInset + root.barTopPad) : (parent.height - height - (root.barInset + root.barTopPad)))
        width: root.isVertical ? root.barContentWidth : root.barWidth
        height: root.isVertical ? root.barLength : root.barContentHeight

        transform: Translate {
            x: root.isVertical ? (root.barTranslateX + root.barOffsetX) : root.barOffsetX
            y: root.isVertical ? root.barOffsetY : root.barTranslateY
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
            x: root.isVertical ? (root.barTranslateX + root.barOffsetX) : root.barOffsetX
            y: root.isVertical ? root.barOffsetY : root.barTranslateY
        }

        // Top island (left section)
        Rectangle {
            id: leftIslandBg

            visible: root.bar ? root.bar.hasLeftSection : false
            x: root.isVertical ? (root.isLeftBar ? (root.barInset + root.barSidePad) : (parent.width - width - (root.barInset + root.barSidePad))) : (root.barInset + (root.bar ? root.bar.islandSideMargin : 0))
            y: root.isVertical ? (root.barInset + (root.bar ? root.bar.islandSideMargin : 0)) : (!root.isBottom ? (root.barInset + root.barTopPad) : (parent.height - height - (root.barInset + root.barTopPad)))
            width: root.isVertical ? root.barContentWidth : (root.bar ? root.bar.leftIslandWidth : 0)
            height: root.isVertical ? (root.bar ? root.bar.leftIslandHeight : 0) : root.barContentHeight
            radius: MatusConfig.bar.floatRadius
            color: root.barColor
        }

        // Middle island
        Rectangle {
            id: middleIslandBg

            visible: root.bar ? root.bar.hasMiddleSection : false
            x: root.isVertical ? (root.isLeftBar ? (root.barInset + root.barSidePad) : (parent.width - width - (root.barInset + root.barSidePad))) : ((parent.width - width) / 2)
            y: root.isVertical ? ((parent.height - height) / 2) : (!root.isBottom ? (root.barInset + root.barTopPad) : (parent.height - height - (root.barInset + root.barTopPad)))
            width: root.isVertical ? root.barContentWidth : (root.bar ? root.bar.middleIslandWidth : 0)
            height: root.isVertical ? (root.bar ? root.bar.middleIslandHeight : 0) : root.barContentHeight
            radius: MatusConfig.bar.floatRadius
            color: root.barColor
        }

        // Bottom island (right section)
        Rectangle {
            id: rightIslandBg

            visible: root.bar ? root.bar.hasRightSection : false
            x: root.isVertical ? (root.isLeftBar ? (root.barInset + root.barSidePad) : (parent.width - width - (root.barInset + root.barSidePad))) : (parent.width - width - (root.barInset + (root.bar ? root.bar.islandSideMargin : 0)))
            y: root.isVertical ? (parent.height - height - (root.barInset + (root.bar ? root.bar.islandSideMargin : 0))) : (!root.isBottom ? (root.barInset + root.barTopPad) : (parent.height - height - (root.barInset + root.barTopPad)))
            width: root.isVertical ? root.barContentWidth : (root.bar ? root.bar.rightIslandWidth : 0)
            height: root.isVertical ? (root.bar ? root.bar.rightIslandHeight : 0) : root.barContentHeight
            radius: MatusConfig.bar.floatRadius
            color: root.barColor
        }
    }

    // Waterdrop mode: centered pill merging into the frame ring.
    Item {
        id: waterdropBarBgContainer

        visible: root.hasBar && root.isWaterdrop
        // Faded once by the shellBackground layer — fading here double-blends the
        // connect bleeds into dark 1px junction seams
        anchors.fill: parent

        transform: Translate {
            x: root.isVertical ? 0 : root.barOffsetX
            y: root.isVertical ? root.barOffsetY : 0
        }

        Item {
            id: waterdropBarClip

            readonly property real cornerSize: MatusConfig.bar.roundCornerSize
            readonly property real pillWidth: root.isVertical ? root.barLength + 2 : root.barWidth + 2

            width: root.isVertical ? ((root.barContentHeight + cornerSize) * root.barRevealProgress) : (pillWidth + 2 * cornerSize)
            // add cornerSize padding so bottom/top rounded corners aren't clipped by FBO boundaries when fully revealed
            height: root.isVertical ? (pillWidth + 2 * cornerSize) : ((root.barContentHeight + cornerSize) * root.barRevealProgress)
            x: root.isVertical ? (root.isLeftBar ? 0 : (parent.width - width)) : ((parent.width - width) / 2)
            y: root.isVertical ? ((parent.height - height) / 2) : (!root.isBottom ? 0 : (parent.height - height))
            // same as drawer use clipping to hide it
            clip: true

            // Full concaved card pinned at the edge of the animated clip —
            // the shape never moves. The clipping hides it when hiding.
            MatusConcavedRect {
                x: root.isVertical ? (root.isLeftBar ? 0 : (parent.width - width)) : 0
                y: root.isVertical ? 0 : (!root.isBottom ? 0 : (parent.height - height))
                width: root.isVertical ? root.barContentHeight : parent.width
                height: root.isVertical ? parent.height : root.barContentHeight
                color: Theming.connectedSurface
                connectTop: root.isVertical ? false : !root.isBottom
                connectBottom: root.isVertical ? false : root.isBottom
                connectLeft: root.isVertical ? root.isLeftBar : true
                connectRight: root.isVertical ? root.isRightBar : true
                bodyX: root.isVertical ? 0 : waterdropBarClip.cornerSize
                bodyY: root.isVertical ? waterdropBarClip.cornerSize : 0
                bodyWidth: root.isVertical ? width : (width - 2 * waterdropBarClip.cornerSize)
                bodyHeight: root.isVertical ? (height - 2 * waterdropBarClip.cornerSize) : height
                bottomLeftRadius: root.isVertical ? (root.isRightBar ? waterdropBarClip.cornerSize : 0) : (!root.isBottom ? waterdropBarClip.cornerSize : 0)
                bottomRightRadius: root.isVertical ? (root.isLeftBar ? waterdropBarClip.cornerSize : 0) : (!root.isBottom ? waterdropBarClip.cornerSize : 0)
                topLeftRadius: root.isVertical ? (root.isRightBar ? waterdropBarClip.cornerSize : 0) : (root.isBottom ? waterdropBarClip.cornerSize : 0)
                topRightRadius: root.isVertical ? (root.isLeftBar ? waterdropBarClip.cornerSize : 0) : (root.isBottom ? waterdropBarClip.cornerSize : 0)
                fillets: {
                    if (waterdropBarClip.cornerSize <= 0)
                        return []
                    if (root.isVertical) {
                        const r = waterdropBarClip.cornerSize
                        const t = root.frameThickness
                        const fx = root.isLeftBar ? (t - 1) : (width - t - r + 1)
                        return [
                            {
                                "x": fx,
                                "y": 0,
                                "size": r,
                                "corner": root.isLeftBar ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                            },
                            {
                                "x": fx,
                                "y": height - r,
                                "size": r,
                                "corner": root.isLeftBar ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                            }
                        ]
                    }
                    return !root.isBottom ? [
                        {
                            "x": 0,
                            "y": root.frameThickness - 1,
                            "size": waterdropBarClip.cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.TopRight
                        },
                        {
                            "x": width - waterdropBarClip.cornerSize,
                            "y": root.frameThickness - 1,
                            "size": waterdropBarClip.cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.TopLeft
                        }
                    ] : [
                        {
                            "x": 0,
                            "y": height - root.frameThickness - waterdropBarClip.cornerSize + 1,
                            "size": waterdropBarClip.cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.BottomRight
                        },
                        {
                            "x": width - waterdropBarClip.cornerSize,
                            "y": height - root.frameThickness - waterdropBarClip.cornerSize + 1,
                            "size": waterdropBarClip.cornerSize,
                            "corner": MatusConcavedRect.CornerEnum.BottomLeft
                        }
                    ]
                }
            }
        }
    }

    // 3. Connected Isolated
    Item {
        id: connectedIsolatedBarBg

        readonly property real cornerSize: MatusConfig.bar.roundCornerSize

        visible: root.hasBar && root.isConnectedIsolated
        anchors.fill: parent

        transform: Translate {
            x: root.isVertical ? 0 : root.barOffsetX
            y: root.isVertical ? root.barOffsetY : 0
        }

        // Top island (left section)
        Item {
            id: leftIslandClip

            visible: root.bar ? root.bar.hasLeftSection : false
            x: root.isVertical ? (root.isLeftBar ? 0 : (parent.width - width)) : 0
            y: root.isVertical ? (root.barInset + (root.bar ? root.bar.islandSideMargin : 0)) : (!root.isBottom ? 0 : (parent.height - height))
            width: root.isVertical ? ((root.barContentHeight + connectedIsolatedBarBg.cornerSize + 2) * root.barRevealProgress) : parent.width
            height: root.isVertical ? ((root.bar ? root.bar.leftIslandHeight : 0) + connectedIsolatedBarBg.cornerSize) : ((root.barContentHeight + connectedIsolatedBarBg.cornerSize + 2) * root.barRevealProgress)
            clip: true

            MatusConcavedRect {
                x: root.isVertical ? (root.isLeftBar ? 0 : (parent.width - width)) : (root.barInset + (root.bar ? root.bar.islandSideMargin : 0))
                y: root.isVertical ? 0 : (!root.isBottom ? 0 : (parent.height - height))
                width: root.isVertical ? (root.barContentHeight + connectedIsolatedBarBg.cornerSize) : ((root.bar ? root.bar.leftIslandWidth : 0) + connectedIsolatedBarBg.cornerSize)
                height: root.isVertical ? parent.height : root.barContentHeight
                color: Theming.connectedSurface
                connectTop: root.isVertical ? false : !root.isBottom
                connectBottom: root.isVertical ? false : root.isBottom
                connectLeft: root.isVertical ? root.isLeftBar : true
                connectRight: root.isVertical ? root.isRightBar : true
                bodyX: root.isVertical ? (root.isLeftBar ? 0 : connectedIsolatedBarBg.cornerSize) : 0
                bodyY: root.isVertical ? 0 : 0
                bodyWidth: root.isVertical ? (width - connectedIsolatedBarBg.cornerSize) : (width - connectedIsolatedBarBg.cornerSize)
                bodyHeight: root.isVertical ? (height - connectedIsolatedBarBg.cornerSize) : height
                topLeftRadius: root.isVertical ? (root.isRightBar ? connectedIsolatedBarBg.cornerSize : 0) : 0
                topRightRadius: root.isVertical ? 0 : (root.isBottom ? connectedIsolatedBarBg.cornerSize : 0)
                bottomLeftRadius: root.isVertical ? (root.isRightBar ? connectedIsolatedBarBg.cornerSize : 0) : 0
                bottomRightRadius: root.isVertical ? (root.isLeftBar ? connectedIsolatedBarBg.cornerSize : 0) : (!root.isBottom ? connectedIsolatedBarBg.cornerSize : 0)
                fillets: connectedIsolatedBarBg.cornerSize <= 0 ? [] : (root.isVertical ? [
                        {
                            "x": root.isLeftBar ? (root.frameThickness - 1) : (width - root.frameThickness - connectedIsolatedBarBg.cornerSize + 1),
                            "y": height - connectedIsolatedBarBg.cornerSize,
                            "size": connectedIsolatedBarBg.cornerSize,
                            "corner": root.isLeftBar ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                        },
                        {
                            "x": root.isLeftBar ? (width - connectedIsolatedBarBg.cornerSize) : 0,
                            "y": 0,
                            "size": connectedIsolatedBarBg.cornerSize,
                            "corner": root.isLeftBar ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                        }
                    ] : (!root.isBottom ? [
                            {
                                "x": width - connectedIsolatedBarBg.cornerSize,
                                "y": root.frameThickness - 1,
                                "size": connectedIsolatedBarBg.cornerSize,
                                "corner": MatusConcavedRect.CornerEnum.TopLeft
                            },
                            {
                                "x": 0,
                                "y": height,
                                "size": connectedIsolatedBarBg.cornerSize,
                                "corner": MatusConcavedRect.CornerEnum.TopLeft
                            }
                        ] : [
                            {
                                "x": width - connectedIsolatedBarBg.cornerSize,
                                "y": height - root.frameThickness - connectedIsolatedBarBg.cornerSize + 1,
                                "size": connectedIsolatedBarBg.cornerSize,
                                "corner": MatusConcavedRect.CornerEnum.BottomLeft
                            },
                            {
                                "x": 0,
                                "y": -connectedIsolatedBarBg.cornerSize,
                                "size": connectedIsolatedBarBg.cornerSize,
                                "corner": MatusConcavedRect.CornerEnum.BottomLeft
                            }
                        ]))
            }
        }

        // Middle island
        Item {
            id: middleIslandClip

            visible: root.bar ? root.bar.hasMiddleSection : false
            x: root.isVertical ? (root.isLeftBar ? 0 : (parent.width - width)) : 0
            y: root.isVertical ? ((parent.height - height) / 2) : (!root.isBottom ? 0 : (parent.height - height))
            width: root.isVertical ? ((root.barContentHeight + connectedIsolatedBarBg.cornerSize + 2) * root.barRevealProgress) : parent.width
            height: root.isVertical ? ((root.bar ? root.bar.middleIslandHeight : 0) + 2 * connectedIsolatedBarBg.cornerSize) : ((root.barContentHeight + connectedIsolatedBarBg.cornerSize + 2) * root.barRevealProgress)
            clip: true

            MatusConcavedRect {
                x: root.isVertical ? (root.isLeftBar ? 0 : (parent.width - width)) : ((parent.width - width) / 2)
                y: root.isVertical ? 0 : (!root.isBottom ? 0 : (parent.height - height))
                width: root.isVertical ? (root.barContentHeight + 2 * connectedIsolatedBarBg.cornerSize) : ((root.bar ? root.bar.middleIslandWidth : 0) + 2 * connectedIsolatedBarBg.cornerSize)
                height: root.isVertical ? parent.height : root.barContentHeight
                color: Theming.connectedSurface
                connectTop: root.isVertical ? false : !root.isBottom
                connectBottom: root.isVertical ? false : root.isBottom
                connectLeft: root.isVertical ? root.isLeftBar : true
                connectRight: root.isVertical ? root.isRightBar : true
                bodyX: root.isVertical ? (root.isLeftBar ? 0 : connectedIsolatedBarBg.cornerSize) : connectedIsolatedBarBg.cornerSize
                bodyY: root.isVertical ? connectedIsolatedBarBg.cornerSize : 0
                bodyWidth: root.isVertical ? (width - 2 * connectedIsolatedBarBg.cornerSize) : (width - 2 * connectedIsolatedBarBg.cornerSize)
                bodyHeight: root.isVertical ? (height - 2 * connectedIsolatedBarBg.cornerSize) : height
                topLeftRadius: root.isVertical ? (root.isRightBar ? connectedIsolatedBarBg.cornerSize : 0) : (root.isBottom ? connectedIsolatedBarBg.cornerSize : 0)
                topRightRadius: root.isVertical ? (root.isLeftBar ? connectedIsolatedBarBg.cornerSize : 0) : (root.isBottom ? connectedIsolatedBarBg.cornerSize : 0)
                bottomLeftRadius: root.isVertical ? (root.isRightBar ? connectedIsolatedBarBg.cornerSize : 0) : (!root.isBottom ? connectedIsolatedBarBg.cornerSize : 0)
                bottomRightRadius: root.isVertical ? (root.isLeftBar ? connectedIsolatedBarBg.cornerSize : 0) : (!root.isBottom ? connectedIsolatedBarBg.cornerSize : 0)
                fillets: connectedIsolatedBarBg.cornerSize <= 0 ? [] : (root.isVertical ? [
                        {
                            "x": root.isLeftBar ? (root.frameThickness - 1) : (width - root.frameThickness - connectedIsolatedBarBg.cornerSize + 1),
                            "y": 0,
                            "size": connectedIsolatedBarBg.cornerSize,
                            "corner": root.isLeftBar ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                        },
                        {
                            "x": root.isLeftBar ? (root.frameThickness - 1) : (width - root.frameThickness - connectedIsolatedBarBg.cornerSize + 1),
                            "y": height - connectedIsolatedBarBg.cornerSize,
                            "size": connectedIsolatedBarBg.cornerSize,
                            "corner": root.isLeftBar ? MatusConcavedRect.CornerEnum.TopLeft : MatusConcavedRect.CornerEnum.TopRight
                        }
                    ] : (!root.isBottom ? [
                            {
                                "x": 0,
                                "y": root.frameThickness - 1,
                                "size": connectedIsolatedBarBg.cornerSize,
                                "corner": MatusConcavedRect.CornerEnum.TopRight
                            },
                            {
                                "x": width - connectedIsolatedBarBg.cornerSize,
                                "y": root.frameThickness - 1,
                                "size": connectedIsolatedBarBg.cornerSize,
                                "corner": MatusConcavedRect.CornerEnum.TopLeft
                            }
                        ] : [
                            {
                                "x": 0,
                                "y": height - root.frameThickness - connectedIsolatedBarBg.cornerSize + 1,
                                "size": connectedIsolatedBarBg.cornerSize,
                                "corner": MatusConcavedRect.CornerEnum.BottomRight
                            },
                            {
                                "x": width - connectedIsolatedBarBg.cornerSize,
                                "y": height - root.frameThickness - connectedIsolatedBarBg.cornerSize + 1,
                                "size": connectedIsolatedBarBg.cornerSize,
                                "corner": MatusConcavedRect.CornerEnum.BottomLeft
                            }
                        ]))
            }
        }

        // Bottom island (right section)
        Item {
            id: rightIslandClip

            visible: root.bar ? root.bar.hasRightSection : false
            x: root.isVertical ? (root.isLeftBar ? 0 : (parent.width - width)) : 0
            y: root.isVertical ? (parent.height - height - (root.barInset + (root.bar ? root.bar.islandSideMargin : 0))) : (!root.isBottom ? 0 : (parent.height - height))
            width: root.isVertical ? ((root.barContentHeight + connectedIsolatedBarBg.cornerSize + 2) * root.barRevealProgress) : parent.width
            height: root.isVertical ? ((root.bar ? root.bar.rightIslandHeight : 0) + connectedIsolatedBarBg.cornerSize) : ((root.barContentHeight + connectedIsolatedBarBg.cornerSize + 2) * root.barRevealProgress)
            clip: true

            MatusConcavedRect {
                x: root.isVertical ? (root.isLeftBar ? 0 : (parent.width - width)) : (parent.width - width - (root.barInset + (root.bar ? root.bar.islandSideMargin : 0)))
                y: root.isVertical ? 0 : (!root.isBottom ? 0 : (parent.height - height))
                width: root.isVertical ? (root.barContentHeight + connectedIsolatedBarBg.cornerSize) : ((root.bar ? root.bar.rightIslandWidth : 0) + connectedIsolatedBarBg.cornerSize)
                height: root.isVertical ? parent.height : root.barContentHeight
                color: Theming.connectedSurface
                connectTop: root.isVertical ? false : !root.isBottom
                connectBottom: root.isVertical ? false : root.isBottom
                connectLeft: root.isVertical ? root.isLeftBar : true
                connectRight: root.isVertical ? root.isRightBar : true
                bodyX: root.isVertical ? (root.isLeftBar ? 0 : connectedIsolatedBarBg.cornerSize) : connectedIsolatedBarBg.cornerSize
                bodyY: root.isVertical ? connectedIsolatedBarBg.cornerSize : 0
                bodyWidth: root.isVertical ? (width - connectedIsolatedBarBg.cornerSize) : (width - connectedIsolatedBarBg.cornerSize)
                bodyHeight: root.isVertical ? (height - connectedIsolatedBarBg.cornerSize) : height
                topLeftRadius: root.isVertical ? (root.isRightBar ? connectedIsolatedBarBg.cornerSize : 0) : (root.isBottom ? connectedIsolatedBarBg.cornerSize : 0)
                topRightRadius: root.isVertical ? (root.isLeftBar ? connectedIsolatedBarBg.cornerSize : 0) : 0
                bottomLeftRadius: root.isVertical ? (root.isRightBar ? connectedIsolatedBarBg.cornerSize : 0) : (!root.isBottom ? connectedIsolatedBarBg.cornerSize : 0)
                bottomRightRadius: 0
                fillets: connectedIsolatedBarBg.cornerSize <= 0 ? [] : (root.isVertical ? [
                        {
                            "x": root.isLeftBar ? (root.frameThickness - 1) : (width - root.frameThickness - connectedIsolatedBarBg.cornerSize + 1),
                            "y": 0,
                            "size": connectedIsolatedBarBg.cornerSize,
                            "corner": root.isLeftBar ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                        },
                        {
                            "x": root.isLeftBar ? (width - connectedIsolatedBarBg.cornerSize) : 0,
                            "y": height - connectedIsolatedBarBg.cornerSize,
                            "size": connectedIsolatedBarBg.cornerSize,
                            "corner": root.isLeftBar ? MatusConcavedRect.CornerEnum.BottomLeft : MatusConcavedRect.CornerEnum.BottomRight
                        }
                    ] : (!root.isBottom ? [
                            {
                                "x": 0,
                                "y": root.frameThickness - 1,
                                "size": connectedIsolatedBarBg.cornerSize,
                                "corner": MatusConcavedRect.CornerEnum.TopRight
                            },
                            {
                                "x": width - connectedIsolatedBarBg.cornerSize,
                                "y": height,
                                "size": connectedIsolatedBarBg.cornerSize,
                                "corner": MatusConcavedRect.CornerEnum.TopRight
                            }
                        ] : [
                            {
                                "x": 0,
                                "y": height - root.frameThickness - connectedIsolatedBarBg.cornerSize + 1,
                                "size": connectedIsolatedBarBg.cornerSize,
                                "corner": MatusConcavedRect.CornerEnum.BottomRight
                            },
                            {
                                "x": width - connectedIsolatedBarBg.cornerSize,
                                "y": -connectedIsolatedBarBg.cornerSize,
                                "size": connectedIsolatedBarBg.cornerSize,
                                "corner": MatusConcavedRect.CornerEnum.BottomRight
                            }
                        ]))
            }
        }
    }

    // 4. Hugging
    Item {
        id: huggingBarBg

        // Faded once by the shellBackground layer overlaps the frame ring
        visible: root.hasBar && root.isHugging && !root.frameRingVisible
        x: root.isVertical ? (root.isLeftBar ? root.barInset : (parent.width - width - root.barInset)) : root.barInset
        y: root.isVertical ? root.barInset : (!root.isBottom ? root.barInset : (parent.height - height - root.barInset))
        width: root.isVertical ? root.barContentHeight : (parent.width - 2 * root.barInset)
        height: root.isVertical ? (parent.height - 2 * root.barInset) : root.barContentHeight

        transform: Translate {
            x: root.isVertical ? (root.barTranslateX + root.barOffsetX) : root.barOffsetX
            y: root.isVertical ? root.barOffsetY : root.barTranslateY
        }

        Rectangle {
            anchors.fill: parent
            color: Theming.connectedSurface
        }
    }
}
