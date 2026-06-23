import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Core
import qs.Components

Item {
    id: screenFrame

    property var barWindow: null
    property var drawersWindow: null

    readonly property int _baseThickness: Math.max(0, Math.min(MatusConfig.screenFrameThickness, 40))
    readonly property bool _containBar: MatusConfig.screenFrameContainBar

    Variants {
        model: Quickshell.screens

        Item {
            id: monitorScope

            required property var modelData
            property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
            readonly property bool fullscreen: MatusOverlays.isMonitorFullscreen(Hyprland.workspaces.values, monitorScope.monitor.name)

            readonly property bool barHovered: screenFrame.barWindow && screenFrame.barWindow.reveal
            readonly property bool dockHovered: screenFrame.drawersWindow && screenFrame.drawersWindow.reveal
            readonly property real barRevealProgress: screenFrame.barWindow ? screenFrame.barWindow.revealProgress : 1.0
            readonly property real dockRevealProgress: screenFrame.drawersWindow ? screenFrame.drawersWindow.revealProgress : 0.0

            readonly property bool frameRingVisible: MatusConfig.screenFrameMode === 1 || (MatusConfig.screenFrameMode === 2 && !fullscreen)

            readonly property real effectiveThickness: {
                if (!frameRingVisible)
                    return 0;
                if (fullscreen) {
                    if (barHovered || dockHovered) {
                        var progress = Math.max(barRevealProgress, dockRevealProgress);
                        return screenFrame._baseThickness * progress;
                    }
                    return 0;
                }
                return screenFrame._baseThickness;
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
                if (!screenFrame.barWindow)
                    return false;
                if (!screenFrame.barWindow.screen)
                    return true;
                return screenFrame.barWindow.screen === monitorScope.modelData;
            }

            readonly property int barInset: MatusConfig.screenFrameMode !== 0 ? MatusConfig.screenFrameThickness : 0
            readonly property real barContentHeight: screenFrame.barWindow ? screenFrame.barWindow._contentHeight : 0
            readonly property real barBulge: screenFrame.barWindow ? screenFrame.barWindow._bulge : 0
            readonly property real barTopPad: screenFrame.barWindow ? screenFrame.barWindow._topPad : 0
            readonly property real barTranslateY: screenFrame.barWindow ? screenFrame.barWindow._revealTranslateY : 0
            readonly property bool isFlat: screenFrame.barWindow && screenFrame.barWindow._isFlat
            readonly property bool isWaterdrop: screenFrame.barWindow && screenFrame.barWindow._isWaterdrop
            readonly property bool isHugging: screenFrame.barWindow && screenFrame.barWindow._isHugging
            readonly property color barColor: screenFrame._containBar ? Theming.surfaceContainer : (screenFrame.barWindow ? screenFrame.barWindow._barColor : Theming.surface)

            readonly property real dockWidth: screenFrame.drawersWindow ? screenFrame.drawersWindow.islandWidth : 0
            readonly property real dockHeight: screenFrame.drawersWindow ? screenFrame.drawersWindow.islandHeight : 0
            readonly property real dockBulge: screenFrame.drawersWindow ? screenFrame.drawersWindow.bulge : Theming.radiusLg
            readonly property real dockTranslateY: screenFrame.drawersWindow ? screenFrame.drawersWindow._revealTranslateY : 0
            readonly property real dockRadius: Theming.radiusLg
            readonly property real dockIslandHeight: Math.max(dockRadius + dockBulge, dockHeight)

            PanelWindow {
                id: frameWindow

                screen: monitorScope.modelData
                visible: true
                WlrLayershell.namespace: "matushell:screenframe"
                WlrLayershell.layer: WlrLayer.Top
                color: "transparent"
                exclusionMode: ExclusionMode.Ignore
                mask: Region {
                    item: null
                }

                anchors {
                    top: true
                    bottom: true
                    left: true
                    right: true
                }

                Item {
                    id: shellBackground

                    opacity: MatusConfig.baseTransparency
                    anchors.fill: parent

                    // === 1. Frame Ring ===
                    Rectangle {
                        id: frameFill

                        anchors.fill: parent
                        color: Theming.surfaceContainer
                        visible: monitorScope.frameRingVisible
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
                            x: monitorScope.effectiveThickness
                            y: monitorScope.effectiveThickness
                            width: parent.width - monitorScope.effectiveThickness * 2
                            height: parent.height - monitorScope.effectiveThickness * 2
                            radius: monitorScope.innerRadius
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

                        visible: monitorScope.hasBar && monitorScope.isFlat
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: monitorScope.barInset + monitorScope.barTopPad
                        width: (parent.width - 2 * monitorScope.barInset) * (MatusConfig.barWidth / 100)
                        height: monitorScope.barContentHeight
                        transform: Translate {
                            y: monitorScope.barTranslateY
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: MatusConfig.barFlatRadius
                            color: monitorScope.barColor
                            layer.enabled: true
                            layer.smooth: true
                            layer.effect: barShadowEffect
                        }
                    }

                    // Waterdrop mode: centered pill flush with top bezel + bridging corners
                    Item {
                        id: waterdropBarBg

                        visible: monitorScope.hasBar && monitorScope.isWaterdrop
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: monitorScope.barInset
                        width: (parent.width - 2 * monitorScope.barInset) * (MatusConfig.barWidth / 100)
                        height: monitorScope.barContentHeight
                        transform: Translate {
                            y: monitorScope.barTranslateY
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
                                color: monitorScope.barColor
                            }

                            Rectangle {
                                anchors.top: parent.top
                                anchors.left: parent.left
                                anchors.right: parent.right
                                height: parent.height / 2
                                color: monitorScope.barColor
                            }

                            RoundCorner {
                                anchors.top: parent.top
                                anchors.right: parent.left
                                implicitSize: waterdropPill.radius
                                corner: RoundCorner.CornerEnum.TopRight
                                color: monitorScope.barColor
                            }

                            RoundCorner {
                                anchors.top: parent.top
                                anchors.left: parent.right
                                implicitSize: waterdropPill.radius
                                corner: RoundCorner.CornerEnum.TopLeft
                                color: monitorScope.barColor
                            }
                        }
                    }

                    // Hugging mode: full-width bar + jelly-drop corner decorators
                    Item {
                        id: huggingBarBg

                        visible: monitorScope.hasBar && monitorScope.isHugging
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.leftMargin: screenFrame._containBar ? 0 : monitorScope.barInset
                        anchors.rightMargin: screenFrame._containBar ? 0 : monitorScope.barInset
                        anchors.topMargin: screenFrame._containBar ? 0 : monitorScope.barInset
                        height: monitorScope.barContentHeight + monitorScope.barBulge
                        transform: Translate {
                            y: monitorScope.barTranslateY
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
                                height: monitorScope.barContentHeight
                                color: monitorScope.barColor
                            }

                            RoundCorner {
                                anchors.top: huggingBg.bottom
                                anchors.left: parent.left
                                implicitSize: monitorScope.barBulge
                                color: monitorScope.barColor
                                corner: RoundCorner.CornerEnum.TopLeft
                            }

                            RoundCorner {
                                anchors.top: huggingBg.bottom
                                anchors.right: parent.right
                                implicitSize: monitorScope.barBulge
                                color: monitorScope.barColor
                                corner: RoundCorner.CornerEnum.TopRight
                            }
                        }
                    }

                    // === 3. Dock Background ===
                    Item {
                        id: islandVisuals

                        property real islandRadius: monitorScope.dockRadius
                        property real bulge: monitorScope.dockBulge
                        property real islandWidth: monitorScope.dockWidth
                        property real islandHeight: monitorScope.dockIslandHeight

                        width: islandWidth + (bulge * 2)
                        height: islandHeight + 100
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: -100
                        anchors.horizontalCenter: parent.horizontalCenter
                        transform: Translate {
                            y: monitorScope.dockTranslateY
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
        }
    }
}
