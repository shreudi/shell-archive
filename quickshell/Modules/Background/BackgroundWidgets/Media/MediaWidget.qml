pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Background.BackgroundWidgets.Components

// Material 3 Expressive Media Player desktop widget: album art with glass glare,
// ambient blurred backdrop, interactive seek tracks with scrub handles,
// M3 shape-morph controls, wave seek slider, and graceful empty-state fallbacks across
// 1x1, 1x2, 2x2, and 1x3 size modes.
// One shared content tree driven by a style state machine.
BackgroundWidgetRoot {
    id: root

    // --- Public API ---
    property string sizeMode: "1x3"
    property string style: "material"
    property string backgroundMode: "art"
    // Catalog previews: hide real album art behind the music-note fallback
    property bool preview: false
    // Preview placeholder palette: secondary-container chip, containerless full-bleed (1x1)
    readonly property color artPlaceholderBg: root.preview ? Theming.secondaryContainer : Theming.surfaceContainerHigh
    readonly property color artPlaceholderBgFull: root.preview ? "transparent" : Theming.surfaceContainerHigh
    readonly property color artPlaceholderIcon: root.preview ? Theming.secondaryContainerOn : Theming.withAlpha(root.onSurface, 0.45)

    readonly property bool isMaterial: root.style === "material"
    readonly property bool isBlur: root.style === "blur"
    readonly property bool isGlass: root.style === "glass"

    // --- Media & Player State ---
    readonly property var player: MatusMprisService.activePlayer
    readonly property string artUrl: root.preview ? "" : (root.player && root.player.trackArtUrl ? root.player.trackArtUrl.toString() : "")
    readonly property string effectiveBgSource: {
        if (root.backgroundMode === "wallpaper")
            return MatusWallpaperService.stillImageUrl
        return root.artUrl
    }
    readonly property bool hasPlayer: !!root.player
    // Catalog previews: simulated playing state with placeholder metadata
    readonly property bool isPlaying: root.preview || (root.player ? root.player.isPlaying : false)
    readonly property string trackTitle: root.preview ? "Track Title" : (root.player ? (root.player.trackTitle || "Not Playing") : "No Media Player")
    readonly property string trackArtist: root.preview ? "Artist Name" : (root.player ? (root.player.trackArtist || "Play music to see metadata") : "Inactive")
    readonly property real trackPos: root.preview ? 64 : (root.player && root.player.position ? root.player.position : 0)
    readonly property real trackLen: root.preview ? 195 : (root.player && root.player.length ? root.player.length : 0)

    // --- Screen & Canvas Coordinate Tracking (for real-time blur wallpaper alignment) ---
    readonly property real screenWidth: root.Window.window ? root.Window.window.width : Screen.width

    readonly property real screenHeight: root.Window.window ? root.Window.window.height : Screen.height

    // --- Layout & Dimension Tokens ---
    readonly property real cardSpacing: root.cellSpacing

    readonly property real singleWidth: root.cellWidth

    readonly property real cardHeight: root.cellHeight

    readonly property real doubleCardHeight: root.cellHeight2
    // 1x3 is a thin strip, not a full grid cell tall
    readonly property real oneByThreeHeight: 72

    readonly property real cornerRadius: 26
    readonly property real cardRadius: root.sizeMode === "1x3" ? root.widgetHeight / 2 : root.sizeMode === "2x2" ? 48 : root.cornerRadius

    readonly property real snapWidth1: root.singleWidth

    readonly property real snapWidth2: root.cellWidth2

    readonly property real snapWidth3: root.cellWidth3

    // --- Style State Machine ---
    readonly property color onSurface: root.isMaterial ? Theming.primaryContainerOn : Theming.surfaceOn

    readonly property real dimOpacity: 0.65

    // Hairline card chrome — glass only (material and blur have zero borders)
    readonly property real cardBorderWidth: root.isGlass ? 1 : 0

    // Control pills & washes

    // --- Geometry & Dimensions ---
    readonly property real targetWidth: {
        switch (root.sizeMode) {
        case "1x1":
            return root.snapWidth1
        case "1x2":
        case "2x2":
            return root.snapWidth2
        case "1x3":
        default:
            return root.snapWidth3
        }
    }

    readonly property real targetHeight: {
        switch (root.sizeMode) {
        case "1x1":
        case "1x2":
            return root.cardHeight
        case "2x2":
            return root.doubleCardHeight
        case "1x3":
            return root.oneByThreeHeight
        default:
            return root.cardHeight
        }
    }

    property real widgetWidth: targetWidth

    property real widgetHeight: targetHeight

    // --- Helper Functions ---
    function formatTime(seconds) {
        if (!seconds || isNaN(seconds) || seconds <= 0)
            return "0:00"
        var mins = Math.floor(seconds / 60)
        var secs = Math.floor(seconds % 60)
        return mins + ":" + (secs < 10 ? "0" : "") + secs
    }

    function seekTo(seconds) {
        if (root.player && root.player.canSeek && root.player.positionSupported && isFinite(seconds) && seconds >= 0)
            root.player.position = seconds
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
                widgetHeight: root.oneByThreeHeight
            }

            PropertyChanges {
                target: contentLoader
                sourceComponent: oneByThreeContent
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
            radius: root.cardRadius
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
                radius: root.cardRadius
            }

            Rectangle {
                anchors.fill: parent
                radius: root.cardRadius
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
            radius: root.cardRadius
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
                cornerRadius: root.cardRadius
                canvasX: root.visualCanvasX
                canvasY: root.visualCanvasY
                screenWidth: root.screenWidth
                screenHeight: root.screenHeight
                visualScale: root.effectiveScale
            }

            Rectangle {
                anchors.fill: parent
                radius: root.cardRadius
                color: Theming.withAlpha("#ffffff", 0.12)
            }
        }
    }

    // 1x1 compact art tile
    Component {
        id: oneByOneContent

        // Supersampled ClippingRectangle (Images pattern): the clip FBO renders at
        // holder-expanded size, so art and controls stay crisp under wrapper scale.
        // Inner absolutes are in holder coordinates, hence xrenderScale throughout.
        MatusSupersampled {
            anchors.fill: parent
            renderScale: root.renderScale

            // Single clip: plain Image + fallback inside the ClippingRectangle (no nested MatusMaskedImage FBO)
            ClippingRectangle {
                anchors.fill: parent
                radius: root.cornerRadius * root.renderScale
                color: root.artPlaceholderBgFull

                // Full-bleed album art thumbnail
                Image {
                    id: oneByOneArt

                    anchors.fill: parent
                    source: root.artUrl
                    sourceSize: Qt.size(Math.ceil(Math.max(1, width)), Math.ceil(Math.max(1, height)))
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    smooth: true
                    mipmap: true
                    visible: status === Image.Ready
                }

                MatusIcon {
                    anchors.centerIn: parent
                    text: root.preview || root.hasPlayer ? "music_note" : "music_off"
                    font.pixelSize: Math.round(root.cardHeight * 0.35 * root.renderScale)
                    fill: 1
                    color: root.preview ? Theming.secondaryContainerOn : Theming.withAlpha(root.onSurface, 0.40)
                    visible: oneByOneArt.status !== Image.Ready && (root.preview || root.hasPlayer)
                }

                // Bottom gradient scrim for control contrast
                Rectangle {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    height: 54 * root.renderScale
                    visible: oneByOneArt.status === Image.Ready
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

                // Overlay transport controls (shared seek + playback buttons)
                RowLayout {
                    anchors.bottom: parent.bottom
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottomMargin: 8 * root.renderScale
                    spacing: 6 * root.renderScale
                    visible: root.preview || root.hasPlayer

                    MediaSeekButton {
                        usePrimaryContainer: root.isBlur || root.isGlass
                        player: root.player
                        direction: "previous"
                        cookie: false
                        buttonSize: 30 * root.renderScale
                        iconSize: 16 * root.renderScale
                    }

                    MediaPlaybackCircleButton {
                        player: root.player
                        buttonSize: 36 * root.renderScale
                        iconSize: 19 * root.renderScale
                    }

                    MediaSeekButton {
                        usePrimaryContainer: root.isBlur || root.isGlass
                        player: root.player
                        direction: "next"
                        cookie: false
                        buttonSize: 30 * root.renderScale
                        iconSize: 16 * root.renderScale
                    }
                }

                // Empty state (no player)
                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 4 * root.renderScale
                    visible: !root.preview && !root.hasPlayer

                    MatusIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: "music_off"
                        font.pixelSize: 28 * root.renderScale
                        color: Theming.withAlpha(root.onSurface, 0.45)
                    }

                    MatusText {
                        Layout.alignment: Qt.AlignHCenter
                        text: "No Media"
                        size: Theming.fontSizeSmaller * root.renderScale
                        color: Theming.withAlpha(root.onSurface, 0.50)
                    }
                }
            }
        }
    }

    // --- 1x2 Horizontal Media Card Mode ---
    Component {
        id: oneByTwoContent

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            anchors.topMargin: 9
            anchors.bottomMargin: 11
            spacing: 0

            MatusText {
                Layout.fillWidth: true
                text: root.trackTitle
                size: 15
                weight: MatusText.Weight.Bold
                color: root.onSurface
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }

            MatusText {
                Layout.fillWidth: true
                Layout.topMargin: 2
                text: root.trackArtist
                size: 12
                color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
            }

            // Cookie skips flanking the wide pill play/pause button
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 6
                spacing: 12

                MediaSeekButton {
                    usePrimaryContainer: root.isBlur || root.isGlass
                    player: root.player
                    direction: "previous"
                    buttonSize: 32
                    iconSize: 15
                }

                MediaPlaybackButton {
                    Layout.preferredWidth: 84
                    buttonHeight: 32
                    iconSize: 16
                    player: root.player
                }

                MediaSeekButton {
                    usePrimaryContainer: root.isBlur || root.isGlass
                    player: root.player
                    direction: "next"
                    buttonSize: 32
                    iconSize: 15
                }
            }

            MatusText {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 5
                text: root.formatTime(root.trackPos) + " / " + root.formatTime(root.trackLen)
                size: 12
                color: Theming.withAlpha(root.onSurface, 0.85)
            }

            Item {
                Layout.fillHeight: true
            }

            MediaSquiggleSlider {
                Layout.fillWidth: true
                Layout.preferredHeight: 13
                Layout.topMargin: 6
                Layout.leftMargin: 34
                Layout.rightMargin: 34
                thumbSize: 12
                pixelScale: root.renderScale
                waveColor: Theming.withAlpha(root.onSurface, 0.38)
                trackColor: Theming.withAlpha(root.onSurface, 0.95)
                thumbColor: root.onSurface
                isPlaying: root.isPlaying
                position: root.trackPos
                duration: root.trackLen
                canSeek: root.player ? root.player.canSeek && root.player.positionSupported : false
                onSeekRequested: position => root.seekTo(position)
            }
        }
    }

    // --- 2x2 Square Card Mode ---
    Component {
        id: twoByTwoContent

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            anchors.topMargin: 16
            anchors.bottomMargin: 14
            spacing: 0

            // Stadium-shaped hero album art
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: 118
                Layout.leftMargin: 12
                Layout.rightMargin: 12

                MatusSupersampled {
                    anchors.fill: parent
                    renderScale: root.renderScale

                    MatusMaskedImage {
                        id: twoByTwoArt

                        anchors.fill: parent
                        radius: Math.min(width, height) / 2
                        color: root.artPlaceholderBg
                        source: root.artUrl
                        sourceSize: Qt.size(Math.ceil(Math.max(1, width)), Math.ceil(Math.max(1, height)))
                        fallbackIcon: root.preview || root.hasPlayer ? "music_note" : "music_off"
                        fallbackIconColor: root.artPlaceholderIcon
                        fallbackIconSize: 40 * root.renderScale

                        // Bottom scrim for overlay text contrast (real art only)
                        Rectangle {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 56 * root.renderScale
                            visible: !root.preview && root.hasPlayer && twoByTwoArt.status === Image.Ready
                            gradient: Gradient {
                                orientation: Gradient.Vertical

                                GradientStop {
                                    position: 0.0
                                    color: "transparent"
                                }

                                GradientStop {
                                    position: 1.0
                                    color: Theming.withAlpha("#000000", 0.45)
                                }
                            }
                        }

                        // Title and artist overlaid on the artwork, centered;
                        // only with a loaded cover (or preview placeholder)
                        ColumnLayout {
                            width: parent.width - 36 * root.renderScale
                            anchors.horizontalCenter: parent.horizontalCenter
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 12 * root.renderScale
                            spacing: 1 * root.renderScale
                            visible: root.preview || (root.hasPlayer && twoByTwoArt.status === Image.Ready)

                            MatusText {
                                Layout.fillWidth: true
                                text: root.trackTitle
                                size: Theming.fontSizeNormal * root.renderScale
                                weight: MatusText.Weight.Bold
                                color: Theming.primary
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: root.trackArtist
                                size: Theming.fontSizeSmaller * root.renderScale
                                color: Theming.withAlpha(Theming.primary, 0.8)
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                            }
                        }
                    }
                }
            }

            // Circle skips flanking the cookie play/pause button
            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 14
                spacing: 16

                MediaSeekButton {
                    usePrimaryContainer: root.isBlur || root.isGlass
                    player: root.player
                    direction: "previous"
                    cookie: false
                    buttonSize: 42
                    iconSize: 19
                }

                MediaPlaybackCircleButton {
                    player: root.player
                    buttonSize: 52
                    iconSize: 24
                }

                MediaSeekButton {
                    usePrimaryContainer: root.isBlur || root.isGlass
                    player: root.player
                    direction: "next"
                    cookie: false
                    buttonSize: 42
                    iconSize: 19
                }
            }

            Item {
                Layout.fillHeight: true
            }

            MediaSquiggleSlider {
                Layout.fillWidth: true
                Layout.leftMargin: 6
                Layout.rightMargin: 6
                Layout.topMargin: 10
                pixelScale: root.renderScale
                waveColor: Theming.withAlpha(root.onSurface, 0.38)
                trackColor: Theming.withAlpha(root.onSurface, 0.95)
                thumbColor: root.onSurface
                isPlaying: root.isPlaying
                position: root.trackPos
                duration: root.trackLen
                canSeek: root.player ? root.player.canSeek && root.player.positionSupported : false
                onSeekRequested: position => root.seekTo(position)
            }

            MatusText {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 5
                text: root.formatTime(root.trackPos) + " / " + root.formatTime(root.trackLen)
                size: Theming.fontSizeSmall
                color: Theming.withAlpha(root.onSurface, 0.85)
            }
        }
    }

    // --- 1x3 Wide Pill Card Mode ---
    Component {
        id: oneByThreeContent

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 14
            spacing: 14

            // Circular album art
            Item {
                Layout.preferredWidth: 54
                Layout.preferredHeight: 54
                Layout.alignment: Qt.AlignVCenter

                MatusSupersampled {
                    anchors.fill: parent
                    renderScale: root.renderScale

                    MatusMaskedImage {
                        anchors.fill: parent
                        radius: Math.min(width, height) / 2
                        color: root.artPlaceholderBg
                        source: root.artUrl
                        sourceSize: Qt.size(Math.ceil(Math.max(1, width)), Math.ceil(Math.max(1, height)))
                        fallbackIcon: root.preview || root.hasPlayer ? "music_note" : "music_off"
                        fallbackIconColor: root.artPlaceholderIcon
                        fallbackIconSize: 22 * root.renderScale
                    }
                }
            }

            // Track metadata
            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 1

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackTitle
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.DemiBold
                    color: root.onSurface
                    elide: Text.ElideRight
                }

                MatusText {
                    Layout.fillWidth: true
                    text: root.trackArtist
                    size: Theming.fontSizeSmaller
                    color: Theming.withAlpha(root.onSurface, root.dimOpacity)
                    elide: Text.ElideRight
                }
            }

            // Tertiary pill with flat skips; the cookie play button
            // overlaps the pill center, larger than the pill itself.
            Rectangle {
                Layout.preferredWidth: 118
                Layout.preferredHeight: 34
                Layout.alignment: Qt.AlignVCenter
                radius: height / 2
                color: (root.isBlur || root.isGlass) ? Theming.primaryContainer : Theming.tertiaryContainer

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 8
                    anchors.rightMargin: 8
                    spacing: 6

                    MediaSeekButton {
                        usePrimaryContainer: root.isBlur || root.isGlass
                        player: root.player
                        direction: "previous"
                        cookie: false
                        bare: true
                        buttonSize: 30
                        iconSize: 16
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    MediaSeekButton {
                        usePrimaryContainer: root.isBlur || root.isGlass
                        player: root.player
                        direction: "next"
                        cookie: false
                        bare: true
                        buttonSize: 30
                        iconSize: 16
                    }
                }

                MediaPlaybackCircleButton {
                    anchors.centerIn: parent
                    player: root.player
                    buttonSize: 44
                    iconSize: 21
                    z: 2
                }
            }
        }
    }
}
