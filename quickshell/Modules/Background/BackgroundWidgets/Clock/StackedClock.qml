pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// Stacked clock widget — day name + ordinal date stacked above a large time
// line, meridian tag below in 12h mode.
// ALOT OF THE STUFF HERE ARE UNSCALED TO PRESERVE LOOK
Item {
    id: root

    // --- Public API ---
    property string style: MatusConfig.backgroundWidgets.clock.stacked.style || "material"
    readonly property bool isMaterial: root.style === "material"
    readonly property bool isBlur: root.style === "blur"
    readonly property bool isGlass: !root.isMaterial && !root.isBlur

    // --- Screen & Canvas Coordinate Tracking ---
    readonly property real screenWidth: root.Window.window ? root.Window.window.width : Screen.width
    readonly property real screenHeight: root.Window.window ? root.Window.window.height : Screen.height
    readonly property real widgetScale: MatusConfig.backgroundWidgets.clock.stacked.scale ?? 1.0
    readonly property real effectiveScale: root.widgetScale
    readonly property real renderScale: Math.max(1.0, Math.min(3.0, root.effectiveScale))
    readonly property real visualMarginX: width * (root.effectiveScale - 1.0) / 2.0
    readonly property real visualMarginY: height * (root.effectiveScale - 1.0) / 2.0
    readonly property real canvasX: {
        const p1 = root.parent
        const p2 = p1 ? p1.parent : null
        const p3 = p2 ? p2.parent : null
        const p4 = p3 ? p3.parent : null
        return (p4 ? p4.x : 0) + (p3 ? p3.x : 0) + (p2 ? p2.x : 0) + (p1 ? p1.x : 0) + root.x
    }
    readonly property real canvasY: {
        const p1 = root.parent
        const p2 = p1 ? p1.parent : null
        const p3 = p2 ? p2.parent : null
        const p4 = p3 ? p3.parent : null
        return (p4 ? p4.y : 0) + (p3 ? p3.y : 0) + (p2 ? p2.y : 0) + (p1 ? p1.y : 0) + root.y
    }
    readonly property real visualCanvasX: root.canvasX - root.visualMarginX
    readonly property real visualCanvasY: root.canvasY - root.visualMarginY
    readonly property string wallpaperSource: MatusWallpaperService.stillImageUrl

    // --- Layout & Padding Tokens ---
    readonly property real padH: 24
    readonly property real padV: 18
    readonly property real cornerRadius: 24

    // --- Local State ---
    readonly property var cfg: MatusConfig.backgroundWidgets.clock.stacked
    readonly property bool is12Hour: MatusConfig.services.clock.format.toLowerCase().indexOf("ap") !== -1
    readonly property bool uppercaseMeridiem: MatusConfig.services.clock.format.indexOf("AP") !== -1

    // --- Clock Time & Date ---
    readonly property date now: clock.date
    readonly property string displayHours: {
        const h = now.getHours()
        if (!root.is12Hour)
            return h.toString().padStart(2, "0")
        return (h % 12 || 12).toString().padStart(2, "0")
    }
    readonly property string displayMinutes: now.getMinutes().toString().padStart(2, "0")
    readonly property string meridian: now.getHours() >= 12 ? (root.uppercaseMeridiem ? "PM" : "pm") : (root.uppercaseMeridiem ? "AM" : "am")
    readonly property string dayName: now.toLocaleDateString(Qt.locale(), "ddd").toLowerCase()
    readonly property string dayNumber: root.ordinal(now.getDate())

    // --- Colors (matugen roles picked by config key) ---
    readonly property color timeColor: Theming.roleColor(root.cfg.timeColor)
    readonly property color labelColor: Theming.roleColor(root.cfg.labelColor)
    readonly property real contentWidth: dummyContent.implicitWidth
    readonly property real contentHeight: dummyContent.implicitHeight

    // Flex is a variable font — weights go through the wght axis, not font.weight
    function weightAxes(weight) {
        if (weight === "light")
            return Theming.fontAxesLight
        if (weight === "regular")
            return Theming.fontAxesRegular
        if (weight === "bold")
            return Theming.fontAxesBold
        return Theming.fontAxesMedium
    }

    function layoutAlignment() {
        if (root.cfg.alignment === "center")
            return Qt.AlignHCenter
        if (root.cfg.alignment === "right")
            return Qt.AlignRight
        return Qt.AlignLeft
    }

    function ordinal(n) {
        const s = ["th", "st", "nd", "rd"]
        const v = n % 100
        return n.toString().padStart(2, "0") + (s[(v - 20) % 10] || s[v] || s[0])
    }

    implicitWidth: contentWidth
    implicitHeight: contentHeight
    width: implicitWidth
    height: implicitHeight

    // Pre-entrance state — PopAnim.start() animates both to their final values
    opacity: 0.0
    scale: 0.9

    Component.onCompleted: Qt.callLater(popAnim.start)

    PopAnim {
        id: popAnim

        target: root
    }

    // Measure intrinsic content size through an offscreen dummy layout
    ClockContent {
        id: dummyContent

        visible: false
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    // Main Container Loader: Material (raw text) vs Glass card vs Blur card (supersampled for crisp scaling)
    MatusSupersampled {
        anchors.fill: parent
        renderScale: root.renderScale

        Loader {
            anchors.fill: parent
            sourceComponent: {
                if (root.isMaterial)
                    return materialContainer
                if (root.isBlur)
                    return blurContainer
                return glassContainer
            }
        }
    }

    // =========================================================================
    // Material Preset: 100% pure original text layout, zero cards or layers
    // =========================================================================
    Component {
        id: materialContainer

        ClockContent {
            anchors.fill: parent
        }
    }

    // =========================================================================
    // Glass Preset: Glass text mask
    // =========================================================================
    Component {
        id: glassContainer

        Item {
            anchors.fill: parent

            ClockContent {
                id: clockTextMaskGlass

                anchors.centerIn: parent
                visible: false
                layer.enabled: true
                layer.smooth: true
            }

            Item {
                anchors.fill: parent
                layer.enabled: true
                layer.smooth: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: clockTextMaskGlass
                    maskSpreadAtMin: 1
                    maskThresholdMin: 0.5
                }

                // Ambient blurred wallpaper image source
                Image {
                    id: bgSourceGlass

                    anchors.fill: parent
                    source: root.wallpaperSource
                    sourceSize: Qt.size(480, 240)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    visible: false
                }

                // MultiEffect GPU ambient blur layer
                MultiEffect {
                    anchors.fill: parent
                    source: bgSourceGlass
                    blurEnabled: true
                    blur: 1.0
                    saturation: 0.25
                    brightness: -0.20
                    visible: root.wallpaperSource !== ""
                    opacity: 0.65
                }

                // Dark ambient surface tint
                Rectangle {
                    anchors.fill: parent
                    color: Theming.withAlpha(Theming.surfaceContainer, root.wallpaperSource !== "" ? 0.70 : 0.95)
                }

                // Glass glare specular gradient overlay
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        orientation: Gradient.Vertical

                        GradientStop {
                            position: 0.0
                            color: Theming.withAlpha("#ffffff", 0.14)
                        }
                        GradientStop {
                            position: 0.4
                            color: Theming.withAlpha("#ffffff", 0.02)
                        }
                        GradientStop {
                            position: 1.0
                            color: Theming.withAlpha("#000000", 0.35)
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Blur Preset: Liquid Frosted Dithered Blur text
    // =========================================================================
    Component {
        id: blurContainer

        Item {
            anchors.fill: parent

            ClockContent {
                id: clockTextMaskBlur

                anchors.centerIn: parent
                visible: false
                layer.enabled: true
                layer.smooth: true
            }

            Item {
                anchors.fill: parent
                layer.enabled: true
                layer.smooth: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: clockTextMaskBlur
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

    // =========================================================================
    // Shared Clock Text Layout Component
    // =========================================================================
    component ClockContent: ColumnLayout {
        id: content

        width: content.implicitWidth
        spacing: 0

        // Day name ("mon")
        MatusText {
            visible: root.cfg.showDate
            text: root.dayName
            color: root.labelColor
            opacity: 0.8
            size: root.cfg.labelFontSize * root.renderScale
            axes: root.weightAxes(root.cfg.labelFontWeight)
            Layout.alignment: root.layoutAlignment()
            Layout.topMargin: -(root.cfg.labelFontSize * 0.22 * root.renderScale)
        }

        // Ordinal day number ("08th") — pulled up into the day name
        MatusText {
            visible: root.cfg.showDate
            text: root.dayNumber
            color: root.labelColor
            size: root.cfg.fontSize * root.renderScale
            axes: root.weightAxes(root.cfg.labelFontWeight)
            Layout.alignment: root.layoutAlignment()
            Layout.topMargin: -(root.cfg.fontSize * 0.2 * root.renderScale)
        }

        // Time line
        MatusText {
            text: root.displayHours + ":" + root.displayMinutes
            color: root.timeColor
            size: root.cfg.fontSize * root.renderScale
            axes: root.weightAxes(root.cfg.fontWeight)
            Layout.alignment: root.layoutAlignment()
            Layout.topMargin: -(root.cfg.fontSize * 0.22 * root.renderScale)
            Layout.bottomMargin: root.is12Hour ? 0 : -(root.cfg.fontSize * 0.15 * root.renderScale)
        }

        // Meridian tag — 12h only
        MatusText {
            visible: root.is12Hour
            text: root.meridian
            color: root.labelColor
            opacity: 0.8
            size: (root.cfg.labelFontSize + 6) * root.renderScale
            axes: root.weightAxes(root.cfg.labelFontWeight)
            Layout.alignment: root.layoutAlignment()
            Layout.topMargin: -(root.cfg.labelFontSize * 0.3 * root.renderScale)
            Layout.bottomMargin: -(root.cfg.labelFontSize * 0.15 * root.renderScale)
        }
    }
}
