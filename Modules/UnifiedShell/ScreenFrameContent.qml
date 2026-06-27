import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Core
import qs.Components

Item {
    id: root

    property var targetScreen: null
    property var barWindow: null
    property var drawersWindow: null

    readonly property int _baseThickness: MatusConfig.screenFrameThickness

    property HyprlandMonitor monitor: targetScreen ? Hyprland.monitorFor(targetScreen) : null
    readonly property bool fullscreen: MatusOverlays.isMonitorFullscreen(Hyprland.workspaces.values, monitor ? monitor.name : "")

    readonly property bool barHovered: barWindow && barWindow.reveal
    readonly property bool dockHovered: drawersWindow && drawersWindow.reveal
    readonly property real barRevealProgress: barWindow ? barWindow.revealProgress : 1.0
    readonly property real dockRevealProgress: drawersWindow ? drawersWindow.revealProgress : 0.0

    readonly property bool frameRingVisible: MatusConfig.screenFrameMode === 1 || (MatusConfig.screenFrameMode === 2 && !fullscreen)

    // Base ring visibility progress: 0 when frame hidden, 1 normal, animated on fullscreen hover.
    readonly property real _hoverProgress: {
        if (!frameRingVisible)
            return 0;
        if (fullscreen) {
            if (barHovered || dockHovered)
                return Math.max(barRevealProgress, dockRevealProgress);
            return 0;
        }
        return 1.0;
    }

    // Per-side frame thickness. Left/right/bottom are uniform (base × hover progress).
    // Top: when the connected bar is contained, it REPLACES the top frame strip (the bar
    // IS the top of the frame) — peninsula height tracks the bar, blending back to the
    // base ring as the bar retracts. Waterdrop merges via its own flush pill (no peninsula).
    readonly property real topThickness: {
        if (root.isConnected && root.frameRingVisible)
            return root.barContentHeight * root.barRevealProgress
                 + root._baseThickness * root._hoverProgress * (1.0 - root.barRevealProgress);
        return root._baseThickness * root._hoverProgress;
    }
    readonly property real leftThickness: root._baseThickness * root._hoverProgress
    readonly property real rightThickness: root._baseThickness * root._hoverProgress
    readonly property real bottomThickness: root._baseThickness * root._hoverProgress

    readonly property real innerRadius: {
        if (fullscreen) {
            if (!barHovered && !dockHovered)
                return 0;
            return MatusConfig.screenCornerRadius * Math.max(barRevealProgress, dockRevealProgress);
        }
        return MatusConfig.screenCornerRadius;
    }

    readonly property bool hasBar: {
        if (!barWindow)
            return false;
        if (!barWindow.screen)
            return true;
        return barWindow.screen === targetScreen;
    }

    readonly property int barInset: MatusConfig.screenFrameMode !== 0 ? MatusConfig.screenFrameThickness : 0
    readonly property real barContentHeight: barWindow ? barWindow._contentHeight : 0
    readonly property real barTopPad: barWindow ? barWindow._topPad : 0
    readonly property real barTranslateY: barWindow ? barWindow._revealTranslateY : 0
    // Waterdrop bg uses the same translate as the content so they stay in sync
    // during show/hide animation. (Previously had a separate formula that left a
    // frame-overlap strip pinned — no longer needed since the pill starts at the
    // frame inner edge instead of overlapping the ring.)
    readonly property real waterdropBgTranslateY: barTranslateY
    readonly property bool isFlat: barWindow && barWindow._isFlat
    readonly property bool isWaterdrop: barWindow && barWindow._isWaterdrop
    readonly property bool isConnected: barWindow && barWindow._isConnected
    readonly property color barColor: root.frameRingVisible ? Theming.surfaceContainer : (barWindow ? barWindow._barColor : Theming.surface)

    readonly property real dockWidth: drawersWindow ? drawersWindow.islandWidth : 0
    readonly property real dockHeight: drawersWindow ? drawersWindow.islandHeight : 0
    readonly property real dockBulge: drawersWindow ? drawersWindow.bulge : Theming.radiusLg
    readonly property real dockTranslateY: drawersWindow ? drawersWindow._revealTranslateY : 0
    readonly property real dockRadius: Theming.radiusLg
    readonly property real dockIslandHeight: Math.max(dockRadius + dockBulge, dockHeight)

    Item {
        id: shellBackground

        opacity: MatusConfig.baseTransparency
        anchors.fill: parent

        // === 1. Frame Ring ===
        Rectangle {
            id: frameFill

            anchors.fill: parent
            color: Theming.surfaceContainer
            visible: root.frameRingVisible
            layer.enabled: true
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: frameMask
                maskInverted: true
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }
        }

        Item {
            id: frameMask

            anchors.fill: parent
            visible: false
            layer.enabled: true

            Rectangle {
                x: root.leftThickness
                y: root.topThickness
                width: parent.width - (root.leftThickness + root.rightThickness)
                height: parent.height - (root.topThickness + root.bottomThickness)
                radius: root.innerRadius
                color: "white"
                visible: width > 0 && height > 0
            }

            // Waterdrop notch: cut the full pill height from the frame ring so frameFill
            // has zero pixels behind the entire pill area. Uses conditional dimensions
            // (NOT visible) so the item is always in the render tree — geometry changes
            // propagate through the visible:false parent's layer and trigger texture updates.
            // A visible:false binding would not propagate, causing the mask to be stale on
            // startup (before barWindow loads) and only fix after a manual property change.
            Rectangle {
                readonly property real pillWidth: (parent.width - 2 * root.barInset) * (MatusConfig.barWidth / 100)
                readonly property bool active: root.hasBar && root.isWaterdrop && root.frameRingVisible
                // 1px narrower per side than the pill so the pill's opaque vertical edges
                // overhang the frame's cut edge, covering its texture-softened AA. The
                // pill renders direct + opaque when framed, so the overhang is single
                // coverage (no double-stack line). An exact-width notch leaves a side gap.
                readonly property real notchW: active ? Math.max(0, pillWidth - 2) : 0

                x: (parent.width - notchW) / 2
                y: 0
                width: notchW
                height: active ? root.barContentHeight : 0
                color: "white"
            }
        }

        // === 2. Bar Background ===
        // Flat mode: centered floating capsule (always floating, never peninsular)
        Item {
            id: flatBarBg

            visible: root.hasBar && root.isFlat
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: root.barInset + root.barTopPad
            width: (parent.width - 2 * root.barInset) * (MatusConfig.barWidth / 100)
            height: root.barContentHeight
            transform: Translate {
                y: root.barTranslateY
            }

            Rectangle {
                anchors.fill: parent
                radius: MatusConfig.barFlatRadius
                color: root.barColor
                layer.enabled: true
                layer.smooth: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowBlur: 1.0
                    shadowColor: Qt.rgba(0, 0, 0, 0.5)
                    shadowVerticalOffset: 0
                    shadowHorizontalOffset: 0
                }
            }
        }

        // Waterdrop mode: centered pill that merges INTO the frame ring.
        // The pill starts at y=0 flush with the screen edge, passing through the frame ring.
        // layer.enabled + shadow only when floating (barInset === 0) — when the frame ring
        // is active the pill merges with it and needs no shadow. MultiEffect always allocates
        // padding for shadow geometry even when shadowEnabled:false, which leaks semi-transparent
        // pixels outside the item bounds and causes visible artifacts at partial opacity.
        Item {
            id: waterdropBarBg

            visible: root.hasBar && root.isWaterdrop
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 0
            width: (parent.width - 2 * root.barInset) * (MatusConfig.barWidth / 100)
            height: root.barContentHeight
            transform: Translate {
                y: root.waterdropBgTranslateY
            }

            Item {
                id: waterdropBgGroup

                anchors.fill: parent
                layer.enabled: root.barInset === 0
                layer.smooth: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowBlur: 1.0
                    shadowColor: Qt.rgba(0, 0, 0, 0.5)
                    shadowVerticalOffset: 0
                    shadowHorizontalOffset: 0
                }

                // Flat top (flush with screen edge / hidden behind the frame ring),
                // rounded bottom corners form the waterdrop drop below the frame.
                ClippingRectangle {
                    anchors.fill: parent
                    color: root.barColor
                    topLeftRadius: 0
                    topRightRadius: 0
                    bottomLeftRadius: root.barContentHeight / 2
                    bottomRightRadius: root.barContentHeight / 2
                }
            }

            // Concave swoops right below the frame ring — round the pill's shoulders
            // where it emerges from beneath the top strip (the waterdrop silhouette).
            RoundCorner {
                anchors.top: parent.top
                anchors.topMargin: root.topThickness
                anchors.right: waterdropBgGroup.left
                implicitSize: root.barInset > 0 ? root.barContentHeight / 3 : root.barContentHeight / 2
                corner: RoundCorner.CornerEnum.TopRight
                color: root.barColor
            }

            RoundCorner {
                anchors.top: parent.top
                anchors.topMargin: root.topThickness
                anchors.left: waterdropBgGroup.right
                implicitSize: root.barInset > 0 ? root.barContentHeight / 3 : root.barContentHeight / 2
                corner: RoundCorner.CornerEnum.TopLeft
                color: root.barColor
            }
        }

        // Connected mode: the bar IS the top of the frame ring.
        // When the frame is active the peninsula mask already fills the bar area —
        // this bg is only needed when there's no frame (or containBar is off).
        Item {
            id: connectedBarBg

            visible: root.hasBar && root.isConnected && !root.frameRingVisible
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
                layer.enabled: true
                layer.smooth: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowBlur: 1.0
                    shadowColor: Qt.rgba(0, 0, 0, 0.5)
                    shadowVerticalOffset: 0
                    shadowHorizontalOffset: 0
                }
            }
        }

        // === 3. Dock Background ===
        Item {
            id: islandVisuals

            property real islandRadius: root.dockRadius
            property real bulge: root.dockBulge
            property real islandWidth: root.dockWidth
            property real islandHeight: root.dockIslandHeight

            width: islandWidth + (bulge * 2)
            height: islandHeight
            anchors.bottom: parent.bottom
            // Overlap the frame ring by 1px so the dock's opaque flat bottom covers
            // the frame's texture-softened inner edge (the ring is painted through a
            // MultiEffect mask, so its edge is ~1px AA; an exact touch leaves a hairline
            // gap). Safe now that the dock renders direct + opaque when framed (layer
            // off above) — opaque-over-frame is single coverage, no double-stack line.
            anchors.bottomMargin: root.barInset > 0 ? root.barInset - 1 : 0
            anchors.horizontalCenter: parent.horizontalCenter
            transform: Translate {
                y: root.dockTranslateY
            }

            Item {
                id: islandMask

                anchors.fill: parent
                // Layer + MultiEffect shadow only when floating (no frame). When the
                // frame is active the dock merges with the ring, so render the shapes
                // directly (opaque) — a persistent layer would leak semi-transparent
                // shadow-padding pixels at the bottom junction (the faint line), the
                // same artifact the waterdrop pill avoids at line 206. The former
                // self-mask (maskSource pointing back at this item) was identity, so
                // dropping it is safe; the shadow uses the item's own alpha for its shape.
                layer.smooth: true
                layer.enabled: root.barInset === 0
                antialiasing: true
                layer.effect: MultiEffect {
                    shadowEnabled: true
                    shadowBlur: 1.0
                    shadowColor: Qt.rgba(0, 0, 0, 0.5)
                    shadowVerticalOffset: 0
                    shadowHorizontalOffset: 0
                }

                ClippingRectangle {
                    id: islandMainBody

                    width: islandVisuals.islandWidth
                    height: parent.height
                    anchors.top: parent.top
                    anchors.horizontalCenter: parent.horizontalCenter
                    antialiasing: true
                    color: Theming.surfaceContainer
                    topLeftRadius: islandVisuals.islandRadius
                    topRightRadius: islandVisuals.islandRadius
                    bottomLeftRadius: 0
                    bottomRightRadius: 0
                }

                RoundCorner {
                    corner: RoundCorner.CornerEnum.BottomRight
                    implicitSize: islandVisuals.bulge
                    color: Theming.surfaceContainer
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 0
                    anchors.right: islandMainBody.left
                }

                RoundCorner {
                    corner: RoundCorner.CornerEnum.BottomLeft
                    implicitSize: islandVisuals.bulge
                    color: Theming.surfaceContainer
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 0
                    anchors.left: islandMainBody.right
                }
            }
        }
    }
}
