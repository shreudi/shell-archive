pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Weather card widget (end4-pC WeatherWidget port): primary-container card in
// three width modes (1x1 icon+temp, 1x2 panel+details, 1x3 full header+metrics)
// with an optional expanded 2x3 six-tile metric grid on 1x3.
// ALOT OF THE STUFF HERE ARE UNSCALED TO PRESERVE LOOK
Item {
    id: root

    // --- Local State ---
    readonly property var cfg: MatusConfig.backgroundWidgets.weather.card
    readonly property var wx: MatusWeatherService

    // Colors (matugen roles picked by config; on-colors follow the M3 pairing)
    readonly property color bgColor: Theming.roleColor(root.cfg.backgroundColor)
    readonly property color bgColorOn: Theming.roleOnColor(root.cfg.backgroundColor)
    readonly property color accentColor: Theming.roleColor(root.cfg.accentColor)
    readonly property color accentColorOn: Theming.roleOnColor(root.cfg.accentColor)

    // Card geometry — end4-pC port constants, unscaled
    readonly property real cardSpacing: 12
    readonly property real singleWidth: 132
    readonly property real cardHeight: 120
    readonly property real doubleHeight: root.cardHeight * 2 + root.cardSpacing
    readonly property real snapWidth1: root.singleWidth
    readonly property real snapWidth2: root.singleWidth * 2 + root.cardSpacing
    readonly property real snapWidth3: root.singleWidth * 3 + root.cardSpacing * 2
    readonly property bool isExpanded: root.cfg.sizeMode === "1x3" && root.cfg.expanded

    implicitWidth: root.cfg.sizeMode === "1x1" ? root.snapWidth1 : root.cfg.sizeMode === "1x2" ? root.snapWidth2 : root.snapWidth3
    implicitHeight: root.isExpanded ? root.doubleHeight : root.cardHeight
    // Self-size the root — the wrapper reads implicit* only (AtAGlance pattern)
    width: implicitWidth
    height: implicitHeight

    // Pre-entrance state — PopAnim.start() animates to final values (sibling widgets)
    opacity: 0.0

    scale: 0.9

    Component.onCompleted: Qt.callLater(popAnim.start)

    // Mode morph — effects family, a resize must never overshoot
    Behavior on implicitWidth {
        NumberAnimation {
            duration: MatusMotion.durationSlowEffects
            easing.bezierCurve: MatusMotion.curveDefaultEffects
        }
    }

    Behavior on implicitHeight {
        NumberAnimation {
            duration: MatusMotion.durationSlowEffects
            easing.bezierCurve: MatusMotion.curveDefaultEffects
        }
    }

    PopAnim {
        id: popAnim

        target: root
    }

    // Weather card — one mode content visible at a time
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

    // --- Inline Component Definitions ---

    // Card header shared by 1x3 and 2x3: big temp, description+city, cookie glyph
    component WideHeader: RowLayout {
        Layout.fillWidth: true
        spacing: 12

        Text {
            Layout.alignment: Qt.AlignTop
            text: root.wx.temperature
            color: root.accentColor
            renderType: Text.NativeRendering
            font.family: Theming.fontFamily
            font.pixelSize: 40
            font.variableAxes: Theming.fontAxesBold
        }

        ColumnLayout {
            Layout.alignment: Qt.AlignVCenter
            Layout.fillWidth: true
            spacing: -2

            Text {
                Layout.fillWidth: true
                text: root.wx.description
                elide: Text.ElideRight
                color: root.bgColorOn
                renderType: Text.NativeRendering
                font.family: Theming.fontFamily
                font.pixelSize: 13
                font.variableAxes: Theming.fontAxesDemiBold
            }

            Text {
                Layout.fillWidth: true
                text: root.wx.location
                opacity: 0.6
                elide: Text.ElideRight
                color: root.bgColorOn
                renderType: Text.NativeRendering
                font.family: Theming.fontFamily
                font.pixelSize: 11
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

    // 1x1 — cookie condition icon, big temperature, city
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

        Text {
            text: root.wx.temperature
            color: root.bgColorOn
            renderType: Text.NativeRendering
            font.family: Theming.fontFamily
            font.pixelSize: 32
            font.variableAxes: Theming.fontAxesBold
        }

        Text {
            Layout.fillWidth: true
            text: root.wx.location
            opacity: 0.6
            elide: Text.ElideRight
            color: root.bgColorOn
            renderType: Text.NativeRendering
            font.family: Theming.fontFamily
            font.pixelSize: 11
        }
    }

    // 1x2 — accent condition panel + city/description and a humidity/wind row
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

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: root.wx.temperature
                    opacity: 0.7
                    color: root.accentColorOn
                    renderType: Text.NativeRendering
                    font.family: Theming.fontFamily
                    font.pixelSize: 15
                    font.variableAxes: Theming.fontAxesBold
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 14
            Layout.leftMargin: 12
            spacing: 4

            Text {
                Layout.fillWidth: true
                text: root.wx.location
                elide: Text.ElideRight
                color: root.bgColorOn
                renderType: Text.NativeRendering
                font.family: Theming.fontFamily
                font.pixelSize: 13
                font.variableAxes: Theming.fontAxesDemiBold
            }

            Text {
                Layout.fillWidth: true
                text: root.wx.description
                opacity: 0.6
                elide: Text.ElideRight
                color: root.bgColorOn
                renderType: Text.NativeRendering
                font.family: Theming.fontFamily
                font.pixelSize: 11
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

    // 1x3 — header + one row of ambient metrics and a sunrise/sunset column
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

    // 2x3 — header, fading divider and a 3x2 grid of metric tiles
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

    // Cookie12-sided condition glyph in an accent disc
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

    // Inline icon + value metric readout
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

        Text {
            text: chip.value
            opacity: 0.6
            color: root.bgColorOn
            renderType: Text.NativeRendering
            font.family: Theming.fontFamily
            font.pixelSize: 11
        }
    }

    // Metric tile of the expanded 2x3 grid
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

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: tile.value
                color: root.bgColorOn
                renderType: Text.NativeRendering
                font.family: Theming.fontFamily
                font.pixelSize: 12
                font.variableAxes: Theming.fontAxesDemiBold
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: tile.label
                opacity: 0.6
                color: root.bgColorOn
                renderType: Text.NativeRendering
                font.family: Theming.fontFamily
                font.pixelSize: 11
            }
        }
    }
}
