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

    readonly property real effectiveThickness: {
        if (!frameRingVisible)
            return 0;
        if (fullscreen) {
            if (barHovered || dockHovered) {
                var progress = Math.max(barRevealProgress, dockRevealProgress);
                return root._baseThickness * progress;
            }
            return 0;
        }
        return root._baseThickness;
    }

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
                x: root.effectiveThickness
                y: root.effectiveThickness
                width: parent.width - root.effectiveThickness * 2
                height: parent.height - root.effectiveThickness * 2
                radius: root.innerRadius
                color: "white"
                visible: width > 0 && height > 0
            }
        }

        // === 2. Bar Background ===
        Component {
            id: barShadowEffect

            MultiEffect {
                shadowEnabled: true
                shadowBlur: 1.0
                shadowColor: Qt.rgba(0, 0, 0, 0.5)
                shadowVerticalOffset: 0
                shadowHorizontalOffset: 0
            }
        }

        // Flat mode: centered floating capsule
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
                layer.effect: barShadowEffect
            }
        }

        // Waterdrop mode: centered pill flush with top bezel + bridging corners
        Item {
            id: waterdropBarBg

            visible: root.hasBar && root.isWaterdrop
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: root.barInset
            width: (parent.width - 2 * root.barInset) * (MatusConfig.barWidth / 100)
            height: root.barContentHeight
            transform: Translate {
                y: root.barTranslateY
            }

            Item {
                id: waterdropBgGroup

                anchors.fill: parent
                layer.enabled: true
                layer.smooth: true
                layer.effect: barShadowEffect

                Rectangle {
                    id: waterdropPill

                    anchors.fill: parent
                    radius: height / 2
                    color: root.barColor
                }

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    height: parent.height / 2
                    color: root.barColor
                }

                RoundCorner {
                    anchors.top: parent.top
                    anchors.right: parent.left
                    implicitSize: waterdropPill.radius
                    corner: RoundCorner.CornerEnum.TopRight
                    color: root.barColor
                }

                RoundCorner {
                    anchors.top: parent.top
                    anchors.left: parent.right
                    implicitSize: waterdropPill.radius
                    corner: RoundCorner.CornerEnum.TopLeft
                    color: root.barColor
                }
            }
        }

        // Hugging mode: full-width bar + jelly-drop corner decorators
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
                layer.effect: barShadowEffect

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
            height: islandHeight + 100
            anchors.bottom: parent.bottom
            anchors.bottomMargin: -100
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
                    anchors.bottomMargin: 100
                    anchors.right: islandMainBody.left
                }

                Rectangle {
                    antialiasing: true
                    width: islandVisuals.bulge
                    height: 100
                    color: Theming.surfaceContainer
                    anchors.bottom: parent.bottom
                    anchors.right: islandMainBody.left
                }

                RoundCorner {
                    corner: RoundCorner.CornerEnum.BottomLeft
                    implicitSize: islandVisuals.bulge
                    color: Theming.surfaceContainer
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 100
                    anchors.left: islandMainBody.right
                }

                Rectangle {
                    antialiasing: true
                    width: islandVisuals.bulge
                    height: 100
                    color: Theming.surfaceContainer
                    anchors.bottom: parent.bottom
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
