pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Sliders
import qs.Components.Visual
import qs.Modules.Bar.Popout.Dashboard.Music

// Material 3 Expressive Media Player desktop widget: album art with glass glare,
// ambient blurred backdrop, interactive seek tracks with scrub handles,
// M3 shape-morph controls, wave seek slider, and graceful empty-state fallbacks across
// 1x1, 1x2, 2x2, 1x3, and 2x3 size modes.
Item {
    id: root

    // --- Public API ---
    property string sizeMode: "1x3"
    property string style: MatusConfig.backgroundWidgets.media.style || "glass"
    property string backgroundMode: MatusConfig.backgroundWidgets.media.backgroundMode || "art"
    readonly property bool isMaterial: root.style === "material"
    readonly property bool isBlur: root.style === "blur"
    readonly property bool isGlass: !root.isMaterial && !root.isBlur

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

    // --- Media & Player State ---
    readonly property var player: MatusMprisService.activePlayer
    readonly property string artUrl: root.player && root.player.trackArtUrl ? root.player.trackArtUrl.toString() : ""
    readonly property string effectiveBgSource: {
        if (root.backgroundMode === "wallpaper") {
            if (MatusWallpaperService.enabled && MatusWallpaperService.currentPath !== "")
                return "file://" + MatusWallpaperService.cleanPath(MatusWallpaperService.currentPath);
            return "";
        }
        return root.artUrl;
    }
    readonly property bool hasPlayer: !!root.player
    readonly property bool isPlaying: root.player ? root.player.isPlaying : false
    readonly property string trackTitle: root.player ? (root.player.trackTitle || "Not Playing") : "No Media Player"
    readonly property string trackArtist: root.player ? (root.player.trackArtist || "Play music to see metadata") : "Inactive"
    readonly property real trackPos: root.player && root.player.position ? root.player.position : 0
    readonly property real trackLen: root.player && root.player.length ? root.player.length : 0

    // --- Layout & Dimension Tokens ---
    readonly property real cardSpacing: Math.round(12 * Theming.spacingMultiplier)
    readonly property real singleWidth: Math.round(132 * Theming.paddingMultiplier)
    readonly property real cardHeight: Math.round(128 * Theming.paddingMultiplier)
    readonly property real doubleCardHeight: Math.round(root.cardHeight * 2 + root.cardSpacing)
    readonly property real cornerRadius: Math.round(26 * Theming.paddingMultiplier)
    readonly property real buttonSize: Math.round(34 * Theming.paddingMultiplier)
    readonly property real buttonIconSize: Math.round(18 * Theming.paddingMultiplier)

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
        case "1x3":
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
            return root.doubleCardHeight;
        case "1x3":
            return root.cardHeight + (root.showLyrics ? Math.round(140 * Theming.paddingMultiplier) : 0);
        default:
            return root.cardHeight;
        }
    }

    property real widgetWidth: targetWidth
    property real widgetHeight: targetHeight

    // --- Local State ---
    property bool showLyrics: false

    // --- Helper Functions ---
    function formatTime(seconds) {
        if (!seconds || isNaN(seconds) || seconds <= 0)
            return "0:00";
        var mins = Math.floor(seconds / 60);
        var secs = Math.floor(seconds % 60);
        return mins + ":" + (secs < 10 ? "0" : "") + secs;
    }

    function modeForWidth(value) {
        var mid1 = (root.snapWidth1 + root.snapWidth2) / 2;
        var mid2 = (root.snapWidth2 + root.snapWidth3) / 2;
        var midMid = (mid1 + mid2) / 2;
        var midHigh = (mid2 + root.snapWidth3) / 2;
        if (value < mid1)
            return "1x1";
        if (value < midMid)
            return "1x2";
        if (value < mid2)
            return "2x2";
        if (value < midHigh)
            return "1x3";
        return "2x3";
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

    // Main Container Frame: Glass vs Solid Material vs Liquid Frosted Blur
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

        ClippingRectangle {
            id: cardContainer

            anchors.fill: parent
            radius: root.cornerRadius
            color: Theming.surfaceContainer

            // Ambient blurred album art or wallpaper image source (sampled by MultiEffect)
            Image {
                id: bgArtSource

                anchors.fill: parent
                source: root.effectiveBgSource
                sourceSize: Qt.size(480, 480)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                visible: false
            }

            // MultiEffect GPU ambient blur layer
            MultiEffect {
                anchors.fill: parent
                source: bgArtSource
                blurEnabled: true
                blur: 1.0
                saturation: root.backgroundMode === "wallpaper" ? 0.20 : 0.35
                brightness: root.backgroundMode === "wallpaper" ? -0.20 : -0.25
                visible: root.effectiveBgSource !== ""
                opacity: 0.70
            }

            // Dark ambient surface tint
            Rectangle {
                anchors.fill: parent
                color: Theming.withAlpha(Theming.surfaceContainer, root.effectiveBgSource !== "" ? 0.65 : 0.95)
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

            // Dynamic content loader adapting to current sizeMode
            Loader {
                anchors.fill: parent
                sourceComponent: {
                    if (root.sizeMode === "1x1")
                        return oneByOneContent;
                    if (root.sizeMode === "1x2")
                        return oneByTwoContent;
                    if (root.sizeMode === "2x2")
                        return twoByTwoContent;
                    if (root.sizeMode === "2x3")
                        return twoByThreeContent;
                    return oneByThreeContent;
                }
            }
        }
    }

    // =========================================================================
    // 1x1 Compact Art Tile Mode
    // =========================================================================
    Component {
        id: oneByOneContent

        Item {
            anchors.fill: parent

            // Full-bleed album art thumbnail
            MatusMaskedImage {
                anchors.fill: parent
                source: root.artUrl
                sourceSize: Qt.size(240, 240)
                radius: root.cornerRadius
                color: Theming.surfaceContainerHigh
                fallbackIcon: "music_note"
                fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                fallbackIconSize: Math.round(root.cardHeight * 0.35)
            }

            // Bottom gradient scrim for high-contrast control visibility
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: Math.round(54 * Theming.paddingMultiplier)
                gradient: Gradient {
                    orientation: Gradient.Vertical

                    GradientStop {
                        position: 0.0
                        color: "transparent"
                    }
                    GradientStop {
                        position: 1.0
                        color: Theming.withAlpha("#000000", 0.85)
                    }
                }
            }

            // Overlay transport controls
            RowLayout {
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottomMargin: Math.round(8 * Theming.paddingMultiplier)
                spacing: Math.round(4 * Theming.spacingMultiplier)
                visible: root.hasPlayer

                MediaCircleButton {
                    iconName: "skip_previous"
                    iconSize: Math.round(15 * Theming.paddingMultiplier)
                    buttonSize: Math.round(26 * Theming.paddingMultiplier)
                    onClicked: {
                        if (root.player)
                            root.player.previous();
                    }
                }

                PlayPauseMorphButton {
                    isPlaying: root.isPlaying
                    buttonSize: Math.round(30 * Theming.paddingMultiplier)
                    iconSize: Math.round(16 * Theming.paddingMultiplier)
                    onClicked: {
                        if (root.player)
                            root.player.togglePlaying();
                    }
                }

                MediaCircleButton {
                    iconName: "skip_next"
                    iconSize: Math.round(15 * Theming.paddingMultiplier)
                    buttonSize: Math.round(26 * Theming.paddingMultiplier)
                    onClicked: {
                        if (root.player)
                            root.player.next();
                    }
                }
            }
        }
    }

    // =========================================================================
    // 1x2 Horizontal Media Card Mode
    // =========================================================================
    Component {
        id: oneByTwoContent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(12 * Theming.spacingMultiplier)

            // Album art square
            MatusMaskedImage {
                Layout.preferredWidth: Math.round(92 * Theming.paddingMultiplier)
                Layout.preferredHeight: Math.round(92 * Theming.paddingMultiplier)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(18 * Theming.paddingMultiplier)
                color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.8)
                source: root.artUrl
                sourceSize: Qt.size(240, 240)
                fallbackIcon: "music_note"
                fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                fallbackIconSize: Math.round(32 * Theming.paddingMultiplier)
            }

            // Track details & compact transport column
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Math.round(2 * Theming.spacingMultiplier)

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackTitle
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.DemiBold
                    color: Theming.surfaceOn
                    elide: Text.ElideRight
                }

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackArtist
                    size: Theming.fontSizeSmall
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    elide: Text.ElideRight
                }

                Item {
                    Layout.fillHeight: true
                }

                // Interactive seek progress bar
                MediaSeekTrack {
                    Layout.fillWidth: true
                    position: root.trackPos
                    duration: root.trackLen
                    canSeek: root.player ? root.player.canSeek && root.player.positionSupported : false
                }

                // Transport buttons row
                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    MediaCircleButton {
                        iconName: "skip_previous"
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Math.round(15 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.previous();
                        }
                    }

                    PlayPauseMorphButton {
                        isPlaying: root.isPlaying
                        buttonSize: Math.round(32 * Theming.paddingMultiplier)
                        iconSize: Math.round(16 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.togglePlaying();
                        }
                    }

                    MediaCircleButton {
                        iconName: "skip_next"
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Math.round(15 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.next();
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

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Hero album art thumbnail
            MatusMaskedImage {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(96 * Theming.paddingMultiplier)
                radius: Math.round(16 * Theming.paddingMultiplier)
                color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.8)
                source: root.artUrl
                sourceSize: Qt.size(240, 240)
                fallbackIcon: "music_note"
                fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                fallbackIconSize: Math.round(40 * Theming.paddingMultiplier)
            }

            // Track metadata
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackTitle
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.DemiBold
                    color: Theming.surfaceOn
                    elide: Text.ElideRight
                }

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackArtist
                    size: Theming.fontSizeSmall
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    elide: Text.ElideRight
                }
            }

            // Seek progress bar & timestamps
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                MediaSeekTrack {
                    Layout.fillWidth: true
                    position: root.trackPos
                    duration: root.trackLen
                    canSeek: root.player ? root.player.canSeek && root.player.positionSupported : false
                }

                RowLayout {
                    Layout.fillWidth: true

                    MatusText {
                        text: root.formatTime(root.trackPos)
                        size: Theming.fontSizeSmaller
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    MatusText {
                        text: root.formatTime(root.trackLen)
                        size: Theming.fontSizeSmaller
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    }
                }
            }

            // Centered control pill
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: heroPillRow.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
                implicitHeight: Math.round(36 * Theming.paddingMultiplier)
                radius: height / 2
                color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.85)

                RowLayout {
                    id: heroPillRow

                    anchors.centerIn: parent
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    MediaCircleButton {
                        iconName: "skip_previous"
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Math.round(15 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.previous();
                        }
                    }

                    PlayPauseMorphButton {
                        isPlaying: root.isPlaying
                        buttonSize: Math.round(30 * Theming.paddingMultiplier)
                        iconSize: Math.round(16 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.togglePlaying();
                        }
                    }

                    MediaCircleButton {
                        iconName: "skip_next"
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Math.round(15 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.next();
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // 1x3 Wide Card Mode with Expandable Lyrics Drawer
    // =========================================================================
    Component {
        id: oneByThreeContent

        Column {
            anchors.fill: parent
            spacing: 0

            // Top Header (120px)
            Item {
                width: parent.width
                height: root.cardHeight

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(14 * Theming.paddingMultiplier)
                    spacing: Math.round(14 * Theming.spacingMultiplier)

                    // Album art square
                    MatusMaskedImage {
                        Layout.preferredWidth: Math.round(92 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(92 * Theming.paddingMultiplier)
                        radius: Math.round(18 * Theming.paddingMultiplier)
                        color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.8)
                        source: root.artUrl
                        sourceSize: Qt.size(240, 240)
                        fallbackIcon: "music_note"
                        fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                        fallbackIconSize: Math.round(36 * Theming.paddingMultiplier)
                    }

                    // Track details & seek bar
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            Layout.fillWidth: true
                            text: root.trackTitle
                            size: Theming.fontSizeLarge
                            weight: MatusText.Weight.Bold
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.trackArtist
                            size: Theming.fontSizeSmall
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            elide: Text.ElideRight
                        }

                        Item {
                            Layout.fillHeight: true
                        }

                        // Seek progress bar with timestamps
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(6 * Theming.spacingMultiplier)

                            MatusText {
                                text: root.formatTime(root.trackPos)
                                size: Theming.fontSizeSmaller
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            }

                            MediaSeekTrack {
                                Layout.fillWidth: true
                                position: root.trackPos
                                duration: root.trackLen
                                canSeek: root.player ? root.player.canSeek && root.player.positionSupported : false
                            }

                            MatusText {
                                text: root.formatTime(root.trackLen)
                                size: Theming.fontSizeSmaller
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            }
                        }
                    }

                    // Transport pill with lyrics toggle
                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: widePillRow.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
                        implicitHeight: Math.round(42 * Theming.paddingMultiplier)
                        radius: height / 2
                        color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.85)

                        RowLayout {
                            id: widePillRow

                            anchors.centerIn: parent
                            spacing: Math.round(6 * Theming.spacingMultiplier)

                            MediaCircleButton {
                                iconName: "lyrics"
                                active: root.showLyrics
                                activeColor: Theming.primary
                                buttonSize: Math.round(30 * Theming.paddingMultiplier)
                                iconSize: Math.round(16 * Theming.paddingMultiplier)
                                onClicked: {
                                    root.showLyrics = !root.showLyrics;
                                }
                            }

                            MediaCircleButton {
                                iconName: "skip_previous"
                                buttonSize: Math.round(30 * Theming.paddingMultiplier)
                                iconSize: Math.round(16 * Theming.paddingMultiplier)
                                onClicked: {
                                    if (root.player)
                                        root.player.previous();
                                }
                            }

                            PlayPauseMorphButton {
                                isPlaying: root.isPlaying
                                buttonSize: Math.round(32 * Theming.paddingMultiplier)
                                iconSize: Math.round(17 * Theming.paddingMultiplier)
                                onClicked: {
                                    if (root.player)
                                        root.player.togglePlaying();
                                }
                            }

                            MediaCircleButton {
                                iconName: "skip_next"
                                buttonSize: Math.round(30 * Theming.paddingMultiplier)
                                iconSize: Math.round(16 * Theming.paddingMultiplier)
                                onClicked: {
                                    if (root.player)
                                        root.player.next();
                                }
                            }
                        }
                    }
                }
            }

            // Divider Line
            Rectangle {
                width: parent.width - Math.round(28 * Theming.paddingMultiplier)
                anchors.horizontalCenter: parent.horizontalCenter
                height: 1
                color: Theming.withAlpha(Theming.surfaceOn, 0.12)
                visible: root.showLyrics
            }

            // Expandable Lyrics Drawer
            Item {
                width: parent.width
                height: root.showLyrics ? Math.round(138 * Theming.paddingMultiplier) : 0
                clip: true
                visible: root.showLyrics

                Behavior on height {
                    NumberAnimation {
                        duration: MatusMotion.durationDefaultSpatial
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveDefaultSpatial
                    }
                }

                LyricsView {
                    anchors.fill: parent
                    anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                }
            }
        }
    }

    // =========================================================================
    // 2x3 Full Expanded Deck Mode with Synced Lyrics / Ambient Fallback
    // =========================================================================
    Component {
        id: twoByThreeContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(14 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Top Header (56px)
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(52 * Theming.paddingMultiplier)
                spacing: Math.round(12 * Theming.spacingMultiplier)

                // Mini album art
                MatusMaskedImage {
                    Layout.preferredWidth: Math.round(48 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(48 * Theming.paddingMultiplier)
                    radius: Math.round(12 * Theming.paddingMultiplier)
                    color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.8)
                    source: root.artUrl
                    sourceSize: Qt.size(120, 120)
                    fallbackIcon: "music_note"
                    fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                    fallbackIconSize: Math.round(24 * Theming.paddingMultiplier)
                }

                // Metadata
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    MatusText {
                        Layout.fillWidth: true
                        text: root.trackTitle
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.Bold
                        color: Theming.surfaceOn
                        elide: Text.ElideRight
                    }

                    MatusText {
                        Layout.fillWidth: true
                        text: root.trackArtist
                        size: Theming.fontSizeSmall
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        elide: Text.ElideRight
                    }
                }

                // Compact top transport pill
                Rectangle {
                    implicitWidth: headerPillRow.implicitWidth + Math.round(12 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(36 * Theming.paddingMultiplier)
                    radius: height / 2
                    color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.85)

                    RowLayout {
                        id: headerPillRow

                        anchors.centerIn: parent
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MediaCircleButton {
                            iconName: "skip_previous"
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Math.round(16 * Theming.paddingMultiplier)
                            onClicked: {
                                if (root.player)
                                    root.player.previous();
                            }
                        }

                        PlayPauseMorphButton {
                            isPlaying: root.isPlaying
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Math.round(15 * Theming.paddingMultiplier)
                            onClicked: {
                                if (root.player)
                                    root.player.togglePlaying();
                            }
                        }

                        MediaCircleButton {
                            iconName: "skip_next"
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Math.round(16 * Theming.paddingMultiplier)
                            onClicked: {
                                if (root.player)
                                    root.player.next();
                            }
                        }
                    }
                }
            }

            // Divider Line
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theming.withAlpha(Theming.surfaceOn, 0.10)
            }

            // Main Deck Area: Synced Lyrics View OR Ambient Vinyl/Wave Fallback
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                // Synced Lyrics View (active when lyrics are found)
                LyricsView {
                    anchors.fill: parent
                    anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                    visible: MatusLyricsService.lines && MatusLyricsService.lines.length > 0
                }

                // Ambient Music Deck Fallback (active when no lyrics are available)
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                    spacing: Math.round(16 * Theming.spacingMultiplier)
                    visible: !MatusLyricsService.lines || MatusLyricsService.lines.length === 0

                    // Ambient Vinyl Art Disc
                    Item {
                        Layout.preferredWidth: Math.round(120 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(120 * Theming.paddingMultiplier)
                        Layout.alignment: Qt.AlignCenter

                        // Rotating vinyl disc ring
                        Rectangle {
                            id: vinylDisc

                            anchors.fill: parent
                            radius: width / 2
                            color: Theming.withAlpha("#111111", 0.85)
                            border.width: 1
                            border.color: Theming.withAlpha("#ffffff", 0.15)

                            RotationAnimation on rotation {
                                running: root.isPlaying
                                from: 0
                                to: 360
                                loops: Animation.Infinite
                                duration: 8000
                            }

                            // Concentric groove lines
                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width * 0.75
                                height: parent.height * 0.75
                                radius: width / 2
                                color: "transparent"
                                border.width: 1
                                border.color: Theming.withAlpha("#ffffff", 0.08)
                            }

                            // Center album art disc
                            MatusMaskedImage {
                                anchors.centerIn: parent
                                width: parent.width * 0.48
                                height: parent.height * 0.48
                                radius: width / 2
                                color: Theming.primaryContainer
                                source: root.artUrl
                                sourceSize: Qt.size(120, 120)
                                fallbackIcon: "music_note"
                                fallbackIconColor: Theming.primaryOn
                                fallbackIconSize: Math.round(20 * Theming.paddingMultiplier)
                            }
                        }
                    }

                    // Fallback track details & wave seek controls
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        MatusText {
                            Layout.fillWidth: true
                            text: root.trackTitle
                            size: Theming.fontSizeLarge
                            weight: MatusText.Weight.Bold
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.trackArtist
                            size: Theming.fontSizeNormal
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            elide: Text.ElideRight
                        }

                        Item {
                            Layout.preferredHeight: Math.round(6 * Theming.paddingMultiplier)
                        }

                        // Wave progress slider
                        MatusWaveSlider {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.round(24 * Theming.paddingMultiplier)
                            revealActive: true
                            value: root.trackPos
                            from: 0
                            to: root.player && root.player.lengthSupported ? Math.max(0.1, root.player.length) : 0.1
                            isPlaying: root.isPlaying
                            seekEnabled: root.player ? root.player.canSeek && root.player.positionSupported : false
                            onSeekRequested: pos => {
                                if (root.player && root.player.canSeek && root.player.positionSupported && isFinite(pos) && pos >= 0)
                                    root.player.position = pos;
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true

                            MatusText {
                                text: root.formatTime(root.trackPos)
                                size: Theming.fontSizeSmaller
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            MatusText {
                                text: root.formatTime(root.trackLen)
                                size: Theming.fontSizeSmaller
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            }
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
            color: Theming.surfaceContainer

            // Dynamic content loader adapting to current sizeMode for Material Preset
            Loader {
                anchors.fill: parent
                sourceComponent: {
                    if (root.sizeMode === "1x1")
                        return matOneByOneContent;
                    if (root.sizeMode === "1x2")
                        return matOneByTwoContent;
                    if (root.sizeMode === "2x2")
                        return matTwoByTwoContent;
                    if (root.sizeMode === "2x3")
                        return matTwoByThreeContent;
                    return matOneByThreeContent;
                }
            }
        }
    }

    // =========================================================================
    // Material 1x1 Compact Art Tile Mode
    // =========================================================================
    Component {
        id: matOneByOneContent

        Item {
            anchors.fill: parent

            // Full-bleed album art thumbnail
            MatusMaskedImage {
                anchors.fill: parent
                source: root.artUrl
                sourceSize: Qt.size(240, 240)
                radius: root.cornerRadius
                color: Theming.surfaceContainerHigh
                fallbackIcon: "music_note"
                fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                fallbackIconSize: Math.round(root.cardHeight * 0.35)
            }

            // Bottom subtle scrim for high-contrast control visibility
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: Math.round(54 * Theming.paddingMultiplier)
                gradient: Gradient {
                    orientation: Gradient.Vertical

                    GradientStop {
                        position: 0.0
                        color: "transparent"
                    }
                    GradientStop {
                        position: 1.0
                        color: Theming.withAlpha("#000000", 0.75)
                    }
                }
            }

            // Overlay transport controls
            RowLayout {
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottomMargin: Math.round(8 * Theming.paddingMultiplier)
                spacing: Math.round(4 * Theming.spacingMultiplier)
                visible: root.hasPlayer

                MediaCircleButton {
                    iconName: "skip_previous"
                    iconSize: Math.round(15 * Theming.paddingMultiplier)
                    buttonSize: Math.round(26 * Theming.paddingMultiplier)
                    onClicked: {
                        if (root.player)
                            root.player.previous();
                    }
                }

                PlayPauseMorphButton {
                    isPlaying: root.isPlaying
                    buttonSize: Math.round(30 * Theming.paddingMultiplier)
                    iconSize: Math.round(16 * Theming.paddingMultiplier)
                    onClicked: {
                        if (root.player)
                            root.player.togglePlaying();
                    }
                }

                MediaCircleButton {
                    iconName: "skip_next"
                    iconSize: Math.round(15 * Theming.paddingMultiplier)
                    buttonSize: Math.round(26 * Theming.paddingMultiplier)
                    onClicked: {
                        if (root.player)
                            root.player.next();
                    }
                }
            }
        }
    }

    // =========================================================================
    // Material 1x2 Horizontal Media Card Mode
    // =========================================================================
    Component {
        id: matOneByTwoContent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(12 * Theming.spacingMultiplier)

            // Album art square
            MatusMaskedImage {
                Layout.preferredWidth: Math.round(92 * Theming.paddingMultiplier)
                Layout.preferredHeight: Math.round(92 * Theming.paddingMultiplier)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(18 * Theming.paddingMultiplier)
                color: Theming.surfaceContainerHigh
                source: root.artUrl
                sourceSize: Qt.size(240, 240)
                fallbackIcon: "music_note"
                fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                fallbackIconSize: Math.round(32 * Theming.paddingMultiplier)
            }

            // Track details & compact transport column
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Math.round(2 * Theming.spacingMultiplier)

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackTitle
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.Medium
                    color: Theming.surfaceOn
                    elide: Text.ElideRight
                }

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackArtist
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Regular
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    elide: Text.ElideRight
                }

                Item {
                    Layout.fillHeight: true
                }

                // Interactive seek progress bar
                MediaSeekTrack {
                    Layout.fillWidth: true
                    position: root.trackPos
                    duration: root.trackLen
                    canSeek: root.player ? root.player.canSeek && root.player.positionSupported : false
                }

                // Transport buttons row
                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    MediaCircleButton {
                        iconName: "skip_previous"
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Math.round(15 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.previous();
                        }
                    }

                    PlayPauseMorphButton {
                        isPlaying: root.isPlaying
                        buttonSize: Math.round(32 * Theming.paddingMultiplier)
                        iconSize: Math.round(16 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.togglePlaying();
                        }
                    }

                    MediaCircleButton {
                        iconName: "skip_next"
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Math.round(15 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.next();
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Material 2x2 Square Card Mode
    // =========================================================================
    Component {
        id: matTwoByTwoContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Hero album art thumbnail
            MatusMaskedImage {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(96 * Theming.paddingMultiplier)
                radius: Math.round(16 * Theming.paddingMultiplier)
                color: Theming.surfaceContainerHigh
                source: root.artUrl
                sourceSize: Qt.size(240, 240)
                fallbackIcon: "music_note"
                fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                fallbackIconSize: Math.round(40 * Theming.paddingMultiplier)
            }

            // Track metadata
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackTitle
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.Medium
                    color: Theming.surfaceOn
                    elide: Text.ElideRight
                }

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackArtist
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Regular
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    elide: Text.ElideRight
                }
            }

            // Seek progress bar & timestamps
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                MediaSeekTrack {
                    Layout.fillWidth: true
                    position: root.trackPos
                    duration: root.trackLen
                    canSeek: root.player ? root.player.canSeek && root.player.positionSupported : false
                }

                RowLayout {
                    Layout.fillWidth: true

                    MatusText {
                        text: root.formatTime(root.trackPos)
                        size: Theming.fontSizeSmaller
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    MatusText {
                        text: root.formatTime(root.trackLen)
                        size: Theming.fontSizeSmaller
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    }
                }
            }

            // Centered control pill
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: matHeroPillRow.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
                implicitHeight: Math.round(36 * Theming.paddingMultiplier)
                radius: height / 2
                color: Theming.surfaceContainerHigh

                RowLayout {
                    id: matHeroPillRow

                    anchors.centerIn: parent
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    MediaCircleButton {
                        iconName: "skip_previous"
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Math.round(15 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.previous();
                        }
                    }

                    PlayPauseMorphButton {
                        isPlaying: root.isPlaying
                        buttonSize: Math.round(30 * Theming.paddingMultiplier)
                        iconSize: Math.round(16 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.togglePlaying();
                        }
                    }

                    MediaCircleButton {
                        iconName: "skip_next"
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Math.round(15 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.next();
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Material 1x3 Wide Card Mode with Expandable Lyrics Drawer
    // =========================================================================
    Component {
        id: matOneByThreeContent

        Column {
            anchors.fill: parent
            spacing: 0

            // Top Header
            Item {
                width: parent.width
                height: root.cardHeight

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(14 * Theming.paddingMultiplier)
                    spacing: Math.round(14 * Theming.spacingMultiplier)

                    // Album art square
                    MatusMaskedImage {
                        Layout.preferredWidth: Math.round(92 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(92 * Theming.paddingMultiplier)
                        radius: Math.round(18 * Theming.paddingMultiplier)
                        color: Theming.surfaceContainerHigh
                        source: root.artUrl
                        sourceSize: Qt.size(240, 240)
                        fallbackIcon: "music_note"
                        fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                        fallbackIconSize: Math.round(36 * Theming.paddingMultiplier)
                    }

                    // Track details & seek bar
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            Layout.fillWidth: true
                            text: root.trackTitle
                            size: Theming.fontSizeLarge
                            weight: MatusText.Weight.Medium
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.trackArtist
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.Regular
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            elide: Text.ElideRight
                        }

                        Item {
                            Layout.fillHeight: true
                        }

                        // Seek progress bar with timestamps
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(6 * Theming.spacingMultiplier)

                            MatusText {
                                text: root.formatTime(root.trackPos)
                                size: Theming.fontSizeSmaller
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            }

                            MediaSeekTrack {
                                Layout.fillWidth: true
                                position: root.trackPos
                                duration: root.trackLen
                                canSeek: root.player ? root.player.canSeek && root.player.positionSupported : false
                            }

                            MatusText {
                                text: root.formatTime(root.trackLen)
                                size: Theming.fontSizeSmaller
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            }
                        }
                    }

                    // Transport pill with lyrics toggle
                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: matWidePillRow.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
                        implicitHeight: Math.round(42 * Theming.paddingMultiplier)
                        radius: height / 2
                        color: Theming.surfaceContainerHigh

                        RowLayout {
                            id: matWidePillRow

                            anchors.centerIn: parent
                            spacing: Math.round(6 * Theming.spacingMultiplier)

                            MediaCircleButton {
                                iconName: "lyrics"
                                active: root.showLyrics
                                activeColor: Theming.primary
                                buttonSize: Math.round(30 * Theming.paddingMultiplier)
                                iconSize: Math.round(16 * Theming.paddingMultiplier)
                                onClicked: {
                                    root.showLyrics = !root.showLyrics;
                                }
                            }

                            MediaCircleButton {
                                iconName: "skip_previous"
                                buttonSize: Math.round(30 * Theming.paddingMultiplier)
                                iconSize: Math.round(16 * Theming.paddingMultiplier)
                                onClicked: {
                                    if (root.player)
                                        root.player.previous();
                                }
                            }

                            PlayPauseMorphButton {
                                isPlaying: root.isPlaying
                                buttonSize: Math.round(32 * Theming.paddingMultiplier)
                                iconSize: Math.round(17 * Theming.paddingMultiplier)
                                onClicked: {
                                    if (root.player)
                                        root.player.togglePlaying();
                                }
                            }

                            MediaCircleButton {
                                iconName: "skip_next"
                                buttonSize: Math.round(30 * Theming.paddingMultiplier)
                                iconSize: Math.round(16 * Theming.paddingMultiplier)
                                onClicked: {
                                    if (root.player)
                                        root.player.next();
                                }
                            }
                        }
                    }
                }
            }

            // Divider Line
            Rectangle {
                width: parent.width - Math.round(28 * Theming.paddingMultiplier)
                anchors.horizontalCenter: parent.horizontalCenter
                height: 1
                color: Theming.withAlpha(Theming.surfaceOn, 0.10)
                visible: root.showLyrics
            }

            // Expandable Lyrics Drawer
            Item {
                width: parent.width
                height: root.showLyrics ? Math.round(138 * Theming.paddingMultiplier) : 0
                clip: true
                visible: root.showLyrics

                Behavior on height {
                    NumberAnimation {
                        duration: MatusMotion.durationDefaultSpatial
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveDefaultSpatial
                    }
                }

                LyricsView {
                    anchors.fill: parent
                    anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                }
            }
        }
    }

    // =========================================================================
    // Material 2x3 Full Expanded Deck Mode with Synced Lyrics / Ambient Fallback
    // =========================================================================
    Component {
        id: matTwoByThreeContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(14 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Top Header
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(52 * Theming.paddingMultiplier)
                spacing: Math.round(12 * Theming.spacingMultiplier)

                // Mini album art
                MatusMaskedImage {
                    Layout.preferredWidth: Math.round(48 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(48 * Theming.paddingMultiplier)
                    radius: Math.round(12 * Theming.paddingMultiplier)
                    color: Theming.surfaceContainerHigh
                    source: root.artUrl
                    sourceSize: Qt.size(120, 120)
                    fallbackIcon: "music_note"
                    fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                    fallbackIconSize: Math.round(24 * Theming.paddingMultiplier)
                }

                // Metadata
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    MatusText {
                        Layout.fillWidth: true
                        text: root.trackTitle
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.Medium
                        color: Theming.surfaceOn
                        elide: Text.ElideRight
                    }

                    MatusText {
                        Layout.fillWidth: true
                        text: root.trackArtist
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.Regular
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        elide: Text.ElideRight
                    }
                }

                // Compact top transport pill
                Rectangle {
                    implicitWidth: matHeaderPillRow.implicitWidth + Math.round(12 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(36 * Theming.paddingMultiplier)
                    radius: height / 2
                    color: Theming.surfaceContainerHigh

                    RowLayout {
                        id: matHeaderPillRow

                        anchors.centerIn: parent
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MediaCircleButton {
                            iconName: "skip_previous"
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Math.round(16 * Theming.paddingMultiplier)
                            onClicked: {
                                if (root.player)
                                    root.player.previous();
                            }
                        }

                        PlayPauseMorphButton {
                            isPlaying: root.isPlaying
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Math.round(15 * Theming.paddingMultiplier)
                            onClicked: {
                                if (root.player)
                                    root.player.togglePlaying();
                            }
                        }

                        MediaCircleButton {
                            iconName: "skip_next"
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Math.round(16 * Theming.paddingMultiplier)
                            onClicked: {
                                if (root.player)
                                    root.player.next();
                            }
                        }
                    }
                }
            }

            // Divider Line
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theming.withAlpha(Theming.surfaceOn, 0.10)
            }

            // Main Deck Area: Synced Lyrics View OR Ambient Vinyl/Wave Fallback
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                // Synced Lyrics View
                LyricsView {
                    anchors.fill: parent
                    anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                    visible: MatusLyricsService.lines && MatusLyricsService.lines.length > 0
                }

                // Fallback (when no lyrics)
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                    spacing: Math.round(16 * Theming.spacingMultiplier)
                    visible: !MatusLyricsService.lines || MatusLyricsService.lines.length === 0

                    // Ambient Vinyl Art Disc
                    Item {
                        Layout.preferredWidth: Math.round(120 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(120 * Theming.paddingMultiplier)
                        Layout.alignment: Qt.AlignCenter

                        Rectangle {
                            id: matVinylDisc

                            anchors.fill: parent
                            radius: width / 2
                            color: Theming.surfaceContainerHigh

                            RotationAnimation on rotation {
                                running: root.isPlaying
                                from: 0
                                to: 360
                                loops: Animation.Infinite
                                duration: 8000
                            }

                            MatusMaskedImage {
                                anchors.centerIn: parent
                                width: parent.width * 0.48
                                height: parent.height * 0.48
                                radius: width / 2
                                color: Theming.primaryContainer
                                source: root.artUrl
                                sourceSize: Qt.size(120, 120)
                                fallbackIcon: "music_note"
                                fallbackIconColor: Theming.primaryOn
                                fallbackIconSize: Math.round(20 * Theming.paddingMultiplier)
                            }
                        }
                    }

                    // Fallback track details & wave seek controls
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        MatusText {
                            Layout.fillWidth: true
                            text: root.trackTitle
                            size: Theming.fontSizeLarge
                            weight: MatusText.Weight.Medium
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.trackArtist
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Regular
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            elide: Text.ElideRight
                        }

                        Item {
                            Layout.preferredHeight: Math.round(6 * Theming.paddingMultiplier)
                        }

                        MatusWaveSlider {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.round(24 * Theming.paddingMultiplier)
                            revealActive: true
                            value: root.trackPos
                            from: 0
                            to: root.player && root.player.lengthSupported ? Math.max(0.1, root.player.length) : 0.1
                            isPlaying: root.isPlaying
                            seekEnabled: root.player ? root.player.canSeek && root.player.positionSupported : false
                            onSeekRequested: pos => {
                                if (root.player && root.player.canSeek && root.player.positionSupported && isFinite(pos) && pos >= 0)
                                    root.player.position = pos;
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true

                            MatusText {
                                text: root.formatTime(root.trackPos)
                                size: Theming.fontSizeSmaller
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            MatusText {
                                text: root.formatTime(root.trackLen)
                                size: Theming.fontSizeSmaller
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            }
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Liquid Frosted Blur Backdrop Container
    // =========================================================================
    Component {
        id: blurContainer

        Item {
            id: blurMediaContainer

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

            // Dynamic content loader adapting to current sizeMode for Blur Preset
            Loader {
                anchors.fill: parent
                sourceComponent: {
                    if (root.sizeMode === "1x1")
                        return blurOneByOneContent;
                    if (root.sizeMode === "1x2")
                        return blurOneByTwoContent;
                    if (root.sizeMode === "2x2")
                        return blurTwoByTwoContent;
                    if (root.sizeMode === "2x3")
                        return blurTwoByThreeContent;
                    return blurOneByThreeContent;
                }
            }
        }
    }

    // =========================================================================
    // Blur Mode: 1x1 Compact Art Tile
    // =========================================================================
    Component {
        id: blurOneByOneContent

        Item {
            anchors.fill: parent

            // Full-bleed album art thumbnail
            MatusMaskedImage {
                anchors.fill: parent
                source: root.artUrl
                sourceSize: Qt.size(240, 240)
                radius: root.cornerRadius
                color: Theming.surfaceContainerHigh
                fallbackIcon: "music_note"
                fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                fallbackIconSize: Math.round(root.cardHeight * 0.35)
            }

            // Bottom subtle scrim for high-contrast control visibility
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: Math.round(54 * Theming.paddingMultiplier)
                gradient: Gradient {
                    orientation: Gradient.Vertical

                    GradientStop {
                        position: 0.0
                        color: "transparent"
                    }
                    GradientStop {
                        position: 1.0
                        color: Theming.withAlpha("#000000", 0.75)
                    }
                }
            }

            // Overlay transport controls
            RowLayout {
                anchors.bottom: parent.bottom
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottomMargin: Math.round(8 * Theming.paddingMultiplier)
                spacing: Math.round(4 * Theming.spacingMultiplier)
                visible: root.hasPlayer

                MediaCircleButton {
                    iconName: "skip_previous"
                    iconSize: Math.round(15 * Theming.paddingMultiplier)
                    buttonSize: Math.round(26 * Theming.paddingMultiplier)
                    onClicked: {
                        if (root.player)
                            root.player.previous();
                    }
                }

                PlayPauseMorphButton {
                    isPlaying: root.isPlaying
                    buttonSize: Math.round(30 * Theming.paddingMultiplier)
                    iconSize: Math.round(16 * Theming.paddingMultiplier)
                    onClicked: {
                        if (root.player)
                            root.player.togglePlaying();
                    }
                }

                MediaCircleButton {
                    iconName: "skip_next"
                    iconSize: Math.round(15 * Theming.paddingMultiplier)
                    buttonSize: Math.round(26 * Theming.paddingMultiplier)
                    onClicked: {
                        if (root.player)
                            root.player.next();
                    }
                }
            }
        }
    }

    // =========================================================================
    // Blur Mode: 1x2 Horizontal Media Card
    // =========================================================================
    Component {
        id: blurOneByTwoContent

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(12 * Theming.spacingMultiplier)

            // Album art square
            MatusMaskedImage {
                Layout.preferredWidth: Math.round(92 * Theming.paddingMultiplier)
                Layout.preferredHeight: Math.round(92 * Theming.paddingMultiplier)
                Layout.alignment: Qt.AlignVCenter
                radius: Math.round(18 * Theming.paddingMultiplier)
                color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.8)
                source: root.artUrl
                sourceSize: Qt.size(240, 240)
                fallbackIcon: "music_note"
                fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                fallbackIconSize: Math.round(32 * Theming.paddingMultiplier)
            }

            // Track details & compact transport column
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Math.round(2 * Theming.spacingMultiplier)

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackTitle
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.DemiBold
                    color: Theming.surfaceOn
                    elide: Text.ElideRight
                }

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackArtist
                    size: Theming.fontSizeSmall
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    elide: Text.ElideRight
                }

                Item {
                    Layout.fillHeight: true
                }

                // Interactive seek progress bar
                MediaSeekTrack {
                    Layout.fillWidth: true
                    position: root.trackPos
                    duration: root.trackLen
                    canSeek: root.player ? root.player.canSeek && root.player.positionSupported : false
                }

                // Transport buttons row
                RowLayout {
                    Layout.alignment: Qt.AlignRight
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    MediaCircleButton {
                        iconName: "skip_previous"
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Math.round(15 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.previous();
                        }
                    }

                    PlayPauseMorphButton {
                        isPlaying: root.isPlaying
                        buttonSize: Math.round(32 * Theming.paddingMultiplier)
                        iconSize: Math.round(16 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.togglePlaying();
                        }
                    }

                    MediaCircleButton {
                        iconName: "skip_next"
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Math.round(15 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.next();
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Blur Mode: 2x2 Square Hero Card
    // =========================================================================
    Component {
        id: blurTwoByTwoContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Hero album art thumbnail
            MatusMaskedImage {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(96 * Theming.paddingMultiplier)
                radius: Math.round(16 * Theming.paddingMultiplier)
                color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.8)
                source: root.artUrl
                sourceSize: Qt.size(240, 240)
                fallbackIcon: "music_note"
                fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                fallbackIconSize: Math.round(40 * Theming.paddingMultiplier)
            }

            // Track metadata
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackTitle
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.DemiBold
                    color: Theming.surfaceOn
                    elide: Text.ElideRight
                }

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackArtist
                    size: Theming.fontSizeSmall
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    elide: Text.ElideRight
                }
            }

            // Seek progress bar & timestamps
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                MediaSeekTrack {
                    Layout.fillWidth: true
                    position: root.trackPos
                    duration: root.trackLen
                    canSeek: root.player ? root.player.canSeek && root.player.positionSupported : false
                }

                RowLayout {
                    Layout.fillWidth: true

                    MatusText {
                        text: root.formatTime(root.trackPos)
                        size: Theming.fontSizeSmaller
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    MatusText {
                        text: root.formatTime(root.trackLen)
                        size: Theming.fontSizeSmaller
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    }
                }
            }

            // Centered frosted control pill
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: blurHeroPillRow.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
                implicitHeight: Math.round(36 * Theming.paddingMultiplier)
                radius: height / 2
                color: Theming.withAlpha("#ffffff", 0.18)
                border.width: 1
                border.color: Theming.withAlpha("#ffffff", 0.35)

                RowLayout {
                    id: blurHeroPillRow

                    anchors.centerIn: parent
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    MediaCircleButton {
                        iconName: "skip_previous"
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Math.round(15 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.previous();
                        }
                    }

                    PlayPauseMorphButton {
                        isPlaying: root.isPlaying
                        buttonSize: Math.round(30 * Theming.paddingMultiplier)
                        iconSize: Math.round(16 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.togglePlaying();
                        }
                    }

                    MediaCircleButton {
                        iconName: "skip_next"
                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                        iconSize: Math.round(15 * Theming.paddingMultiplier)
                        onClicked: {
                            if (root.player)
                                root.player.next();
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Blur Mode: 1x3 Wide Card with Expandable Lyrics Drawer
    // =========================================================================
    Component {
        id: blurOneByThreeContent

        Column {
            anchors.fill: parent
            spacing: 0

            // Top Header
            Item {
                width: parent.width
                height: root.cardHeight

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(14 * Theming.paddingMultiplier)
                    spacing: Math.round(14 * Theming.spacingMultiplier)

                    // Album art square
                    MatusMaskedImage {
                        Layout.preferredWidth: Math.round(92 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(92 * Theming.paddingMultiplier)
                        radius: Math.round(18 * Theming.paddingMultiplier)
                        color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.8)
                        source: root.artUrl
                        sourceSize: Qt.size(240, 240)
                        fallbackIcon: "music_note"
                        fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                        fallbackIconSize: Math.round(36 * Theming.paddingMultiplier)
                    }

                    // Track details & seek bar
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusText {
                            Layout.fillWidth: true
                            text: root.trackTitle
                            size: Theming.fontSizeLarge
                            weight: MatusText.Weight.Bold
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.trackArtist
                            size: Theming.fontSizeSmall
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            elide: Text.ElideRight
                        }

                        Item {
                            Layout.fillHeight: true
                        }

                        // Seek progress bar with timestamps
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: Math.round(6 * Theming.spacingMultiplier)

                            MatusText {
                                text: root.formatTime(root.trackPos)
                                size: Theming.fontSizeSmaller
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            }

                            MediaSeekTrack {
                                Layout.fillWidth: true
                                position: root.trackPos
                                duration: root.trackLen
                                canSeek: root.player ? root.player.canSeek && root.player.positionSupported : false
                            }

                            MatusText {
                                text: root.formatTime(root.trackLen)
                                size: Theming.fontSizeSmaller
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            }
                        }
                    }

                    // Transport pill with lyrics toggle
                    Rectangle {
                        Layout.alignment: Qt.AlignVCenter
                        implicitWidth: blurWidePillRow.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
                        implicitHeight: Math.round(42 * Theming.paddingMultiplier)
                        radius: height / 2
                        color: Theming.withAlpha("#ffffff", 0.18)
                        border.width: 1
                        border.color: Theming.withAlpha("#ffffff", 0.35)

                        RowLayout {
                            id: blurWidePillRow

                            anchors.centerIn: parent
                            spacing: Math.round(6 * Theming.spacingMultiplier)

                            MediaCircleButton {
                                iconName: "lyrics"
                                active: root.showLyrics
                                activeColor: Theming.primary
                                buttonSize: Math.round(30 * Theming.paddingMultiplier)
                                iconSize: Math.round(16 * Theming.paddingMultiplier)
                                onClicked: {
                                    root.showLyrics = !root.showLyrics;
                                }
                            }

                            MediaCircleButton {
                                iconName: "skip_previous"
                                buttonSize: Math.round(30 * Theming.paddingMultiplier)
                                iconSize: Math.round(16 * Theming.paddingMultiplier)
                                onClicked: {
                                    if (root.player)
                                        root.player.previous();
                                }
                            }

                            PlayPauseMorphButton {
                                isPlaying: root.isPlaying
                                buttonSize: Math.round(32 * Theming.paddingMultiplier)
                                iconSize: Math.round(17 * Theming.paddingMultiplier)
                                onClicked: {
                                    if (root.player)
                                        root.player.togglePlaying();
                                }
                            }

                            MediaCircleButton {
                                iconName: "skip_next"
                                buttonSize: Math.round(30 * Theming.paddingMultiplier)
                                iconSize: Math.round(16 * Theming.paddingMultiplier)
                                onClicked: {
                                    if (root.player)
                                        root.player.next();
                                }
                            }
                        }
                    }
                }
            }

            // Divider Line
            Rectangle {
                width: parent.width - Math.round(28 * Theming.paddingMultiplier)
                anchors.horizontalCenter: parent.horizontalCenter
                height: 1
                color: Theming.withAlpha(Theming.surfaceOn, 0.12)
                visible: root.showLyrics
            }

            // Expandable Lyrics Drawer
            Item {
                width: parent.width
                height: root.showLyrics ? Math.round(138 * Theming.paddingMultiplier) : 0
                clip: true
                visible: root.showLyrics

                Behavior on height {
                    NumberAnimation {
                        duration: MatusMotion.durationDefaultSpatial
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveDefaultSpatial
                    }
                }

                LyricsView {
                    anchors.fill: parent
                    anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                }
            }
        }
    }

    // =========================================================================
    // Blur Mode: 2x3 Full Expanded Deck with Synced Lyrics / Ambient Fallback
    // =========================================================================
    Component {
        id: blurTwoByThreeContent

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: Math.round(14 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            // Top Header (52px)
            RowLayout {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(52 * Theming.paddingMultiplier)
                spacing: Math.round(12 * Theming.spacingMultiplier)

                // Mini album art
                MatusMaskedImage {
                    Layout.preferredWidth: Math.round(48 * Theming.paddingMultiplier)
                    Layout.preferredHeight: Math.round(48 * Theming.paddingMultiplier)
                    radius: Math.round(12 * Theming.paddingMultiplier)
                    color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.8)
                    source: root.artUrl
                    sourceSize: Qt.size(120, 120)
                    fallbackIcon: "music_note"
                    fallbackIconColor: Theming.withAlpha(Theming.surfaceOn, 0.4)
                    fallbackIconSize: Math.round(24 * Theming.paddingMultiplier)
                }

                // Metadata
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    MatusText {
                        Layout.fillWidth: true
                        text: root.trackTitle
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.Bold
                        color: Theming.surfaceOn
                        elide: Text.ElideRight
                    }

                    MatusText {
                        Layout.fillWidth: true
                        text: root.trackArtist
                        size: Theming.fontSizeSmall
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        elide: Text.ElideRight
                    }
                }

                // Compact top transport pill
                Rectangle {
                    implicitWidth: blurHeaderPillRow.implicitWidth + Math.round(12 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(36 * Theming.paddingMultiplier)
                    radius: height / 2
                    color: Theming.withAlpha("#ffffff", 0.18)
                    border.width: 1
                    border.color: Theming.withAlpha("#ffffff", 0.35)

                    RowLayout {
                        id: blurHeaderPillRow

                        anchors.centerIn: parent
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MediaCircleButton {
                            iconName: "skip_previous"
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Math.round(16 * Theming.paddingMultiplier)
                            onClicked: {
                                if (root.player)
                                    root.player.previous();
                            }
                        }

                        PlayPauseMorphButton {
                            isPlaying: root.isPlaying
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Math.round(15 * Theming.paddingMultiplier)
                            onClicked: {
                                if (root.player)
                                    root.player.togglePlaying();
                            }
                        }

                        MediaCircleButton {
                            iconName: "skip_next"
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Math.round(16 * Theming.paddingMultiplier)
                            onClicked: {
                                if (root.player)
                                    root.player.next();
                            }
                        }
                    }
                }
            }

            // Divider Line
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                color: Theming.withAlpha(Theming.surfaceOn, 0.10)
            }

            // Main Deck Area: Synced Lyrics View OR Ambient Vinyl/Wave Fallback
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                // Synced Lyrics View (active when lyrics are found)
                LyricsView {
                    anchors.fill: parent
                    anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                    visible: MatusLyricsService.lines && MatusLyricsService.lines.length > 0
                }

                // Ambient Music Deck Fallback (active when no lyrics are available)
                RowLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                    spacing: Math.round(16 * Theming.spacingMultiplier)
                    visible: !MatusLyricsService.lines || MatusLyricsService.lines.length === 0

                    // Ambient Vinyl Art Disc
                    Item {
                        Layout.preferredWidth: Math.round(120 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(120 * Theming.paddingMultiplier)
                        Layout.alignment: Qt.AlignCenter

                        // Rotating vinyl disc ring
                        Rectangle {
                            id: blurVinylDisc

                            anchors.fill: parent
                            radius: width / 2
                            color: Theming.withAlpha("#111111", 0.85)
                            border.width: 1
                            border.color: Theming.withAlpha("#ffffff", 0.15)

                            RotationAnimation on rotation {
                                running: root.isPlaying
                                from: 0
                                to: 360
                                loops: Animation.Infinite
                                duration: 8000
                            }

                            // Concentric groove lines
                            Rectangle {
                                anchors.centerIn: parent
                                width: parent.width * 0.75
                                height: parent.height * 0.75
                                radius: width / 2
                                color: "transparent"
                                border.width: 1
                                border.color: Theming.withAlpha("#ffffff", 0.08)
                            }

                            // Center album art disc
                            MatusMaskedImage {
                                anchors.centerIn: parent
                                width: parent.width * 0.48
                                height: parent.height * 0.48
                                radius: width / 2
                                color: Theming.primaryContainer
                                source: root.artUrl
                                sourceSize: Qt.size(120, 120)
                                fallbackIcon: "music_note"
                                fallbackIconColor: Theming.primaryOn
                                fallbackIconSize: Math.round(20 * Theming.paddingMultiplier)
                            }
                        }
                    }

                    // Fallback track details & wave seek controls
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        MatusText {
                            Layout.fillWidth: true
                            text: root.trackTitle
                            size: Theming.fontSizeLarge
                            weight: MatusText.Weight.Bold
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.trackArtist
                            size: Theming.fontSizeNormal
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            elide: Text.ElideRight
                        }

                        Item {
                            Layout.preferredHeight: Math.round(6 * Theming.paddingMultiplier)
                        }

                        // Wave progress slider
                        MatusWaveSlider {
                            Layout.fillWidth: true
                            Layout.preferredHeight: Math.round(24 * Theming.paddingMultiplier)
                            revealActive: true
                            value: root.trackPos
                            from: 0
                            to: root.player && root.player.lengthSupported ? Math.max(0.1, root.player.length) : 0.1
                            isPlaying: root.isPlaying
                            seekEnabled: root.player ? root.player.canSeek && root.player.positionSupported : false
                            onSeekRequested: pos => {
                                if (root.player && root.player.canSeek && root.player.positionSupported && isFinite(pos) && pos >= 0)
                                    root.player.position = pos;
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true

                            MatusText {
                                text: root.formatTime(root.trackPos)
                                size: Theming.fontSizeSmaller
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            MatusText {
                                text: root.formatTime(root.trackLen)
                                size: Theming.fontSizeSmaller
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                            }
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // Reusable Child Components
    // =========================================================================

    // Interactive seek progress bar component
    component MediaSeekTrack: Item {
        id: seekTrack

        property real position: 0
        property real duration: 0
        property bool canSeek: false
        property real trackHeight: Math.round(4 * Theming.paddingMultiplier)
        property real hitHeight: Math.round(16 * Theming.paddingMultiplier)
        property bool isDragging: false
        property real dragNormalized: 0

        readonly property real currentRatio: {
            if (seekTrack.isDragging)
                return seekTrack.dragNormalized;
            if (!seekTrack.duration || seekTrack.duration <= 0)
                return 0;
            return Math.max(0, Math.min(1.0, seekTrack.position / seekTrack.duration));
        }

        implicitWidth: 100
        implicitHeight: hitHeight

        // Visual track background
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            height: seekTrack.trackHeight
            radius: height / 2
            color: Theming.withAlpha(Theming.surfaceOn, 0.15)

            // Filled active progress
            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width * seekTrack.currentRatio
                radius: height / 2
                color: seekMouseArea.containsMouse || seekTrack.isDragging ? Theming.primary : Theming.withAlpha(Theming.primary, 0.85)

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            // Scrub handle dot
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, Math.min(parent.width - width, (parent.width * seekTrack.currentRatio) - (width / 2)))
                width: seekMouseArea.containsMouse || seekTrack.isDragging ? Math.round(10 * Theming.paddingMultiplier) : 0
                height: width
                radius: width / 2
                color: Theming.primary
                visible: seekTrack.canSeek && (seekMouseArea.containsMouse || seekTrack.isDragging)

                Behavior on width {
                    NumberAnimation {
                        duration: MatusMotion.durationShort3
                        easing.bezierCurve: MatusMotion.curveFastSpatial
                    }
                }
            }
        }

        MouseArea {
            id: seekMouseArea

            function updateSeek(mouseX) {
                const ratio = Math.max(0, Math.min(1.0, mouseX / width));
                seekTrack.dragNormalized = ratio;
                return ratio * seekTrack.duration;
            }

            anchors.fill: parent
            hoverEnabled: true
            enabled: seekTrack.canSeek && seekTrack.duration > 0
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

            onPressed: mouse => {
                seekTrack.isDragging = true;
                updateSeek(mouse.x);
            }

            onPositionChanged: mouse => {
                if (seekTrack.isDragging)
                    updateSeek(mouse.x);
            }

            onReleased: mouse => {
                if (seekTrack.isDragging) {
                    const targetSec = updateSeek(mouse.x);
                    if (root.player && root.player.canSeek && root.player.positionSupported && isFinite(targetSec) && targetSec >= 0)
                        root.player.position = targetSec;
                    seekTrack.isDragging = false;
                }
            }

            onCanceled: {
                seekTrack.isDragging = false;
            }
        }
    }

    // Morphing Play/Pause Shape Button (Cookie6Sided <-> SoftBurst with rotational leap)
    component PlayPauseMorphButton: Item {
        id: playPauseBtn

        property bool isPlaying: false
        property real buttonSize: Math.round(34 * Theming.paddingMultiplier)
        property real iconSize: Math.round(18 * Theming.paddingMultiplier)
        property real rotationAngle: playPauseBtn.isPlaying ? 24 : 0

        signal clicked

        Layout.preferredWidth: buttonSize
        Layout.preferredHeight: buttonSize
        implicitWidth: buttonSize
        implicitHeight: buttonSize

        MaterialShape {
            id: shapeBg

            anchors.fill: parent
            shape: playPauseBtn.isPlaying ? MaterialShape.Shape.SoftBurst : MaterialShape.Shape.Cookie6Sided
            color: btnMouseArea.containsPress ? Theming.mix(Theming.primary, Theming.primaryOn, 0.75) : Theming.primary
            transform: Rotation {
                origin.x: shapeBg.width / 2
                origin.y: shapeBg.height / 2
                angle: playPauseBtn.rotationAngle

                Behavior on angle {
                    NumberAnimation {
                        duration: MatusMotion.scaledMs(450)
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveFastSpatial
                    }
                }
            }

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        MatusIcon {
            anchors.centerIn: parent
            text: playPauseBtn.isPlaying ? "pause" : "play_arrow"
            font.pixelSize: playPauseBtn.iconSize
            fill: 1
            color: Theming.primaryOn
        }

        MouseArea {
            id: btnMouseArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: playPauseBtn.clicked()
        }
    }

    // Circular Transport Action Button with Background & Ripple Feedback
    component MediaCircleButton: Rectangle {
        id: circleBtn

        property string iconName: ""
        property real buttonSize: Math.round(30 * Theming.paddingMultiplier)
        property real iconSize: Math.round(16 * Theming.paddingMultiplier)
        property bool active: false
        property color activeColor: Theming.primary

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
                return Theming.withAlpha(Theming.surfaceOn, 0.22);
            if (btnMouseArea.containsMouse)
                return Theming.withAlpha(Theming.surfaceOn, 0.14);
            return Theming.withAlpha(Theming.surfaceOn, 0.08);
        }

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusIcon {
            anchors.centerIn: parent
            text: circleBtn.iconName
            font.pixelSize: circleBtn.iconSize
            fill: circleBtn.active ? 1 : 0
            color: circleBtn.active ? Theming.primaryOn : Theming.surfaceOn
        }

        MouseArea {
            id: btnMouseArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: circleBtn.clicked()
        }
    }
}
