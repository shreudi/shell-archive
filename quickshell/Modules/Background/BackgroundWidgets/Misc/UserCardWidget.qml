pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual

// Material 3 Expressive User Profile desktop widget: avatar tile, time-of-day greeting,
// wallpaper hero profile card, and segmented uptime stats deck across 1x1, 1x2, 2x2, and 2x3 size modes.
// One shared content tree driven by a style state machine.
Item {
    id: root

    // --- Public API ---
    property string sizeMode: "2x2"
    property string style: MatusConfig.backgroundWidgets.usercard.style || "material"

    readonly property bool isMaterial: root.style === "material"
    readonly property bool isBlur: root.style === "blur"
    readonly property bool isGlass: root.style === "glass"

    // --- Media & User State ---
    readonly property string username: MatusSystemService.username || "User"
    readonly property string hostname: MatusSystemService.hostname || ""
    readonly property string avatarSource: MatusFaceService.faceUrl
    readonly property string wallpaperSource: MatusWallpaperService.stillImageUrl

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

    // --- Time of Day & Weather State ---
    readonly property string greetingIcon: {
        const h = clock.date.getHours();
        if (h >= 5 && h < 12)
            return "wb_sunny";
        if (h >= 12 && h < 18)
            return "wb_twilight";
        return "nights_stay";
    }
    readonly property string greetingText: {
        const h = clock.date.getHours();
        if (h >= 5 && h < 12)
            return "Good Morning";
        if (h >= 12 && h < 18)
            return "Good Afternoon";
        return "Good Evening";
    }
    readonly property string todayString: "Today • " + clock.date.toLocaleDateString(Qt.locale(), "dddd, d MMM")
    readonly property var quip: {
        const desc = (MatusWeatherService.description || "").toLowerCase();
        if (desc.includes("rain") || desc.includes("drizzle") || desc.includes("shower"))
            return {
                "text": "Raining, grab a warm drink",
                "icon": "coffee"
            };
        if (desc.includes("clear") || desc.includes("sun"))
            return {
                "text": "Clear skies, good day to touch grass",
                "icon": "eco"
            };
        if (desc.includes("cloud") || desc.includes("overcast") || desc.includes("fog") || desc.includes("mist"))
            return {
                "text": "A bit cloudy outside today",
                "icon": "cloud"
            };
        if (desc.includes("snow") || desc.includes("sleet") || desc.includes("flurr") || desc.includes("ice"))
            return {
                "text": "Snowing outside, stay cozy",
                "icon": "ac_unit"
            };
        if (desc.includes("thunder") || desc.includes("storm") || desc.includes("lightning"))
            return {
                "text": "Thunderstorm outside",
                "icon": "thunderstorm"
            };
        return {
            "text": MatusWeatherService.description ? MatusWeatherService.description : "Have a productive day",
            "icon": MatusWeatherService.iconName ? MatusWeatherService.iconName : "auto_awesome"
        };
    }

    // --- Uptime Split Tokens ---
    readonly property int uptimeMinutesTotal: Math.max(0, Math.floor((clock.date.getTime() - MatusSystemService.bootTimeMs) / 60000))
    readonly property int uptimeDays: Math.floor(root.uptimeMinutesTotal / 1440)
    readonly property int uptimeHours: Math.floor((root.uptimeMinutesTotal % 1440) / 60)
    readonly property int uptimeMinutes: root.uptimeMinutesTotal % 60
    readonly property string compactUptime: {
        if (root.uptimeDays > 0)
            return root.uptimeDays + "d " + root.uptimeHours + "h";
        if (root.uptimeHours > 0)
            return root.uptimeHours + "h " + root.uptimeMinutes + "m";
        return root.uptimeMinutes + "m";
    }

    // --- Layout & Dimension Tokens ---
    readonly property real cardSpacing: Math.round(12 * Theming.spacingMultiplier)
    readonly property real singleWidth: Math.round(132 * Theming.paddingMultiplier)
    readonly property real cardHeight: Math.round(128 * Theming.paddingMultiplier)
    readonly property real doubleCardHeight: Math.round(root.cardHeight * 2 + root.cardSpacing)
    readonly property real cornerRadius: Math.round(26 * Theming.radiusMultiplier)

    readonly property real snapWidth1: root.singleWidth
    readonly property real snapWidth2: root.singleWidth * 2 + root.cardSpacing
    readonly property real snapWidth3: root.singleWidth * 3 + root.cardSpacing * 2

    // --- Style State Machine ---
    readonly property color onSurface: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
    readonly property real dimOpacity: 0.65

    // Hairline card chrome — glass only (material and blur have zero borders)
    readonly property real cardBorderWidth: root.isGlass ? 1 : 0
    readonly property color cardBorderColor: Theming.withAlpha(root.onSurface, 0.12)

    // Shared surface & chip fills
    readonly property color chipFill: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.08) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.16) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.75))
    readonly property color iconBtnBg: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.10) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.18) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.85))
    readonly property color iconBtnOn: root.onSurface
    readonly property color dividerColor: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.15) : Theming.withAlpha(root.onSurface, 0.12)

    // Lock pill button tokens
    readonly property color lockBtnFillIdle: root.isMaterial ? Theming.primaryContainerOn : Theming.primary
    readonly property color lockBtnFillHover: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.90) : Theming.withAlpha(Theming.primary, 0.90)
    readonly property color lockBtnFillPress: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.80) : Theming.mix(Theming.primary, Theming.primaryOn, 0.75)
    readonly property color lockBtnOn: root.isMaterial ? Theming.primaryContainer : Theming.primaryOn

    // --- Geometry & Dimensions ---
    readonly property real targetWidth: {
        switch (root.sizeMode) {
        case "1x1":
            return root.snapWidth1;
        case "1x2":
        case "2x2":
            return root.snapWidth2;
        case "2x3":
        default:
            return root.snapWidth3;
        }
    }
    readonly property real targetHeight: {
        switch (root.sizeMode) {
        case "1x1":
        case "1x2":
            return root.cardHeight;
        case "2x2":
        case "2x3":
        default:
            return root.doubleCardHeight;
        }
    }

    property real widgetWidth: targetWidth
    property real widgetHeight: targetHeight

    // --- Functions ---
    function lockNow() {
        Hyprland.dispatch("hl.dsp.global('matushell:lock')");
    }

    // --- Layout & Dimensions ---
    implicitWidth: widgetWidth
    implicitHeight: widgetHeight
    width: implicitWidth
    height: implicitHeight
    state: root.sizeMode

    states: [
        State {
            name: "1x1"

            PropertyChanges {
                target: root
                widgetWidth: root.snapWidth1
                widgetHeight: root.cardHeight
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
                widgetWidth: root.snapWidth2
                widgetHeight: root.cardHeight
            }

            PropertyChanges {
                target: contentLoader
                sourceComponent: oneByTwoContent
            }
        },
        State {
            name: "2x2"

            PropertyChanges {
                target: root
                widgetWidth: root.snapWidth2
                widgetHeight: root.doubleCardHeight
            }

            PropertyChanges {
                target: contentLoader
                sourceComponent: twoByTwoContent
            }
        },
        State {
            name: "2x3"

            PropertyChanges {
                target: root
                widgetWidth: root.snapWidth3
                widgetHeight: root.doubleCardHeight
            }

            PropertyChanges {
                target: contentLoader
                sourceComponent: twoByThreeContent
            }
        }
    ]

    Behavior on widgetWidth {
        NumberAnimation {
            duration: MatusMotion.durationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveDefaultSpatial
        }
    }

    Behavior on widgetHeight {
        NumberAnimation {
            duration: MatusMotion.durationDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveDefaultSpatial
        }
    }

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }

    // Style backdrop: ambient wallpaper (glass), flat M3 surface (material) or live dither blur (blur)
    Loader {
        anchors.fill: parent
        sourceComponent: root.isMaterial ? materialBackdrop : (root.isBlur ? blurBackdrop : glassBackdrop)
    }

    // Shared content loader, driven by root.state
    Loader {
        id: contentLoader

        anchors.fill: parent
        sourceComponent: twoByTwoContent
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

            Rectangle {
                anchors.fill: parent
                color: Theming.withAlpha(Theming.surfaceContainer, root.wallpaperSource !== "" ? 0.70 : 0.95)
                radius: root.cornerRadius
            }

            Rectangle {
                anchors.fill: parent
                radius: root.cornerRadius
                border.width: root.cardBorderWidth
                border.color: Theming.withAlpha(Theming.primary, 0.18)
                gradient: Gradient {
                    orientation: Gradient.Vertical

                    GradientStop {
                        position: 0.0
                        color: Theming.withAlpha("#ffffff", 0.16)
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
            color: Theming.primaryContainer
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
                rimGlow: 0
                canvasX: root.canvasX
                canvasY: root.canvasY
                screenWidth: root.screenWidth
                screenHeight: root.screenHeight
            }

            Rectangle {
                anchors.fill: parent
                radius: root.cornerRadius
                color: Theming.withAlpha("#ffffff", 0.12)
            }
        }
    }

    // =========================================================================
    // SHARED SIZE-MODE CONTENT VIEWS
    // =========================================================================

    // --- 1x1 Compact Avatar Tile Mode ---
    Component {
        id: oneByOneContent

        Item {
            anchors.fill: parent

            MatusMaskedImage {
                anchors.fill: parent
                radius: root.cornerRadius
                color: Theming.surfaceContainerHigh
                source: root.avatarSource
                sourceSize: Qt.size(264, 264)
                fallbackIcon: "person"
                fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.40)
                fallbackIconSize: Math.round(root.cardHeight * 0.40)
            }

            MouseArea {
                id: tileMouseArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: MatusOverlays.toggleHub()
                onDoubleClicked: root.lockNow()
            }
        }
    }

    // --- 1x2 Horizontal Greeting & Status Card Mode ---
    Component {
        id: oneByTwoContent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(12 * Theming.spacingMultiplier)

            // Avatar Squircle Thumbnail
            MatusMaskedImage {
                Layout.preferredWidth: Math.round(88 * Theming.paddingMultiplier)
                Layout.preferredHeight: Math.round(88 * Theming.paddingMultiplier)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(18 * Theming.paddingMultiplier)
                color: Theming.surfaceContainerHigh
                source: root.avatarSource
                sourceSize: Qt.size(200, 200)
                fallbackIcon: "person"
                fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.40)
                fallbackIconSize: Math.round(34 * Theming.paddingMultiplier)
            }

            // Greeting & Metadata Column
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Math.round(2 * Theming.spacingMultiplier)

                // Time of day badge row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(4 * Theming.spacingMultiplier)

                    MatusIcon {
                        font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                        text: root.greetingIcon
                        color: Theming.primary
                    }

                    MatusText {
                        text: root.greetingText
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.Medium
                        color: Theming.primary
                    }
                }

                // Username header
                MatusText {
                    Layout.fillWidth: true
                    text: "Hi, " + root.username + "!"
                    size: Theming.fontSizeLarge
                    weight: MatusText.Weight.DemiBold
                    color: root.onSurface
                    elide: Text.ElideRight
                }

                // Localized date subtitle
                MatusText {
                    Layout.fillWidth: true
                    text: root.todayString
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Regular
                    color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                    elide: Text.ElideRight
                }

                Item {
                    Layout.fillHeight: true
                }

                // Bottom session shortcuts row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    // Compact uptime chip
                    Rectangle {
                        Layout.maximumWidth: Math.round(100 * Theming.paddingMultiplier)
                        implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                        implicitWidth: uptimeRow.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                        radius: height / 2
                        color: root.chipFill
                        border.width: root.cardBorderWidth
                        border.color: root.cardBorderColor

                        RowLayout {
                            id: uptimeRow

                            anchors.centerIn: parent
                            spacing: Math.round(4 * Theming.spacingMultiplier)

                            MatusIcon {
                                font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                                text: "schedule"
                                color: Theming.withAlpha(root.onSurface, 0.70)
                            }

                            MatusText {
                                text: "Up " + root.compactUptime
                                size: Theming.fontSizeSmaller
                                weight: MatusText.Weight.Regular
                                color: Theming.withAlpha(root.onSurface, 0.70)
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    // Lock button: using the same icon button component as 2x2
                    MatusIconButton {
                        iconName: "lock"
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Math.round(14 * Theming.paddingMultiplier)
                        engage: MatusIconButton.Engage.Leap
                        morphShape: MaterialShape.Shape.Cookie9Sided
                        bgColor: root.iconBtnBg
                        hoverColor: Theming.primary
                        iconColor: root.iconBtnOn
                        hoverIconColor: Theming.primaryOn
                        rippleColor: Theming.primary
                        onClicked: root.lockNow()
                    }
                }
            }
        }
    }

    // --- 2x2 Square Hero Card Mode ---
    Component {
        id: twoByTwoContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Top Hero Wallpaper Banner (92px) — without redundant top settings button
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(92 * Theming.paddingMultiplier)

                // Clipped Wallpaper Banner Image
                ClippingRectangle {
                    anchors.fill: parent
                    radius: Math.round(16 * Theming.paddingMultiplier)
                    color: Theming.surfaceContainerHigh

                    Image {
                        anchors.fill: parent
                        source: root.wallpaperSource
                        sourceSize: Qt.size(512, 256)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        visible: root.wallpaperSource !== ""
                    }
                }

                // Floating circular avatar
                MatusMaskedImage {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: Math.round(10 * Theming.paddingMultiplier)
                    anchors.bottomMargin: -Math.round(14 * Theming.paddingMultiplier)
                    width: Math.round(64 * Theming.paddingMultiplier)
                    height: width
                    radius: width / 2
                    color: Theming.surfaceContainer
                    source: root.avatarSource
                    sourceSize: Qt.size(160, 160)
                    fallbackIcon: "person"
                    fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.50)
                    fallbackIconSize: Math.round(28 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "transparent"
                        border.width: 2
                        border.color: Theming.surfaceContainer
                    }
                }
            }

            // Spacing offset for overlapping avatar
            Item {
                Layout.preferredHeight: Math.round(8 * Theming.paddingMultiplier)
            }

            // User Identity Info Column
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    MatusText {
                        text: root.username
                        size: Theming.fontSizeLarge
                        weight: MatusText.Weight.DemiBold
                        color: root.onSurface
                        elide: Text.ElideRight
                    }

                    // Hostname chip
                    Rectangle {
                        implicitHeight: Math.round(18 * Theming.paddingMultiplier)
                        implicitWidth: hostText.implicitWidth + Math.round(8 * Theming.paddingMultiplier)
                        radius: height / 2
                        color: Theming.withAlpha(Theming.primary, 0.15)
                        visible: root.hostname !== ""

                        MatusText {
                            id: hostText

                            anchors.centerIn: parent
                            text: "@" + root.hostname
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Medium
                            color: Theming.primary
                        }
                    }
                }

                MatusText {
                    Layout.fillWidth: true
                    text: "Up • " + MatusSystemService.uptimeString
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Regular
                    color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                    elide: Text.ElideRight
                }
            }

            // Weather Glance Chip
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                radius: Math.round(8 * Theming.radiusMultiplier)
                color: root.chipFill
                border.width: root.cardBorderWidth
                border.color: root.cardBorderColor

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(8 * Theming.paddingMultiplier)
                    anchors.rightMargin: Math.round(8 * Theming.paddingMultiplier)
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    MatusIcon {
                        font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                        text: root.quip.icon
                        color: Theming.primary
                    }

                    MatusText {
                        Layout.fillWidth: true
                        text: root.quip.text
                        size: Theming.fontSizeSmallie
                        weight: MatusText.Weight.Regular
                        color: root.onSurface
                        opacity: 0.85
                        elide: Text.ElideRight
                    }
                }
            }

            Item {
                Layout.fillHeight: true
            }

            // Action Buttons Deck Row (Lock, Settings, Power)
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                UserLockPillButton {
                    Layout.fillWidth: true
                    buttonHeight: Math.round(36 * Theming.paddingMultiplier)
                    onClicked: root.lockNow()
                }

                MatusIconButton {
                    iconName: "settings"
                    buttonSize: Math.round(36 * Theming.paddingMultiplier)
                    iconSize: Math.round(17 * Theming.paddingMultiplier)
                    engage: MatusIconButton.Engage.Leap
                    morphShape: MaterialShape.Shape.Cookie9Sided
                    bgColor: root.iconBtnBg
                    hoverColor: Theming.primary
                    iconColor: root.iconBtnOn
                    hoverIconColor: Theming.primaryOn
                    rippleColor: Theming.primary
                    onClicked: MatusOverlays.toggleHub()
                }

                MatusIconButton {
                    iconName: "power_settings_new"
                    buttonSize: Math.round(36 * Theming.paddingMultiplier)
                    iconSize: Math.round(17 * Theming.paddingMultiplier)
                    engage: MatusIconButton.Engage.Leap
                    morphShape: MaterialShape.Shape.Cookie9Sided
                    bgColor: root.iconBtnBg
                    hoverColor: Theming.error
                    iconColor: root.iconBtnOn
                    hoverIconColor: Theming.errorOn
                    rippleColor: Theming.error
                    onClicked: MatusOverlays.togglePowerMenu()
                }
            }
        }
    }

    // --- 2x3 Full Banner Stats Deck Mode ---
    Component {
        id: twoByThreeContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(14 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Top Hero Wallpaper Banner (112px)
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(112 * Theming.paddingMultiplier)

                // Clipped Wallpaper Banner Image
                ClippingRectangle {
                    anchors.fill: parent
                    radius: Math.round(18 * Theming.paddingMultiplier)
                    color: Theming.surfaceContainerHigh

                    Image {
                        anchors.fill: parent
                        source: root.wallpaperSource
                        sourceSize: Qt.size(800, 320)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        visible: root.wallpaperSource !== ""
                    }

                    // Top-right Settings Button
                    MatusIconButton {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                        iconName: "settings"
                        buttonSize: Math.round(30 * Theming.paddingMultiplier)
                        iconSize: Math.round(16 * Theming.paddingMultiplier)
                        engage: MatusIconButton.Engage.Leap
                        morphShape: MaterialShape.Shape.Cookie9Sided
                        bgColor: Theming.withAlpha(Theming.surface, 0.65)
                        hoverColor: Theming.primary
                        iconColor: Theming.surfaceOn
                        hoverIconColor: Theming.primaryOn
                        rippleColor: Theming.primary
                        onClicked: MatusOverlays.toggleHub()
                    }
                }

                // Floating circular avatar overlapping hero banner
                MatusMaskedImage {
                    anchors.left: parent.left
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: Math.round(14 * Theming.paddingMultiplier)
                    anchors.bottomMargin: -Math.round(16 * Theming.paddingMultiplier)
                    width: Math.round(72 * Theming.paddingMultiplier)
                    height: width
                    radius: width / 2
                    color: Theming.surfaceContainer
                    source: root.avatarSource
                    sourceSize: Qt.size(180, 180)
                    fallbackIcon: "person"
                    fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.50)
                    fallbackIconSize: Math.round(32 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "transparent"
                        border.width: 2
                        border.color: Theming.surfaceContainer
                    }
                }
            }

            // Spacing offset for overlapping avatar
            Item {
                Layout.preferredHeight: Math.round(8 * Theming.paddingMultiplier)
            }

            // Profile Info & Greeting Row
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(10 * Theming.spacingMultiplier)

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        MatusText {
                            text: root.username
                            size: Theming.fontSizeLarge
                            weight: MatusText.Weight.DemiBold
                            color: root.onSurface
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            implicitHeight: Math.round(20 * Theming.paddingMultiplier)
                            implicitWidth: hostText3.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                            radius: height / 2
                            color: Theming.withAlpha(Theming.primary, 0.15)
                            visible: root.hostname !== ""

                            MatusText {
                                id: hostText3

                                anchors.centerIn: parent
                                text: "@" + root.hostname
                                size: Theming.fontSizeSmaller
                                weight: MatusText.Weight.Medium
                                color: Theming.primary
                            }
                        }
                    }

                    MatusText {
                        Layout.fillWidth: true
                        text: root.greetingText + " • " + root.todayString
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.Regular
                        color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                        elide: Text.ElideRight
                    }
                }

                // Weather Glance chip on the right
                Rectangle {
                    implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                    implicitWidth: quipRow.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
                    radius: Math.round(8 * Theming.radiusMultiplier)
                    color: root.chipFill
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorderColor

                    RowLayout {
                        id: quipRow

                        anchors.centerIn: parent
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        MatusIcon {
                            font.pixelSize: Math.round(14 * Theming.fontMultiplier)
                            text: root.quip.icon
                            color: Theming.primary
                        }

                        MatusText {
                            text: root.quip.text
                            size: Theming.fontSizeSmaller
                            weight: MatusText.Weight.Regular
                            color: root.onSurface
                            opacity: 0.85
                        }
                    }
                }
            }

            // Segmented Uptime Stats & Actions Row
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Math.round(10 * Theming.spacingMultiplier)

                // 3-Column Uptime Counters Card
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Math.round(16 * Theming.radiusMultiplier)
                    color: root.chipFill
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorderColor

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                        spacing: 0

                        UserStatColumn {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignCenter
                            statValue: root.uptimeDays
                            statLabel: "days"
                            statWeight: MatusText.Weight.DemiBold
                        }

                        Rectangle {
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: Math.round(28 * Theming.paddingMultiplier)
                            color: root.dividerColor
                        }

                        UserStatColumn {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignCenter
                            statValue: root.uptimeHours
                            statLabel: "hours"
                            statWeight: MatusText.Weight.DemiBold
                        }

                        Rectangle {
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: Math.round(28 * Theming.paddingMultiplier)
                            color: root.dividerColor
                        }

                        UserStatColumn {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignCenter
                            statValue: root.uptimeMinutes
                            statLabel: "min"
                            statWeight: MatusText.Weight.DemiBold
                        }
                    }
                }

                // Action buttons row
                RowLayout {
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    UserLockPillButton {
                        implicitWidth: Math.round(104 * Theming.paddingMultiplier)
                        buttonHeight: Math.round(44 * Theming.paddingMultiplier)
                        onClicked: root.lockNow()
                    }

                    MatusIconButton {
                        iconName: "power_settings_new"
                        buttonSize: Math.round(44 * Theming.paddingMultiplier)
                        iconSize: Math.round(19 * Theming.paddingMultiplier)
                        engage: MatusIconButton.Engage.Leap
                        morphShape: MaterialShape.Shape.Cookie9Sided
                        bgColor: root.iconBtnBg
                        hoverColor: Theming.error
                        iconColor: root.iconBtnOn
                        hoverIconColor: Theming.errorOn
                        rippleColor: Theming.error
                        onClicked: MatusOverlays.togglePowerMenu()
                    }
                }
            }
        }
    }

    // =========================================================================
    // INLINE REUSABLE COMPONENTS
    // =========================================================================

    // Primary M3 Lock Pill Button
    component UserLockPillButton: Rectangle {
        id: lockBtn

        // --- Public API ---
        property real buttonHeight: Math.round(36 * Theming.paddingMultiplier)

        signal clicked

        implicitHeight: buttonHeight
        radius: height / 2
        color: root.lockBtnFillIdle
        state: lockMouseArea.containsPress ? "pressed" : (lockMouseArea.containsMouse ? "hovered" : "idle")

        states: [
            State {
                name: "idle"

                PropertyChanges {
                    target: lockBtn
                    color: root.lockBtnFillIdle
                }
            },
            State {
                name: "hovered"

                PropertyChanges {
                    target: lockBtn
                    color: root.lockBtnFillHover
                }
            },
            State {
                name: "pressed"

                PropertyChanges {
                    target: lockBtn
                    color: root.lockBtnFillPress
                }
            }
        ]

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        RowLayout {
            anchors.centerIn: parent
            spacing: Math.round(6 * Theming.spacingMultiplier)

            MatusIcon {
                font.pixelSize: Math.round(16 * Theming.fontMultiplier)
                text: "lock"
                fill: 1
                color: root.lockBtnOn
            }

            MatusText {
                text: "Lock"
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.DemiBold
                color: root.lockBtnOn
            }
        }

        MouseArea {
            id: lockMouseArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: lockBtn.clicked()
        }
    }

    // Single Stat Column (Uptime counter)
    component UserStatColumn: ColumnLayout {
        id: statCol

        // --- Public API ---
        property var statValue: 0
        property string statLabel: ""
        property var statWeight: MatusText.Weight.DemiBold

        spacing: 0

        MatusText {
            Layout.alignment: Qt.AlignHCenter
            text: String(statCol.statValue)
            size: Theming.fontSizeNormal
            weight: statCol.statWeight
            color: root.onSurface
        }

        MatusText {
            Layout.alignment: Qt.AlignHCenter
            text: statCol.statLabel
            size: Theming.fontSizeSmaller
            color: Theming.withAlpha(root.onSurface, root.dimOpacity)
        }
    }
}
