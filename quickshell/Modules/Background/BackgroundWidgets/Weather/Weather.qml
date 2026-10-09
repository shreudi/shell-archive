pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Weather card widget: supports Material 3 Expressive Ambient Glass mode (wallpaper reflection,
// specular glass glare, elevated metric pods and chips across 1x1, 1x2, 1x3, and 2x3 grid modes)
// and classic Solid Material mode (end4-pC Matugen role-based surface).
Item {
    id: root

    // --- Local State ---
    readonly property var cfg: MatusConfig.backgroundWidgets.weather.card
    readonly property var wx: MatusWeatherService
    readonly property string backdropMode: root.cfg.backdropMode || "glass"
    readonly property bool isMaterial: root.backdropMode === "material"
    readonly property bool isBlur: root.backdropMode === "blur"
    readonly property bool isGlass: !root.isMaterial && !root.isBlur
    readonly property string wallpaperSource: MatusWallpaperService.enabled && MatusWallpaperService.currentPath !== "" ? "file://" + MatusWallpaperService.cleanPath(MatusWallpaperService.currentPath) : ""

    // --- Screen & Canvas Coordinate Tracking (for real-time blur wallpaper alignment) ---
    readonly property real screenWidth: root.Window.window ? root.Window.window.width : Screen.width
    readonly property real screenHeight: root.Window.window ? root.Window.window.height : Screen.height
    readonly property real canvasX: {
        const p1 = root.parent;
        const p2 = p1 ? p1.parent : null;
        const p3 = p2 ? p2.parent : null;
        const p4 = p3 ? p3.parent : null;
        return (p4 ? p4.x : 0) + (p3 ? p3.x : 0) + (p2 ? p2.x : 0) + (p1 ? p1.x : 0) + root.x;
    }
    readonly property real canvasY: {
        const p1 = root.parent;
        const p2 = p1 ? p1.parent : null;
        const p3 = p2 ? p2.parent : null;
        const p4 = p3 ? p3.parent : null;
        return (p4 ? p4.y : 0) + (p3 ? p3.y : 0) + (p2 ? p2.y : 0) + (p1 ? p1.y : 0) + root.y;
    }

    // Colors for Solid Material mode (matugen roles picked by config; on-colors follow the M3 pairing)
    readonly property color bgColor: Theming.roleColor(root.cfg.backgroundColor)
    readonly property color bgColorOn: Theming.roleOnColor(root.cfg.backgroundColor)
    readonly property color accentColor: Theming.roleColor(root.cfg.accentColor)
    readonly property color accentColorOn: Theming.roleOnColor(root.cfg.accentColor)

    // Card geometry & snap points
    readonly property real cardSpacing: !root.isMaterial ? Math.round(12 * Theming.spacingMultiplier) : 12
    readonly property real singleWidth: !root.isMaterial ? Math.round(132 * Theming.paddingMultiplier) : 132
    readonly property real cardHeight: !root.isMaterial ? Math.round(128 * Theming.paddingMultiplier) : 120
    readonly property real doubleHeight: root.cardHeight * 2 + root.cardSpacing
    readonly property real cornerRadius: !root.isMaterial ? Math.round(26 * Theming.paddingMultiplier) : 30
    readonly property real snapWidth1: root.singleWidth
    readonly property real snapWidth2: root.singleWidth * 2 + root.cardSpacing
    readonly property real snapWidth3: root.singleWidth * 3 + root.cardSpacing * 2
    readonly property bool isExpanded: root.cfg.sizeMode === "1x3" && root.cfg.expanded

    implicitWidth: root.cfg.sizeMode === "1x1" ? root.snapWidth1 : root.cfg.sizeMode === "1x2" ? root.snapWidth2 : root.snapWidth3
    implicitHeight: root.isExpanded ? root.doubleHeight : root.cardHeight
    // Self-size the root — the wrapper reads implicit* only (AtAGlance pattern)
    width: implicitWidth
    height: implicitHeight

    // Pre-entrance state — PopAnim.start() animates to final values
    opacity: 0.0
    scale: 0.9

    Component.onCompleted: Qt.callLater(popAnim.start)

    // Mode morph — spatial spline transitions
    Behavior on implicitWidth {
        NumberAnimation {
            duration: MatusMotion.durationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveDefaultSpatial
        }
    }

    Behavior on implicitHeight {
        NumberAnimation {
            duration: MatusMotion.durationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveDefaultSpatial
        }
    }

    PopAnim {
        id: popAnim

        target: root
    }

    // Weather card container: Ambient Glass vs Solid Material vs Liquid Frosted Blur
    Loader {
        anchors.fill: parent
        sourceComponent: {
            if (root.isMaterial)
                return materialContainer;
            if (root.isBlur)
                return blurContainer;
            return glassContainer;
        }
    }

    // =========================================================================
    // Ambient Glass Backdrop Container
    // =========================================================================
    Component {
        id: glassContainer

        ClippingRectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            color: Theming.surfaceContainer

            // Ambient blurred wallpaper image source (sampled by MultiEffect)
            Image {
                id: bgSource

                anchors.fill: parent
                source: root.wallpaperSource
                sourceSize: Qt.size(480, 240)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                visible: false
            }

            // MultiEffect GPU ambient blur layer (8ms performance budget)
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

            // Dark ambient surface tint
            Rectangle {
                anchors.fill: parent
                color: Theming.withAlpha(Theming.surfaceContainer, root.wallpaperSource !== "" ? 0.70 : 0.95)
                radius: root.cornerRadius
            }

            // Glass glare specular gradient overlay
            Rectangle {
                anchors.fill: parent
                radius: root.cornerRadius
                border.width: 1
                border.color: Theming.withAlpha(Theming.primary, 0.18)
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

            // Glass mode content switcher
            Loader {
                anchors.fill: parent
                sourceComponent: {
                    if (root.cfg.sizeMode === "1x1")
                        return glassOneByOne;
                    if (root.cfg.sizeMode === "1x2")
                        return glassOneByTwo;
                    if (root.isExpanded)
                        return glassGrid;
                    return glassOneByThree;
                }
            }
        }
    }

    // =========================================================================
    // Glass Mode: 1x1 Compact Tile
    // =========================================================================
    Component {
        id: glassOneByOne

        Item {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Math.round(14 * Theming.paddingMultiplier)
                spacing: 0

                // Top Condition Badge Row
                RowLayout {
                    Layout.fillWidth: true

                    Item {
                        Layout.preferredWidth: Math.round(34 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(34 * Theming.paddingMultiplier)

                        MaterialShape {
                            anchors.fill: parent
                            shape: MaterialShape.Shape.Cookie12Sided
                            color: Theming.primary

                            MatusIcon {
                                anchors.centerIn: parent
                                text: root.wx.iconName
                                fill: 1
                                color: Theming.primaryOn
                                font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    // Feels like micro badge
                    Rectangle {
                        visible: root.wx.feelsLike !== ""
                        Layout.preferredHeight: Math.round(22 * Theming.paddingMultiplier)
                        Layout.preferredWidth: feelsText1x1.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                        implicitHeight: Layout.preferredHeight
                        implicitWidth: Layout.preferredWidth
                        radius: height / 2
                        color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.75)

                        MatusText {
                            id: feelsText1x1

                            anchors.centerIn: parent
                            text: root.wx.feelsLike
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.DemiBold
                            color: Theming.withAlpha(Theming.surfaceOn, 0.85)
                        }
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                // Prominent Temperature
                MatusText {
                    text: root.wx.temperature
                    size: Math.round(34 * Theming.fontMultiplier)
                    weight: MatusText.Weight.Bold
                    color: Theming.surfaceOn
                }

                // Condition / Location subtitle
                MatusText {
                    Layout.fillWidth: true
                    text: root.wx.description || root.wx.location
                    size: Theming.fontSizeSmaller
                    weight: MatusText.Weight.Medium
                    opacity: 0.70
                    elide: Text.ElideRight
                    color: Theming.surfaceOn
                }
            }
        }
    }

    // =========================================================================
    // Glass Mode: 1x2 Horizontal Glance
    // =========================================================================
    Component {
        id: glassOneByTwo

        Item {
            anchors.fill: parent

            RowLayout {
                anchors.fill: parent
                anchors.margins: Math.round(12 * Theming.paddingMultiplier)
                spacing: Math.round(12 * Theming.spacingMultiplier)

                // Left Hero Squircle Pod
                Rectangle {
                    Layout.preferredWidth: Math.round(84 * Theming.paddingMultiplier)
                    Layout.fillHeight: true
                    radius: Math.round(18 * Theming.paddingMultiplier)
                    color: Theming.withAlpha(Theming.primary, 0.12)

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(2 * Theming.spacingMultiplier)

                        MatusIcon {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.wx.iconName
                            fill: 1
                            color: Theming.primary
                            font.pixelSize: Math.round(34 * Theming.fontMultiplier)
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.wx.temperature
                            size: Math.round(18 * Theming.fontMultiplier)
                            weight: MatusText.Weight.Bold
                            color: Theming.primary
                        }
                    }
                }

                // Right Metadata & Metrics Column
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Math.round(3 * Theming.spacingMultiplier)

                    MatusText {
                        Layout.fillWidth: true
                        text: root.wx.location || "Weather"
                        size: Theming.fontSizeMedium
                        weight: MatusText.Weight.Bold
                        color: Theming.surfaceOn
                        elide: Text.ElideRight
                    }

                    MatusText {
                        Layout.fillWidth: true
                        text: root.wx.description + (root.wx.feelsLike ? (" • Feels " + root.wx.feelsLike) : "")
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.Medium
                        opacity: 0.75
                        color: Theming.surfaceOn
                        elide: Text.ElideRight
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    // Bottom metric chips row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        GlassCapsuleChip {
                            icon: "humidity_mid"
                            value: root.wx.humidity || "--"
                        }

                        GlassCapsuleChip {
                            icon: "air"
                            value: root.wx.windSpeed || "--"
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Glass Mode: 1x3 Wide Panoramic Glance
    // =========================================================================
    Component {
        id: glassOneByThree

        Item {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Math.round(14 * Theming.paddingMultiplier)
                spacing: Math.round(8 * Theming.spacingMultiplier)

                // Wide Top Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(10 * Theming.spacingMultiplier)

                    MatusText {
                        Layout.alignment: Qt.AlignVCenter
                        text: root.wx.temperature
                        size: Math.round(36 * Theming.fontMultiplier)
                        weight: MatusText.Weight.Bold
                        color: Theming.primary
                    }

                    ColumnLayout {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.fillWidth: true
                        spacing: 0

                        MatusText {
                            Layout.fillWidth: true
                            text: root.wx.description || "Weather"
                            size: Theming.fontSizeMedium
                            weight: MatusText.Weight.Bold
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.wx.location + (root.wx.feelsLike ? (" • Feels " + root.wx.feelsLike) : "")
                            size: Theming.fontSizeSmall
                            opacity: 0.65
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }
                    }

                    // Condition Cookie Icon
                    Item {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: Math.round(44 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(44 * Theming.paddingMultiplier)

                        MaterialShape {
                            anchors.fill: parent
                            shape: MaterialShape.Shape.Cookie12Sided
                            color: Theming.primary

                            MatusIcon {
                                anchors.centerIn: parent
                                text: root.wx.iconName
                                fill: 1
                                color: Theming.primaryOn
                                font.pixelSize: Math.round(22 * Theming.fontMultiplier)
                            }
                        }
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                // Bottom Ambient Metrics Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    GlassCapsuleChip {
                        icon: "humidity_mid"
                        value: root.wx.humidity || "--"
                    }

                    GlassCapsuleChip {
                        icon: "air"
                        value: root.wx.windSpeed || "--"
                    }

                    GlassCapsuleChip {
                        icon: "cloud"
                        value: root.wx.cloudCover || "--"
                    }

                    GlassCapsuleChip {
                        icon: "speed"
                        value: root.wx.pressure || "--"
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    // Sunrise / Sunset Glance Tag (2-row stacked column for compact neat alignment)
                    ColumnLayout {
                        visible: root.wx.sunrise !== "" && root.wx.sunset !== ""
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Math.round(2 * Theming.spacingMultiplier)

                        RowLayout {
                            spacing: Math.round(4 * Theming.spacingMultiplier)

                            MatusIcon {
                                font.pixelSize: Math.round(11 * Theming.fontMultiplier)
                                text: "wb_twilight"
                                color: Theming.primary
                            }

                            MatusText {
                                text: root.wx.sunrise
                                size: Theming.fontSizeSmaller
                                weight: MatusText.Weight.Medium
                                color: Theming.withAlpha(Theming.surfaceOn, 0.85)
                            }
                        }

                        RowLayout {
                            spacing: Math.round(4 * Theming.spacingMultiplier)

                            MatusIcon {
                                font.pixelSize: Math.round(11 * Theming.fontMultiplier)
                                text: "nights_stay"
                                color: Theming.primary
                            }

                            MatusText {
                                text: root.wx.sunset
                                size: Theming.fontSizeSmaller
                                weight: MatusText.Weight.Medium
                                color: Theming.withAlpha(Theming.surfaceOn, 0.85)
                            }
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Glass Mode: 2x3 Expanded Metric & Forecast Grid
    // =========================================================================
    Component {
        id: glassGrid

        Item {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Math.round(14 * Theming.paddingMultiplier)
                spacing: Math.round(10 * Theming.spacingMultiplier)

                // Wide Top Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(10 * Theming.spacingMultiplier)

                    MatusText {
                        Layout.alignment: Qt.AlignVCenter
                        text: root.wx.temperature
                        size: Math.round(36 * Theming.fontMultiplier)
                        weight: MatusText.Weight.Bold
                        color: Theming.primary
                    }

                    ColumnLayout {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.fillWidth: true
                        spacing: 0

                        MatusText {
                            Layout.fillWidth: true
                            text: root.wx.description || "Weather"
                            size: Theming.fontSizeMedium
                            weight: MatusText.Weight.Bold
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.wx.location + (root.wx.feelsLike ? (" • Feels " + root.wx.feelsLike) : "")
                            size: Theming.fontSizeSmall
                            opacity: 0.65
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }
                    }

                    // Condition Cookie Icon
                    Item {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: Math.round(44 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(44 * Theming.paddingMultiplier)

                        MaterialShape {
                            anchors.fill: parent
                            shape: MaterialShape.Shape.Cookie12Sided
                            color: Theming.primary

                            MatusIcon {
                                anchors.centerIn: parent
                                text: root.wx.iconName
                                fill: 1
                                color: Theming.primaryOn
                                font.pixelSize: Math.round(22 * Theming.fontMultiplier)
                            }
                        }
                    }
                }

                // Fading horizontal divider
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: Theming.withAlpha(Theming.surfaceOn, 0.12)
                }

                // 3x2 Grid of elevated metric tiles
                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 3
                    rowSpacing: Math.round(8 * Theming.spacingMultiplier)
                    columnSpacing: Math.round(8 * Theming.spacingMultiplier)

                    GlassMetricTile {
                        icon: "humidity_mid"
                        value: root.wx.humidity
                        label: "Humidity"
                        highlighted: true
                    }

                    GlassMetricTile {
                        icon: "air"
                        value: root.wx.windSpeed
                        label: "Wind"
                    }

                    GlassMetricTile {
                        icon: "thermostat"
                        value: root.wx.feelsLike
                        label: "Feels like"
                        highlighted: true
                    }

                    GlassMetricTile {
                        icon: "cloud"
                        value: root.wx.cloudCover
                        label: "Cloud cover"
                    }

                    GlassMetricTile {
                        icon: "rainy"
                        value: root.wx.precipitation
                        label: "Precipitation"
                        highlighted: true
                    }

                    GlassMetricTile {
                        icon: "speed"
                        value: root.wx.pressure
                        label: "Pressure"
                    }
                }
            }
        }
    }

    // =========================================================================
    // Solid Material Backdrop Container (100% legacy end4-pC port intact)
    // =========================================================================
    Component {
        id: materialContainer

        Rectangle {
            anchors.fill: parent
            radius: 30
            color: root.bgColor

            CompactContent {
                anchors.fill: parent
                visible: root.cfg.sizeMode === "1x1"
            }

            PanelContent {
                anchors.fill: parent
                visible: root.cfg.sizeMode === "1x2"
            }

            WideContent {
                anchors.fill: parent
                visible: root.cfg.sizeMode === "1x3" && !root.isExpanded
            }

            GridContent {
                anchors.fill: parent
                visible: root.isExpanded
            }
        }
    }

    // =========================================================================
    // Liquid Frosted Blur Backdrop Container
    // =========================================================================
    Component {
        id: blurContainer

        Item {
            id: blurWeatherContainer

            anchors.fill: parent

            // Reusable GPU Liquid Frosted Bokeh Blur Backdrop
            MatusDitherBlur {
                anchors.fill: parent
                cornerRadius: root.cornerRadius
                canvasX: root.canvasX
                canvasY: root.canvasY
                screenWidth: root.screenWidth
                screenHeight: root.screenHeight
            }

            // Blur mode content switcher
            Loader {
                anchors.fill: parent
                sourceComponent: {
                    if (root.cfg.sizeMode === "1x1")
                        return blurOneByOne;
                    if (root.cfg.sizeMode === "1x2")
                        return blurOneByTwo;
                    if (root.isExpanded)
                        return blurGrid;
                    return blurOneByThree;
                }
            }
        }
    }

    // =========================================================================
    // Blur Mode: 1x1 Compact Tile
    // =========================================================================
    Component {
        id: blurOneByOne

        Item {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Math.round(14 * Theming.paddingMultiplier)
                spacing: 0

                // Top Condition Badge Row
                RowLayout {
                    Layout.fillWidth: true

                    Item {
                        Layout.preferredWidth: Math.round(34 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(34 * Theming.paddingMultiplier)

                        MaterialShape {
                            anchors.fill: parent
                            shape: MaterialShape.Shape.Cookie12Sided
                            color: Theming.primary

                            MatusIcon {
                                anchors.centerIn: parent
                                text: root.wx.iconName
                                fill: 1
                                color: Theming.primaryOn
                                font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    // Feels like frosted micro badge
                    Rectangle {
                        visible: root.wx.feelsLike !== ""
                        Layout.preferredHeight: Math.round(22 * Theming.paddingMultiplier)
                        Layout.preferredWidth: blurFeelsText1x1.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                        implicitHeight: Layout.preferredHeight
                        implicitWidth: Layout.preferredWidth
                        radius: height / 2
                        color: Theming.withAlpha("#ffffff", 0.18)
                        border.width: 1
                        border.color: Theming.withAlpha("#ffffff", 0.35)

                        MatusText {
                            id: blurFeelsText1x1

                            anchors.centerIn: parent
                            text: root.wx.feelsLike
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Medium
                            color: Theming.surfaceOn
                        }
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                // Prominent Temperature
                MatusText {
                    text: root.wx.temperature
                    size: Math.round(34 * Theming.fontMultiplier)
                    weight: MatusText.Weight.Bold
                    color: Theming.surfaceOn
                }

                // Condition / Location subtitle
                MatusText {
                    Layout.fillWidth: true
                    text: root.wx.description || root.wx.location
                    size: Theming.fontSizeSmaller
                    weight: MatusText.Weight.Medium
                    opacity: 0.75
                    elide: Text.ElideRight
                    color: Theming.surfaceOn
                }
            }
        }
    }

    // =========================================================================
    // Blur Mode: 1x2 Horizontal Glance
    // =========================================================================
    Component {
        id: blurOneByTwo

        Item {
            anchors.fill: parent

            RowLayout {
                anchors.fill: parent
                anchors.margins: Math.round(12 * Theming.paddingMultiplier)
                spacing: Math.round(12 * Theming.spacingMultiplier)

                // Left Hero Frosted Pod
                Rectangle {
                    Layout.preferredWidth: Math.round(84 * Theming.paddingMultiplier)
                    Layout.fillHeight: true
                    radius: Math.round(18 * Theming.paddingMultiplier)
                    color: Theming.withAlpha("#ffffff", 0.18)
                    border.width: 1
                    border.color: Theming.withAlpha("#ffffff", 0.35)

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(2 * Theming.spacingMultiplier)

                        MatusIcon {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.wx.iconName
                            fill: 1
                            color: Theming.primary
                            font.pixelSize: Math.round(34 * Theming.fontMultiplier)
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.wx.temperature
                            size: Math.round(18 * Theming.fontMultiplier)
                            weight: MatusText.Weight.Bold
                            color: Theming.primary
                        }
                    }
                }

                // Right Metadata & Metrics Column
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Math.round(3 * Theming.spacingMultiplier)

                    MatusText {
                        Layout.fillWidth: true
                        text: root.wx.location || "Weather"
                        size: Theming.fontSizeMedium
                        weight: MatusText.Weight.Bold
                        color: Theming.surfaceOn
                        elide: Text.ElideRight
                    }

                    MatusText {
                        Layout.fillWidth: true
                        text: root.wx.description + (root.wx.feelsLike ? (" • Feels " + root.wx.feelsLike) : "")
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.Medium
                        opacity: 0.75
                        color: Theming.surfaceOn
                        elide: Text.ElideRight
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    // Bottom metric chips row
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        BlurCapsuleChip {
                            icon: "humidity_mid"
                            value: root.wx.humidity || "--"
                        }

                        BlurCapsuleChip {
                            icon: "air"
                            value: root.wx.windSpeed || "--"
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Blur Mode: 1x3 Wide Panoramic Glance
    // =========================================================================
    Component {
        id: blurOneByThree

        Item {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Math.round(14 * Theming.paddingMultiplier)
                spacing: Math.round(8 * Theming.spacingMultiplier)

                // Wide Top Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(10 * Theming.spacingMultiplier)

                    MatusText {
                        Layout.alignment: Qt.AlignVCenter
                        text: root.wx.temperature
                        size: Math.round(36 * Theming.fontMultiplier)
                        weight: MatusText.Weight.Bold
                        color: Theming.primary
                    }

                    ColumnLayout {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.fillWidth: true
                        spacing: 0

                        MatusText {
                            Layout.fillWidth: true
                            text: root.wx.description || "Weather"
                            size: Theming.fontSizeMedium
                            weight: MatusText.Weight.Bold
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.wx.location + (root.wx.feelsLike ? (" • Feels " + root.wx.feelsLike) : "")
                            size: Theming.fontSizeSmall
                            opacity: 0.75
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }
                    }

                    // Condition Cookie Icon
                    Item {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: Math.round(44 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(44 * Theming.paddingMultiplier)

                        MaterialShape {
                            anchors.fill: parent
                            shape: MaterialShape.Shape.Cookie12Sided
                            color: Theming.primary

                            MatusIcon {
                                anchors.centerIn: parent
                                text: root.wx.iconName
                                fill: 1
                                color: Theming.primaryOn
                                font.pixelSize: Math.round(22 * Theming.fontMultiplier)
                            }
                        }
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                // Bottom Frosted Metrics Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    BlurCapsuleChip {
                        icon: "humidity_mid"
                        value: root.wx.humidity || "--"
                    }

                    BlurCapsuleChip {
                        icon: "air"
                        value: root.wx.windSpeed || "--"
                    }

                    BlurCapsuleChip {
                        icon: "cloud"
                        value: root.wx.cloudCover || "--"
                    }

                    BlurCapsuleChip {
                        icon: "speed"
                        value: root.wx.pressure || "--"
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    // Sunrise / Sunset Glance Tag
                    ColumnLayout {
                        visible: root.wx.sunrise !== "" && root.wx.sunset !== ""
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Math.round(2 * Theming.spacingMultiplier)

                        RowLayout {
                            spacing: Math.round(4 * Theming.spacingMultiplier)

                            MatusIcon {
                                font.pixelSize: Math.round(11 * Theming.fontMultiplier)
                                text: "wb_twilight"
                                color: Theming.primary
                            }

                            MatusText {
                                text: root.wx.sunrise
                                size: Theming.fontSizeSmaller
                                weight: MatusText.Weight.Medium
                                color: Theming.withAlpha(Theming.surfaceOn, 0.85)
                            }
                        }

                        RowLayout {
                            spacing: Math.round(4 * Theming.spacingMultiplier)

                            MatusIcon {
                                font.pixelSize: Math.round(11 * Theming.fontMultiplier)
                                text: "nights_stay"
                                color: Theming.primary
                            }

                            MatusText {
                                text: root.wx.sunset
                                size: Theming.fontSizeSmaller
                                weight: MatusText.Weight.Medium
                                color: Theming.withAlpha(Theming.surfaceOn, 0.85)
                            }
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Blur Mode: 2x3 Expanded Metric & Forecast Grid
    // =========================================================================
    Component {
        id: blurGrid

        Item {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Math.round(14 * Theming.paddingMultiplier)
                spacing: Math.round(10 * Theming.spacingMultiplier)

                // Wide Top Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(10 * Theming.spacingMultiplier)

                    MatusText {
                        Layout.alignment: Qt.AlignVCenter
                        text: root.wx.temperature
                        size: Math.round(36 * Theming.fontMultiplier)
                        weight: MatusText.Weight.Bold
                        color: Theming.primary
                    }

                    ColumnLayout {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.fillWidth: true
                        spacing: 0

                        MatusText {
                            Layout.fillWidth: true
                            text: root.wx.description || "Weather"
                            size: Theming.fontSizeMedium
                            weight: MatusText.Weight.Bold
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.wx.location + (root.wx.feelsLike ? (" • Feels " + root.wx.feelsLike) : "")
                            size: Theming.fontSizeSmall
                            opacity: 0.75
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }
                    }

                    // Condition Cookie Icon
                    Item {
                        Layout.alignment: Qt.AlignVCenter
                        Layout.preferredWidth: Math.round(44 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(44 * Theming.paddingMultiplier)

                        MaterialShape {
                            anchors.fill: parent
                            shape: MaterialShape.Shape.Cookie12Sided
                            color: Theming.primary

                            MatusIcon {
                                anchors.centerIn: parent
                                text: root.wx.iconName
                                fill: 1
                                color: Theming.primaryOn
                                font.pixelSize: Math.round(22 * Theming.fontMultiplier)
                            }
                        }
                    }
                }

                // Fading horizontal divider
                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 1
                    color: Theming.withAlpha(Theming.surfaceOn, 0.12)
                }

                // 3x2 Grid of frosted metric tiles
                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 3
                    rowSpacing: Math.round(8 * Theming.spacingMultiplier)
                    columnSpacing: Math.round(8 * Theming.spacingMultiplier)

                    BlurMetricTile {
                        icon: "humidity_mid"
                        value: root.wx.humidity
                        label: "Humidity"
                        highlighted: true
                    }

                    BlurMetricTile {
                        icon: "air"
                        value: root.wx.windSpeed
                        label: "Wind"
                    }

                    BlurMetricTile {
                        icon: "thermostat"
                        value: root.wx.feelsLike
                        label: "Feels like"
                        highlighted: true
                    }

                    BlurMetricTile {
                        icon: "cloud"
                        value: root.wx.cloudCover
                        label: "Cloud cover"
                    }

                    BlurMetricTile {
                        icon: "rainy"
                        value: root.wx.precipitation
                        label: "Precipitation"
                        highlighted: true
                    }

                    BlurMetricTile {
                        icon: "speed"
                        value: root.wx.pressure
                        label: "Pressure"
                    }
                }
            }
        }
    }

    // --- Inline Component Definitions ---

    // Blur Metric Capsule Chip
    component BlurCapsuleChip: Rectangle {
        id: bChip

        property string icon
        property string value

        Layout.preferredHeight: Math.round(24 * Theming.paddingMultiplier)
        Layout.preferredWidth: blurChipRow.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
        implicitHeight: Layout.preferredHeight
        implicitWidth: Layout.preferredWidth
        radius: height / 2
        color: Theming.withAlpha("#ffffff", 0.18)
        border.width: 1
        border.color: Theming.withAlpha("#ffffff", 0.35)

        RowLayout {
            id: blurChipRow

            anchors.centerIn: parent
            spacing: Math.round(3 * Theming.spacingMultiplier)

            MatusIcon {
                font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                text: bChip.icon
                color: Theming.primary
            }

            MatusText {
                text: bChip.value
                size: Theming.fontSizeSmaller
                weight: MatusText.Weight.Medium
                color: Theming.surfaceOn
            }
        }
    }

    // Blur Metric Tile of the expanded 2x3 grid
    component BlurMetricTile: Rectangle {
        id: bTile

        property string icon
        property string value
        property string label
        property bool highlighted: false

        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Math.round(16 * Theming.paddingMultiplier)
        color: bTile.highlighted ? Theming.withAlpha(Theming.primary, 0.15) : Theming.withAlpha("#ffffff", 0.18)
        border.width: 1
        border.color: bTile.highlighted ? Theming.withAlpha(Theming.primary, 0.35) : Theming.withAlpha("#ffffff", 0.35)

        ColumnLayout {
            anchors.centerIn: parent
            spacing: Math.round(2 * Theming.spacingMultiplier)

            MatusIcon {
                Layout.alignment: Qt.AlignHCenter
                text: bTile.icon
                color: Theming.primary
                font.pixelSize: Math.round(18 * Theming.fontMultiplier)
            }

            MatusText {
                Layout.alignment: Qt.AlignHCenter
                text: bTile.value || "--"
                color: Theming.surfaceOn
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.Bold
            }

            MatusText {
                Layout.alignment: Qt.AlignHCenter
                text: bTile.label
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                size: Theming.fontSizeSmaller
                weight: MatusText.Weight.Medium
            }
        }
    }

    // Glass Metric Capsule Chip
    component GlassCapsuleChip: Rectangle {
        id: gChip

        property string icon
        property string value

        Layout.preferredHeight: Math.round(24 * Theming.paddingMultiplier)
        Layout.preferredWidth: chipRow.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
        implicitHeight: Layout.preferredHeight
        implicitWidth: Layout.preferredWidth
        radius: height / 2
        color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.75)

        RowLayout {
            id: chipRow

            anchors.centerIn: parent
            spacing: Math.round(3 * Theming.spacingMultiplier)

            MatusIcon {
                font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                text: gChip.icon
                color: Theming.primary
            }

            MatusText {
                text: gChip.value
                size: Theming.fontSizeSmaller
                weight: MatusText.Weight.DemiBold
                color: Theming.withAlpha(Theming.surfaceOn, 0.85)
            }
        }
    }

    // Glass Metric Tile of the expanded 2x3 grid
    component GlassMetricTile: Rectangle {
        id: gTile

        property string icon
        property string value
        property string label
        property bool highlighted: false

        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Math.round(16 * Theming.paddingMultiplier)
        color: gTile.highlighted ? Theming.withAlpha(Theming.primary, 0.12) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.70)

        ColumnLayout {
            anchors.centerIn: parent
            spacing: Math.round(2 * Theming.spacingMultiplier)

            MatusIcon {
                Layout.alignment: Qt.AlignHCenter
                text: gTile.icon
                color: Theming.primary
                font.pixelSize: Math.round(18 * Theming.fontMultiplier)
            }

            MatusText {
                Layout.alignment: Qt.AlignHCenter
                text: gTile.value || "--"
                color: Theming.surfaceOn
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.Bold
            }

            MatusText {
                Layout.alignment: Qt.AlignHCenter
                text: gTile.label
                opacity: 0.60
                color: Theming.surfaceOn
                size: Theming.fontSizeSmaller
            }
        }
    }

    // Card header shared by 1x3 and 2x3 (Material Mode): big temp, description+city, cookie glyph
    component WideHeader: RowLayout {
        Layout.fillWidth: true
        spacing: 12

        MatusText {
            Layout.alignment: Qt.AlignTop
            text: root.wx.temperature
            color: root.accentColor
            size: 40
            weight: MatusText.Weight.Bold
        }

        ColumnLayout {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            spacing: -2

            MatusText {
                Layout.fillWidth: true
                text: root.wx.description
                elide: Text.ElideRight
                color: root.bgColorOn
                size: Theming.fontSizeSmallie
                weight: MatusText.Weight.DemiBold
            }

            MatusText {
                Layout.fillWidth: true
                text: root.wx.location
                opacity: 0.6
                elide: Text.ElideRight
                color: root.bgColorOn
                size: Theming.fontSizeSmaller
            }
        }

        CookieIcon {
            Layout.topMargin: -5
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: 50
            implicitHeight: 50
            glyphSize: 24
        }
    }

    // 1x1 (Material Mode) — cookie condition icon, big temperature, city
    component CompactContent: ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: -4

        CookieIcon {
            Layout.alignment: Qt.AlignRight
            implicitWidth: 34
            implicitHeight: 34
            glyphSize: 18
        }

        Item {
            Layout.fillHeight: true
        }

        MatusText {
            text: root.wx.temperature
            color: root.bgColorOn
            size: Theming.fontSizeDisplay
            weight: MatusText.Weight.Bold
        }

        MatusText {
            Layout.fillWidth: true
            text: root.wx.location
            opacity: 0.6
            elide: Text.ElideRight
            color: root.bgColorOn
            size: Theming.fontSizeSmaller
        }
    }

    // 1x2 (Material Mode) — accent condition panel + city/description and a humidity/wind row
    component PanelContent: RowLayout {
        anchors.fill: parent
        spacing: 0

        // Condition panel — accent slab with a squared-off inner edge
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 120
            radius: 30
            color: root.accentColor

            Rectangle {
                width: parent.radius
                height: parent.height
                anchors.right: parent.right
                color: parent.color
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 2

                MatusIcon {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.wx.iconName
                    fill: 1
                    color: root.accentColorOn
                    font.pixelSize: 42
                }

                MatusText {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.wx.temperature
                    opacity: 0.7
                    color: root.accentColorOn
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.DemiBold
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 14
            Layout.leftMargin: 12
            spacing: 4

            MatusText {
                Layout.fillWidth: true
                text: root.wx.location
                elide: Text.ElideRight
                color: root.bgColorOn
                size: Theming.fontSizeSmallie
                weight: MatusText.Weight.DemiBold
            }

            MatusText {
                Layout.fillWidth: true
                text: root.wx.description
                opacity: 0.6
                elide: Text.ElideRight
                color: root.bgColorOn
                size: Theming.fontSizeSmaller
            }

            Item {
                Layout.fillHeight: true
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                MetricChip {
                    icon: "humidity_mid"
                    value: root.wx.humidity
                }

                Rectangle {
                    Layout.preferredWidth: 1
                    Layout.preferredHeight: 10
                    Layout.leftMargin: 4
                    Layout.rightMargin: 4
                    color: Theming.outline
                }

                MetricChip {
                    icon: "air"
                    value: root.wx.windSpeed
                }
            }
        }
    }

    // 1x3 (Material Mode) — header + one row of ambient metrics and a sunrise/sunset column
    component WideContent: ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 8

        WideHeader {}

        Item {
            Layout.fillHeight: true
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: 5
            spacing: 16

            MetricChip {
                icon: "humidity_mid"
                value: root.wx.humidity
            }

            MetricChip {
                icon: "cloud"
                value: root.wx.cloudCover
            }

            MetricChip {
                icon: "air"
                value: root.wx.windSpeed
            }

            MetricChip {
                icon: "speed"
                value: root.wx.pressure
            }

            Item {
                Layout.fillWidth: true
            }

            ColumnLayout {
                Layout.topMargin: -5
                Layout.rightMargin: 5
                spacing: 1

                MetricChip {
                    icon: "wb_twilight"
                    value: root.wx.sunrise
                }

                MetricChip {
                    icon: "nights_stay"
                    value: root.wx.sunset
                }
            }
        }
    }

    // 2x3 (Material Mode) — header, fading divider and a 3x2 grid of metric tiles
    component GridContent: ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 10

        WideHeader {}

        Item {
            Layout.fillWidth: true
            height: 2

            Rectangle {
                anchors.centerIn: parent
                width: parent.width - 48
                height: 1
                opacity: 0.15
                gradient: Gradient {
                    orientation: Gradient.Horizontal

                    GradientStop {
                        position: 0.0
                        color: "transparent"
                    }
                    GradientStop {
                        position: 0.2
                        color: root.bgColorOn
                    }
                    GradientStop {
                        position: 0.8
                        color: root.bgColorOn
                    }
                    GradientStop {
                        position: 1.0
                        color: "transparent"
                    }
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 3
            rowSpacing: 8
            columnSpacing: 8

            MetricTile {
                icon: "humidity_mid"
                value: root.wx.humidity
                label: "Humidity"
                tileColor: Theming.withAlpha(root.accentColor, 0.3)
            }

            MetricTile {
                icon: "air"
                value: root.wx.windSpeed
                label: "Wind"
                tileColor: Theming.withAlpha(root.bgColor, 0.1)
            }

            MetricTile {
                icon: "cloud"
                value: root.wx.cloudCover
                label: "Cloud cover"
                tileColor: Theming.withAlpha(root.accentColor, 0.3)
            }

            MetricTile {
                icon: "thermostat"
                value: root.wx.feelsLike
                label: "Feels like"
                tileColor: Theming.withAlpha(root.bgColor, 0.1)
            }

            MetricTile {
                icon: "rainy"
                value: root.wx.precipitation
                label: "Precipitation"
                tileColor: Theming.withAlpha(root.accentColor, 0.3)
            }

            MetricTile {
                icon: "speed"
                value: root.wx.pressure
                label: "Pressure"
                tileColor: Theming.withAlpha(root.bgColor, 0.1)
            }
        }
    }

    // Cookie12-sided condition glyph in an accent disc (Material Mode)
    component CookieIcon: MaterialShape {
        id: cookie

        property real glyphSize: 24

        shape: MaterialShape.Shape.Cookie12Sided
        color: root.accentColor

        MatusIcon {
            anchors.centerIn: parent
            text: root.wx.iconName
            fill: 1
            color: root.accentColorOn
            font.pixelSize: cookie.glyphSize
        }
    }

    // Inline icon + value metric readout (Material Mode)
    component MetricChip: Row {
        id: chip

        property string icon
        property string value

        spacing: 2

        MatusIcon {
            text: chip.icon
            color: root.bgColorOn
            opacity: 0.6
            font.pixelSize: 11
        }

        MatusText {
            text: chip.value
            opacity: 0.6
            color: root.bgColorOn
            size: Theming.fontSizeSmaller
        }
    }

    // Metric tile of the expanded 2x3 grid (Material Mode)
    component MetricTile: Rectangle {
        id: tile

        property string icon
        property string value
        property string label
        property color tileColor

        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: 20
        color: tileColor

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 2

            MatusIcon {
                Layout.alignment: Qt.AlignHCenter
                text: tile.icon
                color: root.bgColorOn
                font.pixelSize: 20
            }

            MatusText {
                Layout.alignment: Qt.AlignHCenter
                text: tile.value
                color: root.bgColorOn
                size: Theming.fontSizeSmaller
                weight: MatusText.Weight.DemiBold
            }

            MatusText {
                Layout.alignment: Qt.AlignHCenter
                text: tile.label
                opacity: 0.6
                color: root.bgColorOn
                size: Theming.fontSizeSmaller
            }
        }
    }
}
