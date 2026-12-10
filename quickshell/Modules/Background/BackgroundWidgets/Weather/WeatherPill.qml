pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Background.BackgroundWidgets.Components

// Material 3 Expressive Weather Pill desktop widget:
// Compact circular/pill tile supporting Material, Ambient Glass, and Liquid Frosted Bokeh Blur,
// all masked to the organic MaterialShape.Shape.Pill.
BackgroundWidgetRoot {
    id: root

    // --- Local State ---
    readonly property var cfg: MatusConfig.backgroundWidgets.weather.pill
    readonly property string style: root.cfg.style || "material"
    readonly property bool isMaterial: root.style === "material"
    readonly property bool isBlur: root.style === "blur"
    readonly property bool isGlass: root.style === "glass"

    // Colors (matugen roles picked by config; on-colors follow the M3 pairing)
    readonly property color bgColor: Theming.roleColor(root.cfg.backgroundColor)
    readonly property color accentColor: Theming.roleColor(root.cfg.accentColor)
    readonly property color accentColorOn: Theming.roleOnColor(root.cfg.accentColor)

    // --- Screen & Canvas Coordinate Tracking (for real-time blur wallpaper alignment) ---
    readonly property real screenWidth: root.Window.window ? root.Window.window.width : Screen.width
    readonly property real screenHeight: root.Window.window ? root.Window.window.height : Screen.height

    readonly property string wallpaperSource: MatusWallpaperService.stillImageUrl

    // --- Layout & Geometry ---

    widgetScale: MatusConfig.backgroundWidgets.weather.pill.scale ?? 1.0

    implicitWidth: 240
    implicitHeight: 240
    width: implicitWidth
    height: implicitHeight

    opacity: 0.0
    scale: 0.9

    Component.onCompleted: {
        Qt.callLater(popAnim.start)
    }

    PopAnim {
        id: popAnim

        target: root
    }

    // =========================================================================
    // Style Backdrops (lazy-loaded so Material mode allocates 0 mask/blur FBOs)
    // =========================================================================

    Loader {
        anchors.fill: parent
        sourceComponent: root.isMaterial ? materialBackdrop : (root.isBlur ? blurBackdrop : glassBackdrop)
    }

    // 1. Solid Material Pill
    Component {
        id: materialBackdrop

        MaterialShape {
            shape: MaterialShape.Shape.Pill
            color: root.bgColor
        }
    }

    // 2. Liquid Frosted Bokeh Blur Backdrop (masked to Material Pill shape)
    Component {
        id: blurBackdrop

        Item {
            id: blurRoot

            MaterialShape {
                id: pillShapeMask

                anchors.fill: parent
                visible: false
                layer.enabled: true
                layer.smooth: true
                layer.textureSize: Qt.size(Math.round(blurRoot.width * root.renderScale), Math.round(blurRoot.height * root.renderScale))
                shape: MaterialShape.Shape.Pill
                color: "black"
            }

            Item {
                anchors.fill: parent
                layer.enabled: true
                layer.smooth: true
                layer.textureSize: Qt.size(Math.round(blurRoot.width * root.renderScale), Math.round(blurRoot.height * root.renderScale))
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: pillShapeMask
                    maskSpreadAtMin: 1
                    maskThresholdMin: 0.5
                }

                MatusDitherBlur {
                    anchors.fill: parent
                    cornerRadius: 0
                    canvasX: root.visualCanvasX
                    canvasY: root.visualCanvasY
                    screenWidth: root.screenWidth
                    screenHeight: root.screenHeight
                    visualScale: root.effectiveScale
                }
            }
        }
    }

    // 3. Ambient Glass Backdrop Container (masked to Material Pill shape)
    Component {
        id: glassBackdrop

        Item {
            id: glassRoot

            MaterialShape {
                id: pillShapeMask

                anchors.fill: parent
                visible: false
                layer.enabled: true
                layer.smooth: true
                layer.textureSize: Qt.size(Math.round(glassRoot.width * root.renderScale), Math.round(glassRoot.height * root.renderScale))
                shape: MaterialShape.Shape.Pill
                color: "black"
            }

            Item {
                anchors.fill: parent
                layer.enabled: true
                layer.smooth: true
                layer.textureSize: Qt.size(Math.round(glassRoot.width * root.renderScale), Math.round(glassRoot.height * root.renderScale))
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: pillShapeMask
                    maskSpreadAtMin: 1
                    maskThresholdMin: 0.5
                }

                // Ambient blurred wallpaper image source
                Image {
                    id: bgSource

                    anchors.fill: parent
                    source: root.wallpaperSource
                    sourceSize: Qt.size(480, 480)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    visible: false
                }

                // MultiEffect GPU ambient blur layer
                MultiEffect {
                    anchors.fill: parent
                    source: bgSource
                    blurEnabled: true
                    blur: 1.0
                    saturation: 0.25
                    brightness: -0.20
                    visible: root.wallpaperSource !== ""
                    opacity: 0.65
                }

                // Ambient surface tint
                Rectangle {
                    anchors.fill: parent
                    color: Theming.withAlpha(Theming.surfaceContainer, root.wallpaperSource !== "" ? 0.70 : 0.95)
                }

                // Glass glare specular gradient overlay
                Rectangle {
                    anchors.fill: parent
                    border.width: 1
                    border.color: Theming.withAlpha(Theming.primary, 0.18)
                    gradient: Gradient {
                        GradientStop {
                            position: 0.0
                            color: Theming.withAlpha("#ffffff", Theming.isDark ? 0.14 : 0.30)
                        }
                        GradientStop {
                            position: 0.40
                            color: Theming.withAlpha("#ffffff", Theming.isDark ? 0.03 : 0.08)
                        }
                        GradientStop {
                            position: 1.0
                            color: "transparent"
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Foreground Weather Pill Content
    // =========================================================================

    // Temperature Text (top-right)
    MatusText {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: 36
        anchors.topMargin: 42
        text: MatusWeatherService.temperature.replace("°C", "°").replace("°F", "°")
        color: root.accentColor
        size: 76
        axes: ({
                "wght": 700,
                "wdth": 100
            })
        z: 1
    }

    // Condition icon — Cookie9 disc, bottom-left
    MaterialShape {
        width: 100
        height: 100

        anchors {
            left: parent.left
            bottom: parent.bottom
            margins: 24
        }

        shape: MaterialShape.Shape.Cookie9Sided
        color: root.accentColor

        MatusIcon {
            anchors.centerIn: parent
            text: MatusWeatherService.iconName
            fill: 1
            color: root.accentColorOn
            font.pixelSize: 50
        }
    }
}
