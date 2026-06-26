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

    readonly property int _baseThickness: Math.max(0, Math.min(MatusConfig.screenFrameThickness, 40))
    readonly property bool _containBar: MatusConfig.screenFrameContainBar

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

    // Visible bar height on the top side (content + hugging bulge).
    readonly property real barExtent: barContentHeight + (isHugging ? barBulge : 0)

    // Peninsula: drop the top mask edge to wrap the bar.
    // Hugging only — waterdrop stays thin and connects to the frame via flush positioning.
    // Flat is strictly floating and never peninsular.
    readonly property real barExpansion: (frameRingVisible && _containBar && isHugging)
        ? Math.round((barExtent + _baseThickness) * barRevealProgress) : 0

    // Per-side frame thickness. Left/right/bottom are uniform (base × hover progress).
    // Top adds barExpansion so the ring deforms into a peninsula around the bar.
    readonly property real topThickness: _baseThickness * _hoverProgress + barExpansion
    readonly property real leftThickness: _baseThickness * _hoverProgress
    readonly property real rightThickness: _baseThickness * _hoverProgress
    readonly property real bottomThickness: _baseThickness * _hoverProgress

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
    readonly property real barBulge: barWindow ? barWindow._bulge : 0
    readonly property real barTopPad: barWindow ? barWindow._topPad : 0
    readonly property real barTranslateY: barWindow ? barWindow._revealTranslateY : 0
    // Waterdrop bg uses the same translate as the content so they stay in sync
    // during show/hide animation. (Previously had a separate formula that left a
    // frame-overlap strip pinned — no longer needed since the pill starts at the
    // frame inner edge instead of overlapping the ring.)
    readonly property real waterdropBgTranslateY: barTranslateY
    readonly property bool isFlat: barWindow && barWindow._isFlat
    readonly property bool isWaterdrop: barWindow && barWindow._isWaterdrop
    readonly property bool isHugging: barWindow && barWindow._isHugging
    readonly property color barColor: root._containBar ? Theming.surfaceContainer : (barWindow ? barWindow._barColor : Theming.surface)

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

        // Waterdrop mode: centered pill that emerges from the frame ring.
        // The pill body starts at the frame inner edge (barInset) — NOT overlapping
        // the frame ring — to avoid double-transparency darkening where two
        // semi-transparent surfaceContainer surfaces stack.
        // Bridging corners at the frame inner edge connect the pill shoulders to
        // the ring, giving the "waterdrop" silhouette.
        Item {
            id: waterdropBarBg

            visible: root.hasBar && root.isWaterdrop
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: 0
            width: (parent.width - 2 * root.barInset) * (MatusConfig.barWidth / 100)
            height: root.barInset + root.barContentHeight
            transform: Translate {
                y: root.waterdropBgTranslateY
            }

            Item {
                id: waterdropBgGroup

                // Pill body starts below the frame ring — no overlap.
                anchors.top: parent.top
                anchors.topMargin: root.barInset
                anchors.left: parent.left
                anchors.right: parent.right
                height: root.barContentHeight
                layer.enabled: true
                layer.smooth: true
                layer.effect: MultiEffect {
                    shadowEnabled: root.barInset === 0
                    shadowBlur: 1.0
                    shadowColor: Qt.rgba(0, 0, 0, 0.5)
                    shadowVerticalOffset: 0
                    shadowHorizontalOffset: 0
                }

                // Capsule: rounded bottom, flat top (top is flush with frame inner edge).
                Rectangle {
                    anchors.fill: parent
                    radius: root.barContentHeight / 2
                    color: root.barColor
                }

                // Flatten the top half so only the bottom shows rounded corners.
                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: root.barContentHeight / 2
                    color: root.barColor
                }
            }

            // Bridging corners at the frame inner edge — connect the pill shoulders to
            // the frame ring sides. Outside the layer (layers clip children to bounds).
            RoundCorner {
                anchors.top: parent.top
                anchors.topMargin: root.barInset
                anchors.right: waterdropBgGroup.left
                implicitSize: root.barContentHeight / 2
                corner: RoundCorner.CornerEnum.TopRight
                color: root.barColor
            }

            RoundCorner {
                anchors.top: parent.top
                anchors.topMargin: root.barInset
                anchors.left: waterdropBgGroup.right
                implicitSize: root.barContentHeight / 2
                corner: RoundCorner.CornerEnum.TopLeft
                color: root.barColor
            }
        }

        // Hugging mode: full-width bar + jelly-drop corner decorators.
        // When the peninsula is active (barExpansion > 0) the frame fill already covers
        // the bar's rect — suppress the shadow so the bar bg doesn't read as a second bar
        // on top of the peninsula. The bulge RoundCorners below the peninsula are still
        // needed to round the transition into the work area.
        Item {
            id: huggingBarBg

            visible: root.hasBar && root.isHugging
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: root._containBar ? 0 : root.barInset
            anchors.rightMargin: root._containBar ? 0 : root.barInset
            anchors.topMargin: root._containBar ? 0 : root.barInset
            height: root.barContentHeight + root.barBulge
            transform: Translate {
                y: root.barTranslateY
            }

            Item {
                id: huggingBgGroup

                anchors.fill: parent
                layer.enabled: true
                layer.smooth: true
                layer.effect: MultiEffect {
                    // Peninsula is active: frame fill already draws the bar's background.
                    // Shadow would make the bar bg appear as a duplicate floating layer.
                    shadowEnabled: root.barExpansion === 0
                    shadowBlur: 1.0
                    shadowColor: Qt.rgba(0, 0, 0, 0.5)
                    shadowVerticalOffset: 0
                    shadowHorizontalOffset: 0
                }

                Rectangle {
                    id: huggingBg

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    height: root.barContentHeight
                    color: root.barColor
                }

                RoundCorner {
                    anchors.top: huggingBg.bottom
                    anchors.left: parent.left
                    implicitSize: root.barBulge
                    color: root.barColor
                    corner: RoundCorner.CornerEnum.TopLeft
                }

                RoundCorner {
                    anchors.top: huggingBg.bottom
                    anchors.right: parent.right
                    implicitSize: root.barBulge
                    color: root.barColor
                    corner: RoundCorner.CornerEnum.TopRight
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
            anchors.bottomMargin: root.barInset
            anchors.horizontalCenter: parent.horizontalCenter
            transform: Translate {
                y: root.dockTranslateY
            }

            Item {
                id: islandMask

                anchors.fill: parent
                layer.smooth: true
                layer.enabled: true
                antialiasing: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: islandMaskTexture
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                    // When the frame is active the dock rests on the frame ring (same
                    // surfaceContainer, same surface). The shadow at the bottom junction
                    // makes them appear as separate surfaces — suppress it.
                    shadowEnabled: root.barInset === 0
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

            ShaderEffectSource {
                id: islandMaskTexture

                sourceItem: islandMask
                hideSource: true
                live: true
            }
        }
    }
}
