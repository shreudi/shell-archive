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
Item {
    id: root

    // --- Public API ---
    property string sizeMode: "2x2"
    property string style: MatusConfig.backgroundWidgets.usercard.style || "material"
    readonly property bool isMaterial: root.style === "material"
    readonly property bool isBlur: root.style === "blur"
    readonly property bool isGlass: !root.isMaterial && !root.isBlur

    // --- Media & User State ---
    readonly property string username: MatusSystemService.username || "User"
    readonly property string hostname: MatusSystemService.hostname || ""
    readonly property string avatarSource: MatusFaceService.faceUrl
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

    // --- JavaScript Functions ---
    function lockNow() {
        Hyprland.dispatch("hl.dsp.global('matushell:lock')");
    }

    implicitWidth: widgetWidth
    implicitHeight: widgetHeight
    width: implicitWidth
    height: implicitHeight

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

    // Main Container Frame: Glass vs Solid Material vs Dithered Blur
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
    // Ambient Glass Backdrop Container (100% frozen and untouched)
    // =========================================================================
    Component {
        id: glassContainer

        // Dynamic content loader adapting to current sizeMode
        Loader {
            anchors.fill: parent
            sourceComponent: {
                if (root.sizeMode === "1x1")
                    return oneByOneContent;
                if (root.sizeMode === "1x2")
                    return oneByTwoContent;
                if (root.sizeMode === "2x3")
                    return twoByThreeContent;
                return twoByTwoContent;
            }
        }
    }

    // =========================================================================
    // 1x1 Compact Avatar Tile Mode
    // =========================================================================
    Component {
        id: oneByOneContent

        ClippingRectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            color: Theming.surfaceContainer

            // Full-bleed avatar thumbnail
            MatusMaskedImage {
                anchors.fill: parent
                radius: root.cornerRadius
                color: Theming.surfaceContainerHigh
                source: root.avatarSource
                sourceSize: Qt.size(264, 264)
                fallbackIcon: "person"
                fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                fallbackIconSize: Math.round(root.cardHeight * 0.40)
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

    // =========================================================================
    // 1x2 Horizontal Greeting & Status Card Mode
    // =========================================================================
    Component {
        id: oneByTwoContent

        ClippingRectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            color: Theming.surfaceContainer

            // Ambient blurred wallpaper image source
            Image {
                id: bgSource1x2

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
                source: bgSource1x2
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

            // Card content layout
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
                    color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.8)
                    source: root.avatarSource
                    sourceSize: Qt.size(200, 200)
                    fallbackIcon: "person"
                    fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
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
                            weight: MatusText.Weight.DemiBold
                            color: Theming.primary
                        }
                    }

                    // Username header
                    MatusText {
                        Layout.fillWidth: true
                        text: "Hi, " + root.username + "!"
                        size: Theming.fontSizeLarge
                        weight: MatusText.Weight.Bold
                        color: Theming.surfaceOn
                        elide: Text.ElideRight
                    }

                    // Localized date subtitle
                    MatusText {
                        Layout.fillWidth: true
                        text: root.todayString
                        size: Theming.fontSizeSmall
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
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
                            implicitHeight: Math.round(24 * Theming.paddingMultiplier)
                            implicitWidth: uptimeRow.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                            radius: height / 2
                            color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.75)

                            RowLayout {
                                id: uptimeRow

                                anchors.centerIn: parent
                                spacing: Math.round(4 * Theming.spacingMultiplier)

                                MatusIcon {
                                    font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                                    text: "schedule"
                                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                                }

                                MatusText {
                                    text: "Up " + root.compactUptime
                                    size: Theming.fontSizeSmaller
                                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                                }
                            }
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        // Mini Lock button
                        UserCircleButton {
                            iconName: "lock"
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Math.round(14 * Theming.paddingMultiplier)
                            onClicked: root.lockNow()
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // 2x2 Square Hero Card Mode
    // =========================================================================
    Component {
        id: twoByTwoContent

        ClippingRectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            color: Theming.surfaceContainer

            // Ambient blurred wallpaper backdrop
            Image {
                id: bgSource2x2

                anchors.fill: parent
                source: root.wallpaperSource
                sourceSize: Qt.size(512, 512)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                visible: false
            }

            // MultiEffect GPU ambient blur layer
            MultiEffect {
                anchors.fill: parent
                source: bgSource2x2
                blurEnabled: true
                blur: 1.0
                saturation: 0.25
                brightness: -0.22
                visible: root.wallpaperSource !== ""
                opacity: 0.70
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

            // Main Card Content Column
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Math.round(12 * Theming.paddingMultiplier)
                spacing: Math.round(8 * Theming.spacingMultiplier)

                // Top Hero Wallpaper Banner (96px)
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

                        // Gradient fade-down scrim
                        Rectangle {
                            anchors.fill: parent
                            gradient: Gradient {
                                orientation: Gradient.Vertical

                                GradientStop {
                                    position: 0.0
                                    color: "transparent"
                                }
                                GradientStop {
                                    position: 1.0
                                    color: Theming.withAlpha(Theming.surfaceContainer, 0.85)
                                }
                            }
                        }

                        // Top-right Settings Button
                        UserCircleButton {
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: Math.round(6 * Theming.paddingMultiplier)
                            iconName: "settings"
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Math.round(15 * Theming.paddingMultiplier)
                            onClicked: MatusOverlays.toggleHub()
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
                        fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.5)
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
                            weight: MatusText.Weight.Bold
                            color: Theming.surfaceOn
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
                                weight: MatusText.Weight.DemiBold
                                color: Theming.primary
                            }
                        }
                    }

                    MatusText {
                        Layout.fillWidth: true
                        text: "Up • " + MatusSystemService.uptimeString
                        size: Theming.fontSizeSmall
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        elide: Text.ElideRight
                    }
                }

                // Weather Glance Chip
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                    radius: Math.round(8 * Theming.radiusMultiplier)
                    color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.80)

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
                            size: Theming.fontSizeSmaller
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                // Action Buttons Deck Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    UserLockPillButton {
                        Layout.fillWidth: true
                        buttonHeight: Math.round(36 * Theming.paddingMultiplier)
                        onClicked: root.lockNow()
                    }

                    UserCircleButton {
                        iconName: "settings"
                        buttonSize: Math.round(36 * Theming.paddingMultiplier)
                        iconSize: Math.round(17 * Theming.paddingMultiplier)
                        onClicked: MatusOverlays.toggleHub()
                    }

                    UserCircleButton {
                        iconName: "power_settings_new"
                        buttonSize: Math.round(36 * Theming.paddingMultiplier)
                        iconSize: Math.round(17 * Theming.paddingMultiplier)
                        onClicked: MatusOverlays.togglePowerMenu()
                    }
                }
            }
        }
    }

    // =========================================================================
    // 2x3 Full Banner Stats Deck Mode
    // =========================================================================
    Component {
        id: twoByThreeContent

        ClippingRectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            color: Theming.surfaceContainer

            // Ambient blurred wallpaper backdrop
            Image {
                id: bgSource2x3

                anchors.fill: parent
                source: root.wallpaperSource
                sourceSize: Qt.size(800, 480)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: true
                visible: false
            }

            // MultiEffect GPU ambient blur layer
            MultiEffect {
                anchors.fill: parent
                source: bgSource2x3
                blurEnabled: true
                blur: 1.0
                saturation: 0.25
                brightness: -0.22
                visible: root.wallpaperSource !== ""
                opacity: 0.70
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

            // Main Deck Content Column
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Math.round(14 * Theming.paddingMultiplier)
                spacing: Math.round(8 * Theming.spacingMultiplier)

                // Top Hero Wallpaper Banner (118px)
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

                        // Gradient fade-down scrim
                        Rectangle {
                            anchors.fill: parent
                            gradient: Gradient {
                                orientation: Gradient.Vertical

                                GradientStop {
                                    position: 0.0
                                    color: "transparent"
                                }
                                GradientStop {
                                    position: 1.0
                                    color: Theming.withAlpha(Theming.surfaceContainer, 0.85)
                                }
                            }
                        }

                        // Top-right Settings Button
                        UserCircleButton {
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                            iconName: "settings"
                            buttonSize: Math.round(30 * Theming.paddingMultiplier)
                            iconSize: Math.round(16 * Theming.paddingMultiplier)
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
                        fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.5)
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
                                weight: MatusText.Weight.Bold
                                color: Theming.surfaceOn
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
                                    weight: MatusText.Weight.DemiBold
                                    color: Theming.primary
                                }
                            }
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.greetingText + " • " + root.todayString
                            size: Theming.fontSizeSmall
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            elide: Text.ElideRight
                        }
                    }

                    // Weather Glance chip on the right
                    Rectangle {
                        implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                        implicitWidth: quipRow.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
                        radius: Math.round(8 * Theming.radiusMultiplier)
                        color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.80)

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
                                color: Theming.surfaceOn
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
                        color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.85)

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                            spacing: 0

                            UserStatColumn {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignCenter
                                statValue: root.uptimeDays
                                statLabel: "days"
                            }

                            Rectangle {
                                Layout.preferredWidth: 1
                                Layout.preferredHeight: Math.round(28 * Theming.paddingMultiplier)
                                color: Theming.withAlpha(Theming.surfaceOn, 0.12)
                            }

                            UserStatColumn {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignCenter
                                statValue: root.uptimeHours
                                statLabel: "hours"
                            }

                            Rectangle {
                                Layout.preferredWidth: 1
                                Layout.preferredHeight: Math.round(28 * Theming.paddingMultiplier)
                                color: Theming.withAlpha(Theming.surfaceOn, 0.12)
                            }

                            UserStatColumn {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignCenter
                                statValue: root.uptimeMinutes
                                statLabel: "min"
                            }
                        }
                    }

                    // Action buttons column
                    RowLayout {
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        UserLockPillButton {
                            implicitWidth: Math.round(104 * Theming.paddingMultiplier)
                            buttonHeight: Math.round(44 * Theming.paddingMultiplier)
                            onClicked: root.lockNow()
                        }

                        UserCircleButton {
                            iconName: "power_settings_new"
                            buttonSize: Math.round(44 * Theming.paddingMultiplier)
                            iconSize: Math.round(19 * Theming.paddingMultiplier)
                            onClicked: MatusOverlays.togglePowerMenu()
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Solid Material 3 Backdrop Container (Pure flat surface, zero borders)
    // =========================================================================
    Component {
        id: materialContainer

        ClippingRectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            color: Theming.primaryContainer

            // Dynamic content loader adapting to current sizeMode for Material Preset
            Loader {
                anchors.fill: parent
                sourceComponent: {
                    if (root.sizeMode === "1x1")
                        return matOneByOneContent;
                    if (root.sizeMode === "1x2")
                        return matOneByTwoContent;
                    if (root.sizeMode === "2x3")
                        return matTwoByThreeContent;
                    return matTwoByTwoContent;
                }
            }
        }
    }

    // =========================================================================
    // Material 1x1 Compact Avatar Tile Mode
    // =========================================================================
    Component {
        id: matOneByOneContent

        Item {
            anchors.fill: parent

            // Full-bleed avatar thumbnail
            MatusMaskedImage {
                anchors.fill: parent
                radius: root.cornerRadius
                color: Theming.surfaceContainerHigh
                source: root.avatarSource
                sourceSize: Qt.size(264, 264)
                fallbackIcon: "person"
                fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                fallbackIconSize: Math.round(root.cardHeight * 0.40)
            }

            MouseArea {
                id: matTileMouseArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: MatusOverlays.toggleHub()
                onDoubleClicked: root.lockNow()
            }
        }
    }

    // =========================================================================
    // Material 1x2 Horizontal Greeting & Status Card Mode
    // =========================================================================
    Component {
        id: matOneByTwoContent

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
                fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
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
                    color: Theming.primaryContainerOn
                    elide: Text.ElideRight
                }

                // Localized date subtitle
                MatusText {
                    Layout.fillWidth: true
                    text: root.todayString
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Regular
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.65)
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
                        implicitHeight: Math.round(24 * Theming.paddingMultiplier)
                        implicitWidth: matUptimeRow.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                        radius: height / 2
                        color: Theming.withAlpha(Theming.primaryContainerOn, 0.08)

                        RowLayout {
                            id: matUptimeRow

                            anchors.centerIn: parent
                            spacing: Math.round(4 * Theming.spacingMultiplier)

                            MatusIcon {
                                font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                                text: "schedule"
                                color: Theming.withAlpha(Theming.primaryContainerOn, 0.70)
                            }

                            MatusText {
                                text: "Up " + root.compactUptime
                                size: Theming.fontSizeSmaller
                                weight: MatusText.Weight.Regular
                                color: Theming.withAlpha(Theming.primaryContainerOn, 0.70)
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    // Mini Lock button
                    UserCircleButton {
                        iconName: "lock"
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Math.round(14 * Theming.paddingMultiplier)
                        onClicked: root.lockNow()
                    }
                }
            }
        }
    }

    // =========================================================================
    // Material 2x2 Square Hero Card Mode
    // =========================================================================
    Component {
        id: matTwoByTwoContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Top Hero Wallpaper Banner (92px)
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

                    // Top-right Settings Button
                    MatusIconButton {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: Math.round(6 * Theming.paddingMultiplier)
                        iconName: "settings"
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Math.round(15 * Theming.paddingMultiplier)
                        engage: MatusIconButton.Engage.Leap
                        morphShape: MaterialShape.Shape.Cookie9Sided
                        customBgColor: Theming.withAlpha(Theming.surface, 0.65)
                        customHover: Theming.primary
                        iconColor: Theming.surfaceOn
                        customIcon: Theming.primaryOn
                        customRipple: Theming.primary
                        onClicked: MatusOverlays.toggleHub()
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
                    fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.5)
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
                        color: Theming.primaryContainerOn
                        elide: Text.ElideRight
                    }

                    // Hostname chip
                    Rectangle {
                        implicitHeight: Math.round(18 * Theming.paddingMultiplier)
                        implicitWidth: matHostText.implicitWidth + Math.round(8 * Theming.paddingMultiplier)
                        radius: height / 2
                        color: Theming.withAlpha(Theming.primary, 0.15)
                        visible: root.hostname !== ""

                        MatusText {
                            id: matHostText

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
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.65)
                    elide: Text.ElideRight
                }
            }

            // Weather Glance Chip
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                radius: Math.round(8 * Theming.radiusMultiplier)
                color: Theming.withAlpha(Theming.primaryContainerOn, 0.08)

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
                        color: Theming.primaryContainerOn
                        opacity: 0.85
                        elide: Text.ElideRight
                    }
                }
            }

            Item {
                Layout.fillHeight: true
            }

            // Action Buttons Deck Row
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
                    customBgColor: Theming.withAlpha(Theming.primaryContainerOn, 0.10)
                    customHover: Theming.primary
                    iconColor: Theming.primaryContainerOn
                    customIcon: Theming.primaryOn
                    customRipple: Theming.primary
                    onClicked: MatusOverlays.toggleHub()
                }

                MatusIconButton {
                    iconName: "power_settings_new"
                    buttonSize: Math.round(36 * Theming.paddingMultiplier)
                    iconSize: Math.round(17 * Theming.paddingMultiplier)
                    engage: MatusIconButton.Engage.Leap
                    morphShape: MaterialShape.Shape.Cookie9Sided
                    customBgColor: Theming.withAlpha(Theming.primaryContainerOn, 0.10)
                    customHover: Theming.error
                    iconColor: Theming.primaryContainerOn
                    customIcon: Theming.errorOn
                    customRipple: Theming.error
                    onClicked: MatusOverlays.togglePowerMenu()
                }
            }
        }
    }

    // =========================================================================
    // Material 2x3 Full Banner Stats Deck Mode
    // =========================================================================
    Component {
        id: matTwoByThreeContent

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
                        customBgColor: Theming.withAlpha(Theming.surface, 0.65)
                        customHover: Theming.primary
                        iconColor: Theming.surfaceOn
                        customIcon: Theming.primaryOn
                        customRipple: Theming.primary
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
                    fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.5)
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
                            color: Theming.primaryContainerOn
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            implicitHeight: Math.round(20 * Theming.paddingMultiplier)
                            implicitWidth: matHostText3.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                            radius: height / 2
                            color: Theming.withAlpha(Theming.primary, 0.15)
                            visible: root.hostname !== ""

                            MatusText {
                                id: matHostText3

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
                        color: Theming.withAlpha(Theming.primaryContainerOn, 0.65)
                        elide: Text.ElideRight
                    }
                }

                // Weather Glance chip on the right
                Rectangle {
                    implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                    implicitWidth: matQuipRow.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
                    radius: Math.round(8 * Theming.radiusMultiplier)
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.08)

                    RowLayout {
                        id: matQuipRow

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
                            color: Theming.primaryContainerOn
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
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.08)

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
                            color: Theming.withAlpha(Theming.primaryContainerOn, 0.15)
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
                            color: Theming.withAlpha(Theming.primaryContainerOn, 0.15)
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

                // Action buttons column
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
                        customBgColor: Theming.withAlpha(Theming.primaryContainerOn, 0.10)
                        customHover: Theming.error
                        iconColor: Theming.primaryContainerOn
                        customIcon: Theming.errorOn
                        customRipple: Theming.error
                        onClicked: MatusOverlays.togglePowerMenu()
                    }
                }
            }
        }
    }

    // =========================================================================
    // Dithered Liquid Frosted Blur Container (Custom GPU Bokeh Blur Glaze)
    // =========================================================================
    Component {
        id: blurContainer

        Item {
            id: blurCardContainer

            anchors.fill: parent

            // Reusable GPU Liquid Frosted Bokeh Blur Backdrop
            MatusDitherBlur {
                anchors.fill: parent
                cornerRadius: root.cornerRadius
                rimGlow: 0 // shader rim glow reads as a border; blur mode is borderless
                canvasX: root.canvasX
                canvasY: root.canvasY
                screenWidth: root.screenWidth
                screenHeight: root.screenHeight
            }

            // Dynamic content loader adapting to current sizeMode for Blur Preset
            Loader {
                anchors.fill: parent
                sourceComponent: {
                    if (root.sizeMode === "1x1")
                        return blurOneByOneContent;
                    if (root.sizeMode === "1x2")
                        return blurOneByTwoContent;
                    if (root.sizeMode === "2x3")
                        return blurTwoByThreeContent;
                    return blurTwoByTwoContent;
                }
            }
        }
    }

    // =========================================================================
    // Blur 1x1 Compact Avatar Tile Mode
    // =========================================================================
    Component {
        id: blurOneByOneContent

        Item {
            anchors.fill: parent

            // Full-bleed avatar thumbnail
            MatusMaskedImage {
                anchors.fill: parent
                radius: root.cornerRadius
                color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.85)
                source: root.avatarSource
                sourceSize: Qt.size(264, 264)
                fallbackIcon: "person"
                fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                fallbackIconSize: Math.round(root.cardHeight * 0.40)
            }
        }
    }

    // =========================================================================
    // Blur 1x2 Horizontal Greeting & Status Card Mode
    // =========================================================================
    Component {
        id: blurOneByTwoContent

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
                color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.85)
                source: root.avatarSource
                sourceSize: Qt.size(200, 200)
                fallbackIcon: "person"
                fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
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
                    weight: MatusText.Weight.Medium
                    color: Theming.surfaceOn
                    elide: Text.ElideRight
                }

                // Localized date subtitle
                MatusText {
                    Layout.fillWidth: true
                    text: root.todayString
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Regular
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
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
                        implicitHeight: Math.round(24 * Theming.paddingMultiplier)
                        implicitWidth: blurUptimeRow.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                        radius: height / 2
                        color: Theming.withAlpha("#ffffff", 0.22)

                        RowLayout {
                            id: blurUptimeRow

                            anchors.centerIn: parent
                            spacing: Math.round(4 * Theming.spacingMultiplier)

                            MatusIcon {
                                font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                                text: "schedule"
                                color: Theming.primary
                            }

                            MatusText {
                                text: "Up " + root.compactUptime
                                size: Theming.fontSizeSmaller
                                weight: MatusText.Weight.Medium
                                color: Theming.surfaceOn
                                elide: Text.ElideRight
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    // Mini Lock button
                    UserCircleButton {
                        iconName: "lock"
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Math.round(14 * Theming.paddingMultiplier)
                        frosted: true
                        onClicked: root.lockNow()
                    }
                }
            }
        }
    }

    // =========================================================================
    // Blur 2x2 Square Hero Card Mode
    // =========================================================================
    Component {
        id: blurTwoByTwoContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Top Hero Wallpaper Banner (92px)
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(92 * Theming.paddingMultiplier)

                // Clipped Wallpaper Banner Image
                ClippingRectangle {
                    anchors.fill: parent
                    radius: Math.round(16 * Theming.paddingMultiplier)
                    color: Theming.withAlpha("#ffffff", 0.15)

                    Image {
                        anchors.fill: parent
                        source: root.wallpaperSource
                        sourceSize: Qt.size(512, 256)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        visible: root.wallpaperSource !== ""
                    }

                    // Top-right Settings Button
                    UserCircleButton {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: Math.round(6 * Theming.paddingMultiplier)
                        iconName: "settings"
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Math.round(15 * Theming.paddingMultiplier)
                        frosted: true
                        onClicked: MatusOverlays.toggleHub()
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
                    fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.5)
                    fallbackIconSize: Math.round(28 * Theming.paddingMultiplier)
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
                        weight: MatusText.Weight.Medium
                        color: Theming.surfaceOn
                        elide: Text.ElideRight
                    }

                    // Hostname chip
                    Rectangle {
                        implicitHeight: Math.round(18 * Theming.paddingMultiplier)
                        implicitWidth: blurHostText.implicitWidth + Math.round(8 * Theming.paddingMultiplier)
                        radius: height / 2
                        color: Theming.withAlpha(Theming.primary, 0.15)
                        visible: root.hostname !== ""

                        MatusText {
                            id: blurHostText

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
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    elide: Text.ElideRight
                }
            }

            // Weather Glance Chip
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                radius: Math.round(8 * Theming.radiusMultiplier)
                color: Theming.withAlpha("#ffffff", 0.20)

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
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.Regular
                        color: Theming.surfaceOn
                        elide: Text.ElideRight
                    }
                }
            }

            Item {
                Layout.fillHeight: true
            }

            // Action Buttons Deck Row
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(6 * Theming.spacingMultiplier)

                UserLockPillButton {
                    Layout.fillWidth: true
                    buttonHeight: Math.round(36 * Theming.paddingMultiplier)
                    onClicked: root.lockNow()
                }

                UserCircleButton {
                    iconName: "settings"
                    buttonSize: Math.round(36 * Theming.paddingMultiplier)
                    iconSize: Math.round(17 * Theming.paddingMultiplier)
                    frosted: true
                    onClicked: MatusOverlays.toggleHub()
                }

                UserCircleButton {
                    iconName: "power_settings_new"
                    buttonSize: Math.round(36 * Theming.paddingMultiplier)
                    iconSize: Math.round(17 * Theming.paddingMultiplier)
                    frosted: true
                    onClicked: MatusOverlays.togglePowerMenu()
                }
            }
        }
    }

    // =========================================================================
    // Blur 2x3 Full Banner Stats Deck Mode
    // =========================================================================
    Component {
        id: blurTwoByThreeContent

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
                    color: Theming.withAlpha("#ffffff", 0.15)

                    Image {
                        anchors.fill: parent
                        source: root.wallpaperSource
                        sourceSize: Qt.size(800, 320)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: true
                        visible: root.wallpaperSource !== ""
                    }

                    // Gradient fade-down scrim
                    Rectangle {
                        anchors.fill: parent
                        gradient: Gradient {
                            orientation: Gradient.Vertical

                            GradientStop {
                                position: 0.0
                                color: "transparent"
                            }
                            GradientStop {
                                position: 1.0
                                color: Theming.withAlpha(Theming.surfaceContainer, 0.85)
                            }
                        }
                    }

                    // Top-right Settings Button
                    UserCircleButton {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                        iconName: "settings"
                        buttonSize: Math.round(30 * Theming.paddingMultiplier)
                        iconSize: Math.round(16 * Theming.paddingMultiplier)
                        frosted: true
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
                    fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.5)
                    fallbackIconSize: Math.round(32 * Theming.paddingMultiplier)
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
                            weight: MatusText.Weight.Medium
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        Rectangle {
                            implicitHeight: Math.round(20 * Theming.paddingMultiplier)
                            implicitWidth: blurHostText3.implicitWidth + Math.round(10 * Theming.paddingMultiplier)
                            radius: height / 2
                            color: Theming.withAlpha(Theming.primary, 0.15)
                            visible: root.hostname !== ""

                            MatusText {
                                id: blurHostText3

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
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        elide: Text.ElideRight
                    }
                }

                // Weather Glance chip on the right
                Rectangle {
                    implicitHeight: Math.round(28 * Theming.paddingMultiplier)
                    implicitWidth: blurQuipRow.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
                    radius: Math.round(8 * Theming.radiusMultiplier)
                    color: Theming.withAlpha("#ffffff", 0.18)

                    RowLayout {
                        id: blurQuipRow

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
                            color: Theming.surfaceOn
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
                    color: Theming.withAlpha("#ffffff", 0.18)

                    RowLayout {
                        anchors.fill: parent
                        anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                        spacing: 0

                        UserStatColumn {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignCenter
                            statValue: root.uptimeDays
                            statLabel: "days"
                            statWeight: MatusText.Weight.Medium
                        }

                        Rectangle {
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: Math.round(28 * Theming.paddingMultiplier)
                            color: Theming.withAlpha(Theming.surfaceOn, 0.12)
                        }

                        UserStatColumn {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignCenter
                            statValue: root.uptimeHours
                            statLabel: "hours"
                            statWeight: MatusText.Weight.Medium
                        }

                        Rectangle {
                            Layout.preferredWidth: 1
                            Layout.preferredHeight: Math.round(28 * Theming.paddingMultiplier)
                            color: Theming.withAlpha(Theming.surfaceOn, 0.12)
                        }

                        UserStatColumn {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignCenter
                            statValue: root.uptimeMinutes
                            statLabel: "min"
                            statWeight: MatusText.Weight.Medium
                        }
                    }
                }

                // Action buttons column
                RowLayout {
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    UserLockPillButton {
                        implicitWidth: Math.round(104 * Theming.paddingMultiplier)
                        buttonHeight: Math.round(44 * Theming.paddingMultiplier)
                        onClicked: root.lockNow()
                    }

                    UserCircleButton {
                        iconName: "power_settings_new"
                        buttonSize: Math.round(44 * Theming.paddingMultiplier)
                        iconSize: Math.round(19 * Theming.paddingMultiplier)
                        frosted: true
                        onClicked: MatusOverlays.togglePowerMenu()
                    }
                }
            }
        }
    }

    // =============================================================================
    // Reusable Child Components
    // =============================================================================

    // Circular action button with active ripple feedback
    component UserCircleButton: Rectangle {
        id: circleBtn

        property string iconName: ""
        property real buttonSize: Math.round(30 * Theming.paddingMultiplier)
        property real iconSize: Math.round(16 * Theming.paddingMultiplier)
        property bool active: false
        property color activeColor: Theming.primary
        property bool frosted: false

        signal clicked

        Layout.preferredWidth: buttonSize
        Layout.preferredHeight: buttonSize
        implicitWidth: buttonSize
        implicitHeight: buttonSize
        radius: width / 2
        color: {
            if (circleBtn.active)
                return circleBtn.activeColor;
            if (btnMouseArea.containsPress)
                return root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.20) : Theming.withAlpha(Theming.surfaceOn, 0.22);
            if (btnMouseArea.containsMouse)
                return root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.12) : Theming.withAlpha(Theming.surfaceOn, 0.14);
            if (circleBtn.frosted)
                return Theming.withAlpha("#ffffff", 0.22);
            if (root.isMaterial)
                return "transparent";
            return Theming.withAlpha(Theming.surfaceContainerHigh, 0.85);
        }
        border.width: root.isMaterial ? 1 : 0
        border.color: Theming.primaryContainerOn

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusIcon {
            width: parent.width
            height: parent.height
            text: circleBtn.iconName
            font.pixelSize: circleBtn.iconSize
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            transformOrigin: Item.Center
            fill: circleBtn.active ? 1 : 0
            color: circleBtn.active ? Theming.primaryOn : (root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn)
        }

        MouseArea {
            id: btnMouseArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: circleBtn.clicked()
        }
    }

    // Primary M3 Lock Pill Button
    component UserLockPillButton: Rectangle {
        id: lockBtn

        property real buttonHeight: Math.round(36 * Theming.paddingMultiplier)

        signal clicked

        implicitHeight: buttonHeight
        radius: height / 2
        color: {
            if (root.isMaterial)
                return lockMouseArea.containsPress ? Theming.withAlpha(Theming.primaryContainerOn, 0.80) : (lockMouseArea.containsMouse ? Theming.withAlpha(Theming.primaryContainerOn, 0.90) : Theming.primaryContainerOn);
            return lockMouseArea.containsPress ? Theming.mix(Theming.primary, Theming.primaryOn, 0.75) : (lockMouseArea.containsMouse ? Theming.withAlpha(Theming.primary, 0.90) : Theming.primary);
        }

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
                color: root.isMaterial ? Theming.primaryContainer : Theming.primaryOn
            }

            MatusText {
                text: "Lock"
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.DemiBold
                color: root.isMaterial ? Theming.primaryContainer : Theming.primaryOn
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

        property var statValue: 0
        property string statLabel: ""
        property var statWeight: MatusText.Weight.DemiBold

        spacing: 0

        MatusText {
            Layout.alignment: Qt.AlignHCenter
            text: String(statCol.statValue)
            size: Theming.fontSizeNormal
            weight: statCol.statWeight
            color: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
        }

        MatusText {
            Layout.alignment: Qt.AlignHCenter
            text: statCol.statLabel
            size: Theming.fontSizeSmaller
            color: root.isMaterial ? Theming.withAlpha(Theming.primaryContainerOn, 0.60) : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
        }
    }
}
