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
import qs.Components.Visual
import qs.Modules.Bar.Popout.Dashboard.Components
import qs.Modules.Bar.Popout.Dashboard.Music

// Material 3 Expressive Media Player desktop widget: album art with glass glare,
// ambient blurred backdrop, interactive seek tracks with scrub handles,
// M3 shape-morph controls, wave seek slider, and graceful empty-state fallbacks across
// 1x1, 1x2, 2x2, 1x3, and 2x3 size modes.
// One shared content tree driven by a style state machine.
Item {
    id: root

    // --- Public API ---
    property string sizeMode: "1x3"
    property string style: MatusConfig.backgroundWidgets.media.style || "material"
    property string backgroundMode: MatusConfig.backgroundWidgets.media.backgroundMode || "art"

    readonly property bool isMaterial: root.style === "material"
    readonly property bool isBlur: root.style === "blur"
    readonly property bool isGlass: root.style === "glass"

    // --- Media & Player State ---
    readonly property var player: MatusMprisService.activePlayer
    readonly property string artUrl: root.player && root.player.trackArtUrl ? root.player.trackArtUrl.toString() : ""
    readonly property string effectiveBgSource: {
        if (root.backgroundMode === "wallpaper")
            return MatusWallpaperService.stillImageUrl;
        return root.artUrl;
    }
    readonly property bool hasPlayer: !!root.player
    readonly property bool isPlaying: root.player ? root.player.isPlaying : false
    readonly property string trackTitle: root.player ? (root.player.trackTitle || "Not Playing") : "No Media Player"
    readonly property string trackArtist: root.player ? (root.player.trackArtist || "Play music to see metadata") : "Inactive"
    readonly property real trackPos: root.player && root.player.position ? root.player.position : 0
    readonly property real trackLen: root.player && root.player.length ? root.player.length : 0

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

    // --- Layout & Dimension Tokens ---
    readonly property real cardSpacing: Math.round(12 * Theming.spacingMultiplier)
    readonly property real singleWidth: Math.round(132 * Theming.paddingMultiplier)
    readonly property real cardHeight: Math.round(128 * Theming.paddingMultiplier)
    readonly property real doubleCardHeight: Math.round(root.cardHeight * 2 + root.cardSpacing)
    readonly property real cornerRadius: Math.round(26 * Theming.radiusMultiplier)
    readonly property real buttonSize: Math.round(34 * Theming.paddingMultiplier)
    readonly property real buttonIconSize: Math.round(18 * Theming.fontMultiplier)

    readonly property real snapWidth1: root.singleWidth
    readonly property real snapWidth2: root.singleWidth * 2 + root.cardSpacing
    readonly property real snapWidth3: root.singleWidth * 3 + root.cardSpacing * 2

    // --- Style State Machine ---
    readonly property color onSurface: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn
    readonly property real dimOpacity: 0.65

    // Hairline card chrome — glass only (material and blur have zero borders)
    readonly property real cardBorderWidth: root.isGlass ? 1 : 0
    readonly property color cardBorderColor: Theming.withAlpha(root.onSurface, 0.12)

    // Control pills & washes
    readonly property color controlPillBg: root.isMaterial ? Theming.withAlpha(root.onSurface, 0.10) : (root.isBlur ? Theming.withAlpha("#ffffff", 0.16) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.75))
    readonly property color circleBtnBg: Theming.withAlpha(root.onSurface, 0.08)
    readonly property color circleBtnHover: Theming.withAlpha(root.onSurface, 0.14)
    readonly property color circleBtnPress: Theming.withAlpha(root.onSurface, 0.22)
    readonly property color seekTrackBg: Theming.withAlpha(root.onSurface, 0.15)
    readonly property color dividerColor: Theming.withAlpha(root.onSurface, 0.15)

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
            name: "1x3"

            PropertyChanges {
                target: root
                widgetWidth: root.snapWidth3
                widgetHeight: root.cardHeight + (root.showLyrics ? Math.round(140 * Theming.paddingMultiplier) : 0)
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

    // Style backdrop: ambient wallpaper/art (glass), flat M3 surface (material) or live dither blur (blur)
    Loader {
        anchors.fill: parent
        sourceComponent: root.isMaterial ? materialBackdrop : (root.isBlur ? blurBackdrop : glassBackdrop)
    }

    // Shared size-mode content loader, driven by root.state
    Loader {
        id: contentLoader

        anchors.fill: parent
        sourceComponent: oneByThreeContent
    }

    // =========================================================================
    // STYLE BACKDROPS
    // =========================================================================

    // Glass: ambient blurred album art or wallpaper (configurable via backgroundMode) + specular glare
    Component {
        id: glassBackdrop

        ClippingRectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            color: Theming.surfaceContainer

            Image {
                id: bgArtSource

                anchors.fill: parent
                source: root.effectiveBgSource
                sourceSize: Qt.size(480, 480)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: root.backgroundMode === "wallpaper"
                visible: false
            }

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

            Rectangle {
                anchors.fill: parent
                color: Theming.withAlpha(Theming.surfaceContainer, root.effectiveBgSource !== "" ? 0.65 : 0.95)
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

    // --- 1x1 Compact Art Tile Mode ---
    Component {
        id: oneByOneContent

        ClippingRectangle {
            anchors.fill: parent
            radius: root.cornerRadius
            color: "transparent"

            // Full-bleed album art thumbnail
            MatusMaskedImage {
                anchors.fill: parent
                source: root.artUrl
                sourceSize: Qt.size(240, 240)
                radius: root.cornerRadius
                color: Theming.surfaceContainerHigh
                fallbackIcon: "music_note"
                fallbackIconColor: Theming.withAlpha(root.onSurface, 0.40)
                fallbackIconSize: Math.round(root.cardHeight * 0.35)
            }

            // Bottom gradient scrim for control contrast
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

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (root.player)
                        root.player.togglePlaying();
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

            // Empty state (no player)
            ColumnLayout {
                anchors.centerIn: parent
                spacing: Math.round(4 * Theming.spacingMultiplier)
                visible: !root.hasPlayer

                MatusIcon {
                    Layout.alignment: Qt.AlignHCenter
                    text: "music_off"
                    font.pixelSize: Math.round(28 * Theming.fontMultiplier)
                    color: Theming.withAlpha(root.onSurface, 0.45)
                }

                MatusText {
                    Layout.alignment: Qt.AlignHCenter
                    text: "No Media"
                    size: Theming.fontSizeSmaller
                    color: Theming.withAlpha(root.onSurface, 0.50)
                }
            }
        }
    }

    // --- 1x2 Horizontal Media Card Mode ---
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
                color: Theming.surfaceContainerHigh
                source: root.artUrl
                sourceSize: Qt.size(240, 240)
                fallbackIcon: "music_note"
                fallbackIconColor: Theming.withAlpha(root.onSurface, 0.45)
                fallbackIconSize: Math.round(32 * Theming.paddingMultiplier)
            }

            // Track details & compact transport column
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: Math.round(2 * Theming.spacingMultiplier)

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackArtist
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.DemiBold
                    color: root.onSurface
                    elide: Text.ElideRight
                }

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackTitle
                    size: Theming.fontSizeSmaller
                    weight: MatusText.Weight.Regular
                    color: root.onSurface
                    opacity: root.dimOpacity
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

                // Transport buttons pill
                Rectangle {
                    Layout.alignment: Qt.AlignRight
                    implicitWidth: transportPillRow1x2.implicitWidth + Math.round(12 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(36 * Theming.paddingMultiplier)
                    radius: height / 2
                    color: root.controlPillBg
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorderColor

                    RowLayout {
                        id: transportPillRow1x2

                        anchors.centerIn: parent
                        spacing: Math.round(4 * Theming.spacingMultiplier)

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
    }

    // --- 2x2 Square Card Mode ---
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
                color: Theming.surfaceContainerHigh
                source: root.artUrl
                sourceSize: Qt.size(240, 240)
                fallbackIcon: "music_note"
                fallbackIconColor: Theming.withAlpha(root.onSurface, 0.45)
                fallbackIconSize: Math.round(40 * Theming.paddingMultiplier)
            }

            // Track metadata
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackArtist
                    size: Theming.fontSizeNormal
                    weight: MatusText.Weight.DemiBold
                    color: root.onSurface
                    elide: Text.ElideRight
                }

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackTitle
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Regular
                    color: root.onSurface
                    opacity: root.dimOpacity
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
                        color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    MatusText {
                        text: root.formatTime(root.trackLen)
                        size: Theming.fontSizeSmaller
                        color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                    }
                }
            }

            // Centered control pill
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: heroPillRow.implicitWidth + Math.round(14 * Theming.paddingMultiplier)
                implicitHeight: Math.round(36 * Theming.paddingMultiplier)
                radius: height / 2
                color: root.controlPillBg
                border.width: root.cardBorderWidth
                border.color: root.cardBorderColor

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

    // --- 1x3 Wide Card Mode with Expandable Lyrics Drawer ---
    Component {
        id: oneByThreeContent

        Column {
            anchors.fill: parent
            spacing: 0

            // Top Header (128px) — same layout as 1x2, with lyrics button on the left
            Item {
                width: parent.width
                height: root.cardHeight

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
                        fallbackIconColor: Theming.withAlpha(root.onSurface, 0.45)
                        fallbackIconSize: Math.round(32 * Theming.paddingMultiplier)
                    }

                    // Metadata, controls, seek bar & timestamps column
                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: Math.round(2 * Theming.spacingMultiplier)

                        // Top row: Artist & Title on left, Transport pill on right
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.topMargin: Math.round(12 * Theming.paddingMultiplier)
                            spacing: Math.round(8 * Theming.spacingMultiplier)

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 1

                                MatusText {
                                    Layout.fillWidth: true
                                    text: root.trackArtist
                                    size: Theming.fontSizeSmall
                                    weight: MatusText.Weight.DemiBold
                                    color: root.onSurface
                                    elide: Text.ElideRight
                                }

                                MatusText {
                                    Layout.fillWidth: true
                                    text: root.trackTitle
                                    size: Theming.fontSizeSmaller
                                    weight: MatusText.Weight.Regular
                                    color: root.onSurface
                                    opacity: root.dimOpacity
                                    elide: Text.ElideRight
                                }
                            }

                            // Transport buttons pill (with lyrics button inside on the left)
                            Rectangle {
                                Layout.alignment: Qt.AlignVCenter
                                implicitWidth: transportPillRow1x3.implicitWidth + Math.round(12 * Theming.paddingMultiplier)
                                implicitHeight: Math.round(36 * Theming.paddingMultiplier)
                                radius: height / 2
                                color: root.controlPillBg
                                border.width: root.cardBorderWidth
                                border.color: root.cardBorderColor

                                RowLayout {
                                    id: transportPillRow1x3

                                    anchors.centerIn: parent
                                    spacing: Math.round(4 * Theming.spacingMultiplier)

                                    MediaCircleButton {
                                        iconName: "lyrics"
                                        active: root.showLyrics
                                        activeColor: Theming.primary
                                        buttonSize: Math.round(28 * Theming.paddingMultiplier)
                                        iconSize: Math.round(15 * Theming.paddingMultiplier)
                                        onClicked: root.showLyrics = !root.showLyrics
                                    }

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

                        Item {
                            Layout.fillHeight: true
                        }

                        // Full-width interactive seek progress bar
                        MediaSeekTrack {
                            Layout.fillWidth: true
                            position: root.trackPos
                            duration: root.trackLen
                            canSeek: root.player ? root.player.canSeek && root.player.positionSupported : false
                        }

                        // Timestamps row below the progress line
                        RowLayout {
                            Layout.fillWidth: true

                            MatusText {
                                text: root.formatTime(root.trackPos)
                                size: Theming.fontSizeSmaller
                                color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            MatusText {
                                text: root.formatTime(root.trackLen)
                                size: Theming.fontSizeSmaller
                                color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                            }
                        }
                    }
                }
            }

            // Divider Line
            Rectangle {
                width: parent.width - Math.round(24 * Theming.paddingMultiplier)
                anchors.horizontalCenter: parent.horizontalCenter
                height: 1
                color: root.dividerColor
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

    // --- 2x3 Full Expanded Deck Mode with Synced Lyrics / Ambient Fallback ---
    Component {
        id: twoByThreeContent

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
                    fallbackIconColor: Theming.withAlpha(root.onSurface, 0.45)
                    fallbackIconSize: Math.round(24 * Theming.paddingMultiplier)
                }

                // Metadata
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    MatusText {
                        Layout.fillWidth: true
                        text: root.trackArtist
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.DemiBold
                        color: root.onSurface
                        elide: Text.ElideRight
                    }

                    MatusText {
                        Layout.fillWidth: true
                        text: root.trackTitle
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.Regular
                        color: root.onSurface
                        opacity: root.dimOpacity
                        elide: Text.ElideRight
                    }
                }

                // Compact top transport pill
                Rectangle {
                    implicitWidth: headerPillRow.implicitWidth + Math.round(12 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(36 * Theming.paddingMultiplier)
                    radius: height / 2
                    color: root.controlPillBg
                    border.width: root.cardBorderWidth
                    border.color: root.cardBorderColor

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
                color: root.dividerColor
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
                        Layout.preferredWidth: Math.round(140 * Theming.paddingMultiplier)
                        Layout.preferredHeight: Math.round(140 * Theming.paddingMultiplier)
                        Layout.alignment: Qt.AlignCenter

                        VinylDisc {
                            anchors.centerIn: parent
                            width: parent.width
                            height: parent.height
                            discSize: Math.round(116 * Theming.paddingMultiplier)
                            isOpen: root.visible && (!MatusLyricsService.lines || MatusLyricsService.lines.length === 0)
                            player: root.player
                        }
                    }

                    // Fallback track details & wave seek controls (clean without shuffle/repeat)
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
                            color: root.onSurface
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: root.trackArtist
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Regular
                            color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                            elide: Text.ElideRight
                        }

                        Item {
                            Layout.preferredHeight: Math.round(8 * Theming.paddingMultiplier)
                        }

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
                                color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            MatusText {
                                text: root.formatTime(root.trackLen)
                                size: Theming.fontSizeSmaller
                                color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                            }
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // INLINE REUSABLE COMPONENTS
    // =========================================================================

    // Interactive seek progress bar component
    component MediaSeekTrack: Item {
        id: seekTrack

        // --- Public API ---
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
            color: root.seekTrackBg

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
            preventStealing: true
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

        // --- Public API ---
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

    // Circular Transport Action Button with Background & Feedback
    component MediaCircleButton: Rectangle {
        id: circleBtn

        // --- Public API ---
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
        color: circleBtn.active ? circleBtn.activeColor : (btnMouseArea.containsPress ? root.circleBtnPress : (btnMouseArea.containsMouse ? root.circleBtnHover : root.circleBtnBg))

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
            color: circleBtn.active ? Theming.primaryOn : root.onSurface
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
