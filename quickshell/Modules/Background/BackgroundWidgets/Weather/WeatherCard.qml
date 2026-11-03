pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Weather card desktop widget.
// One shared content tree driven by a style state machine
// - Glass: ambient blurred wallpaper backdrop, hairline-bordered cards
// - Material: flat M3 surface with customizable background and accent roles
// - Blur: real-time bokeh dither blur backdrop
// Sizes: 1x1 glance / 1x2 strip / 1x3 wide panoramic / 2x3 expanded metric deck
Item {
    id: root

    // --- Public API ---
    property string sizeMode: root.cfg.sizeMode || "1x3"
    property string style: root.cfg.style || "material"

    readonly property bool isMaterial: root.style === "material"
    readonly property bool isBlur: root.style === "blur"
    readonly property bool isGlass: root.style === "glass"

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

    readonly property string wallpaperSource: MatusWallpaperService.stillImageUrl

    // --- Weather & Theme State ---
    readonly property var cfg: MatusConfig.backgroundWidgets.weather.card
    readonly property var wx: MatusWeatherService

    // Solid Material mode roles (picked by config; on-colors follow the M3 pairing)
    readonly property color bgColor: Theming.roleColor(root.cfg.backgroundColor)
    readonly property color bgColorOn: Theming.roleOnColor(root.cfg.backgroundColor)

    // --- Style State Machine ---
    // Single resolution point for every per-style visual difference.
    // Content views and parts below read only these tokens — never branch on style themselves.
    readonly property color onSurface: root.isMaterial ? root.bgColorOn : Theming.surfaceOn
    readonly property real dimOpacity: 0.65
    readonly property color accentColor: root.isMaterial ? Theming.roleColor(root.cfg.accentColor) : Theming.primary
    readonly property color accentColorOn: root.isMaterial ? Theming.roleOnColor(root.cfg.accentColor) : Theming.primaryOn

    // Hairline card chrome — glass only
    readonly property real cardBorderWidth: root.isGlass ? 1 : 0
    readonly property color cardBorderColor: Theming.withAlpha(root.onSurface, 0.12)

    // Hero condition panel (1x2 slab)
    readonly property color heroPanelFill: root.isMaterial ? root.accentColor : (root.isBlur ? Theming.withAlpha("#ffffff", 0.18) : Theming.withAlpha("#000000", 0.30))
    readonly property color heroPanelOn: root.isMaterial ? root.accentColorOn : root.accentColor

    // Capsule badges & chips
    readonly property color badgeFill: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.10) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.18) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.75))
    readonly property color dividerColor: root.isMaterial ? Theming.outline : Theming.withAlpha(root.onSurface, 0.15)

    // 2x3 Metric tiles
    readonly property color tileNormalFill: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.08) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.18) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.70))
    readonly property color tileHighlightFill: root.isMaterial ? Theming.withAlpha(root.accentColor, 0.25) : (root.isBlur ? Theming.withAlpha(Theming.primary, 0.15) : Theming.withAlpha(Theming.primary, 0.12))
    readonly property color tileHighlightBorder: root.isGlass ? Theming.withAlpha(Theming.primary, 0.35) : "transparent"
    readonly property real tileHighlightBorderWidth: root.isGlass ? 1 : 0

    // --- Layout & Dimension Tokens ---
    readonly property real cardSpacing: Math.round(12 * Theming.spacingMultiplier)
    readonly property real singleWidth: Math.round(132 * Theming.paddingMultiplier)
    readonly property real cardHeight: Math.round(128 * Theming.paddingMultiplier)
    readonly property real doubleHeight: Math.round(root.cardHeight * 2 + root.cardSpacing)
    readonly property real cornerRadius: Math.round(26 * Theming.radiusMultiplier)

    readonly property real snapWidth1: root.singleWidth
    readonly property real snapWidth2: root.singleWidth * 2 + root.cardSpacing
    readonly property real snapWidth3: root.singleWidth * 3 + root.cardSpacing * 2
    readonly property bool isExpanded: root.sizeMode === "2x3"

    // --- Layout & Dimensions ---
    implicitWidth: root.snapWidth3
    implicitHeight: root.cardHeight
    width: implicitWidth
    height: implicitHeight
    opacity: 0.0
    scale: 0.9
    state: root.sizeMode

    states: [
        State {
            name: "1x1"

            PropertyChanges {
                target: root
                implicitWidth: root.snapWidth1
                implicitHeight: root.cardHeight
            }

            PropertyChanges {
                target: contentLoader
                sourceComponent: oneByOneContent
            }
        },
        State {
            name: "1x2"

            PropertyChanges {
                target: root
                implicitWidth: root.snapWidth2
                implicitHeight: root.cardHeight
            }

            PropertyChanges {
                target: contentLoader
                sourceComponent: oneByTwoContent
            }
        },
        State {
            name: "1x3"

            PropertyChanges {
                target: root
                implicitWidth: root.snapWidth3
                implicitHeight: root.cardHeight
            }

            PropertyChanges {
                target: contentLoader
                sourceComponent: oneByThreeContent
            }
        },
        State {
            name: "2x3"

            PropertyChanges {
                target: root
                implicitWidth: root.snapWidth3
                implicitHeight: root.doubleHeight
            }

            PropertyChanges {
                target: contentLoader
                sourceComponent: twoByThreeContent
            }
        }
    ]

    Component.onCompleted: Qt.callLater(popAnim.start)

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

    // Style backdrop: ambient wallpaper (glass), flat M3 surface (material) or live dither blur (blur)
    Loader {
        anchors.fill: parent
        sourceComponent: root.isMaterial ? materialBackdrop : (root.isBlur ? blurBackdrop : glassBackdrop)
    }

    // Shared size-mode content, driven by root.state and tinted by style tokens
    Loader {
        id: contentLoader

        anchors.fill: parent
        sourceComponent: oneByThreeContent
    }

    // =========================================================================
    // STYLE BACKDROPS
    // =========================================================================

    // Glass: ambient blurred wallpaper + tint + glare specular
    Component {
        id: glassBackdrop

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
        }
    }

    // Material: flat M3 surface, zero borders/glare
    Component {
        id: materialBackdrop

        Rectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            color: root.bgColor
        }
    }

    // Blur: real-time bokeh dither blur aligned to the wallpaper under the widget
    Component {
        id: blurBackdrop

        Item {
            anchors.fill: parent

            MatusDitherBlur {
                anchors.fill: parent
                cornerRadius: root.cornerRadius
                canvasX: root.canvasX
                canvasY: root.canvasY
                screenWidth: root.screenWidth
                screenHeight: root.screenHeight
            }
        }
    }

    // =========================================================================
    // SHARED SIZE-MODE CONTENT VIEWS
    // =========================================================================

    // --- 1x1 Compact Tile: Condition Cookie + Feels Like badge + Temperature + Subtitle ---
    Component {
        id: oneByOneContent

        Item {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Math.round(14 * Theming.paddingMultiplier)
                spacing: 0

                // Top Condition Badge Row
                RowLayout {
                    Layout.fillWidth: true

                    WeatherCookieIcon {
                        Layout.preferredWidth: implicitWidth
                        Layout.preferredHeight: implicitHeight
                        implicitWidth: Math.round(34 * Theming.paddingMultiplier)
                        implicitHeight: Math.round(34 * Theming.paddingMultiplier)
                        glyphSize: Math.round(18 * Theming.fontMultiplier)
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
                        color: root.badgeFill
                        border.width: root.cardBorderWidth
                        border.color: root.cardBorderColor

                        MatusText {
                            id: feelsText1x1

                            anchors.centerIn: parent
                            text: root.wx.feelsLike
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Medium
                            color: root.onSurface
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
                    weight: MatusText.Weight.DemiBold
                    color: root.onSurface
                }

                // Condition / Location subtitle
                MatusText {
                    Layout.fillWidth: true
                    text: root.wx.description || root.wx.location
                    size: Theming.fontSizeSmaller
                    weight: MatusText.Weight.Medium
                    opacity: root.dimOpacity
                    elide: Text.ElideRight
                    color: root.onSurface
                }
            }
        }
    }

    // --- 1x2 Horizontal Glance: Left Hero Slab + Right Metadata & Metrics ---
    Component {
        id: oneByTwoContent

        Item {
            anchors.fill: parent

            RowLayout {
                anchors.fill: parent
                spacing: 0

                // Condition panel — hero slab clipped to square off the inner right edge
                Item {
                    Layout.fillHeight: true
                    Layout.preferredWidth: Math.round(112 * Theming.paddingMultiplier)
                    clip: true

                    Rectangle {
                        x: 0
                        y: 0
                        width: parent.width + root.cornerRadius * 2
                        height: parent.height
                        radius: root.cornerRadius
                        color: root.heroPanelFill
                    }

                    // Glass-mode hairline separation
                    Rectangle {
                        visible: root.cardBorderWidth > 0
                        anchors.right: parent.right
                        width: 1
                        height: parent.height
                        color: root.cardBorderColor
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: Math.round(2 * Theming.spacingMultiplier)

                        MatusIcon {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.wx.iconName
                            fill: 1
                            color: root.heroPanelOn
                            font.pixelSize: Math.round(38 * Theming.fontMultiplier)
                        }

                        MatusText {
                            Layout.alignment: Qt.AlignHCenter
                            text: root.wx.temperature
                            opacity: 0.8
                            color: root.heroPanelOn
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.DemiBold
                        }
                    }
                }

                // Right metadata & metrics column
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: Math.round(14 * Theming.paddingMultiplier)
                    Layout.leftMargin: Math.round(12 * Theming.paddingMultiplier)
                    spacing: Math.round(4 * Theming.spacingMultiplier)

                    MatusText {
                        Layout.fillWidth: true
                        text: root.wx.location || "Weather"
                        elide: Text.ElideRight
                        color: root.onSurface
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.DemiBold
                    }

                    MatusText {
                        Layout.fillWidth: true
                        text: root.wx.description || root.wx.location || "Weather"
                        opacity: root.dimOpacity
                        elide: Text.ElideRight
                        color: root.onSurface
                        size: Theming.fontSizeSmall
                    }

                    Item {
                        Layout.fillHeight: true
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        WeatherMetricChip {
                            icon: "humidity_mid"
                            value: root.wx.humidity
                        }

                        Rectangle {
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: Math.round(10 * Theming.paddingMultiplier)
                            Layout.leftMargin: Math.round(4 * Theming.spacingMultiplier)
                            Layout.rightMargin: Math.round(4 * Theming.spacingMultiplier)
                            color: root.dividerColor
                        }

                        WeatherMetricChip {
                            icon: "air"
                            value: root.wx.windSpeed
                        }
                    }
                }
            }
        }
    }

    // --- 1x3 Wide Panoramic Glance: Header + Ambient Metrics + Sunrise/Sunset ---
    Component {
        id: oneByThreeContent

        Item {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Math.round(14 * Theming.paddingMultiplier)
                spacing: Math.round(8 * Theming.spacingMultiplier)

                WeatherWideHeader {}

                Item {
                    Layout.fillHeight: true
                }

                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: Math.round(5 * Theming.spacingMultiplier)
                    spacing: Math.round(16 * Theming.spacingMultiplier)

                    WeatherMetricChip {
                        icon: "humidity_mid"
                        value: root.wx.humidity
                    }

                    WeatherMetricChip {
                        icon: "cloud"
                        value: root.wx.cloudCover
                    }

                    WeatherMetricChip {
                        icon: "air"
                        value: root.wx.windSpeed
                    }

                    WeatherMetricChip {
                        icon: "speed"
                        value: root.wx.pressure
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    ColumnLayout {
                        visible: root.wx.sunrise !== "" && root.wx.sunset !== ""
                        Layout.topMargin: Math.round(-4 * Theming.paddingMultiplier)
                        Layout.rightMargin: Math.round(5 * Theming.spacingMultiplier)
                        spacing: Math.round(2 * Theming.spacingMultiplier)

                        WeatherMetricChip {
                            icon: "wb_twilight"
                            value: root.wx.sunrise
                        }

                        WeatherMetricChip {
                            icon: "nights_stay"
                            value: root.wx.sunset
                        }
                    }
                }
            }
        }
    }

    // --- 2x3 Expanded Metric Grid: Header + Fading Divider + 3x2 Metric Tiles ---
    Component {
        id: twoByThreeContent

        Item {
            anchors.fill: parent

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Math.round(14 * Theming.paddingMultiplier)
                spacing: Math.round(10 * Theming.spacingMultiplier)

                WeatherWideHeader {}

                // Fading horizontal divider
                Item {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 2

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width - Math.round(48 * Theming.paddingMultiplier)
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
                                color: root.onSurface
                            }
                            GradientStop {
                                position: 0.8
                                color: root.onSurface
                            }
                            GradientStop {
                                position: 1.0
                                color: "transparent"
                            }
                        }
                    }
                }

                // 3x2 Grid of elevated metric tiles
                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    columns: 3
                    rowSpacing: Math.round(8 * Theming.spacingMultiplier)
                    columnSpacing: Math.round(8 * Theming.spacingMultiplier)

                    WeatherMetricTile {
                        icon: "humidity_mid"
                        value: root.wx.humidity
                        label: "Humidity"
                        highlighted: true
                    }

                    WeatherMetricTile {
                        icon: "air"
                        value: root.wx.windSpeed
                        label: "Wind"
                    }

                    WeatherMetricTile {
                        icon: "cloud"
                        value: root.wx.cloudCover
                        label: "Cloud cover"
                        highlighted: true
                    }

                    WeatherMetricTile {
                        icon: "thermostat"
                        value: root.wx.feelsLike
                        label: "Feels like"
                    }

                    WeatherMetricTile {
                        icon: "rainy"
                        value: root.wx.precipitation
                        label: "Precipitation"
                        highlighted: true
                    }

                    WeatherMetricTile {
                        icon: "speed"
                        value: root.wx.pressure
                        label: "Pressure"
                    }
                }
            }
        }
    }

    // =========================================================================
    // INLINE REUSABLE COMPONENTS
    // =========================================================================

    // Condition cookie icon with M3 12-sided organic shape
    component WeatherCookieIcon: MaterialShape {
        id: cookie

        // --- Public API ---
        property real glyphSize: Math.round(24 * Theming.fontMultiplier)

        implicitWidth: Math.round(48 * Theming.paddingMultiplier)
        implicitHeight: Math.round(48 * Theming.paddingMultiplier)
        Layout.preferredWidth: implicitWidth
        Layout.preferredHeight: implicitHeight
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

    // Metric chip: compact icon + value readout (normal for 1x2, large for 1x3)
    component WeatherMetricChip: Row {
        id: chip

        // --- Public API ---
        property string icon
        property string value
        property bool large: false

        spacing: Math.round(4 * Theming.spacingMultiplier)

        MatusIcon {
            id: chipIcon

            anchors.verticalCenter: parent.verticalCenter
            text: chip.icon
            color: root.onSurface
            opacity: root.dimOpacity
            font.pixelSize: Math.round(14 * Theming.fontMultiplier)
        }

        MatusText {
            id: chipText

            anchors.verticalCenter: parent.verticalCenter
            text: chip.value || "--"
            color: root.onSurface
            opacity: root.dimOpacity
            size: Theming.fontSizeSmallie
            weight: MatusText.Weight.Medium
        }
    }

    // Metric tile for the expanded 2x3 grid
    component WeatherMetricTile: Rectangle {
        id: tile

        // --- Public API ---
        property string icon
        property string value
        property string label
        property bool highlighted: false

        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: Math.round(18 * Theming.radiusMultiplier)
        color: root.tileNormalFill
        border.width: root.cardBorderWidth
        border.color: root.cardBorderColor
        state: tile.highlighted ? "highlighted" : "normal"

        states: [
            State {
                name: "normal"

                PropertyChanges {
                    target: tile
                    color: root.tileNormalFill
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorderColor
                }

                PropertyChanges {
                    target: tileIcon
                    color: root.onSurface
                }
            },
            State {
                name: "highlighted"

                PropertyChanges {
                    target: tile
                    color: root.tileHighlightFill
                    border.width: root.tileHighlightBorderWidth
                    border.color: root.tileHighlightBorder
                }

                PropertyChanges {
                    target: tileIcon
                    color: root.accentColor
                }
            }
        ]

        ColumnLayout {
            anchors.centerIn: parent
            spacing: Math.round(3 * Theming.spacingMultiplier)

            MatusIcon {
                id: tileIcon

                Layout.alignment: Qt.AlignHCenter
                text: tile.icon
                color: root.onSurface
                font.pixelSize: Math.round(20 * Theming.fontMultiplier)
            }

            MatusText {
                Layout.alignment: Qt.AlignHCenter
                text: tile.value || "--"
                color: root.onSurface
                size: Theming.fontSizeSmallie
                weight: MatusText.Weight.DemiBold
            }

            MatusText {
                Layout.alignment: Qt.AlignHCenter
                text: tile.label
                opacity: root.dimOpacity
                color: root.onSurface
                size: Theming.fontSizeSmaller
                weight: MatusText.Weight.Medium
            }
        }
    }

    // Wide header shared by 1x3 and 2x3
    component WeatherWideHeader: RowLayout {
        Layout.fillWidth: true
        spacing: Math.round(12 * Theming.spacingMultiplier)

        MatusText {
            Layout.alignment: Qt.AlignTop
            text: root.wx.temperature
            color: root.accentColor
            size: Math.round(38 * Theming.fontMultiplier)
            weight: MatusText.Weight.DemiBold
        }

        ColumnLayout {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            spacing: Math.round(-2 * Theming.spacingMultiplier)

            MatusText {
                Layout.fillWidth: true
                text: root.wx.description || "Weather"
                elide: Text.ElideRight
                color: root.onSurface
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.DemiBold
            }

            MatusText {
                Layout.fillWidth: true
                text: root.wx.location
                opacity: root.dimOpacity
                elide: Text.ElideRight
                color: root.onSurface
                size: Theming.fontSizeSmallie
            }
        }

        WeatherCookieIcon {
            Layout.topMargin: Math.round(-4 * Theming.paddingMultiplier)
            Layout.alignment: Qt.AlignVCenter
            Layout.preferredWidth: implicitWidth
            Layout.preferredHeight: implicitHeight
            implicitWidth: Math.round(48 * Theming.paddingMultiplier)
            implicitHeight: Math.round(48 * Theming.paddingMultiplier)
            glyphSize: Math.round(24 * Theming.fontMultiplier)
        }
    }
}
