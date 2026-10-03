pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Bar.Components

MatusBarPillWidget {
    id: root

    // --- Public API ---
    readonly property var player: MatusMprisService.activePlayer
    readonly property bool hasPlayer: root.player !== null
    readonly property bool hasTrack: root.hasPlayer && (root.player.trackTitle || root.player.trackArtist)
    readonly property bool isPlaying: root.hasPlayer && root.player.isPlaying
    readonly property string ringStyle: MatusConfig.bar.widgets.mediaPlayer?.ringStyle ?? "outline"

    // --- Local State ---
    readonly property real progress: {
        if (!root.hasPlayer || !root.isPlaying && !root.hasTrack)
            return 0;
        const len = (root.player.lengthSupported && root.player.length > 0) ? root.player.length : MatusMprisService.activePlayerStableLength;
        if (len > 0 && root.player.positionSupported)
            return Math.max(0, Math.min(1, root.player.position / len));
        return root.isPlaying ? 1.0 : 0;
    }
    readonly property real degree: Math.max(0, Math.min(360, root.progress * 360))
    property real sweep: 0
    property bool hoverActive: false

    readonly property string iconName: root.isPlaying ? "music_note" : (root.hasTrack ? "play_arrow" : "music_off")
    readonly property color accent: root.hasTrack || root.isPlaying ? Theming.primary : Theming.withAlpha(Theming.primary, 0.4)
    readonly property color iconColor: root.hasTrack || root.isPlaying ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)

    // --- Functions ---
    // Reset to zero with Behavior disabled, then animate to target degree.
    function replayReveal() {
        sweepBehavior.enabled = false;
        sweep = 0;
        sweepBehavior.enabled = true;
        sweep = degree;
    }

    // Breathing room & interaction
    padH: Math.round(6 * Theming.paddingMultiplier)
    spacing: Theming.spacingSm
    onClicked: MatusOverlays.toggleMediaPlayer(root)
    onDegreeChanged: sweep = degree

    Component.onCompleted: replayReveal()

    Connections {
        function onHoveredChanged() {
            if (root.hovered) {
                replayTimer.restart();
            } else {
                replayTimer.stop();
                root.hoverActive = false;
            }
        }

        target: root
    }

    Timer {
        id: replayTimer

        interval: 0
        onTriggered: {
            root.hoverActive = true;
            root.replayReveal();
        }
    }

    Behavior on sweep {
        id: sweepBehavior

        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    Loader {
        Layout.alignment: Qt.AlignVCenter
        sourceComponent: root.ringStyle === "material" ? materialComp : (root.ringStyle === "filled" ? filledComp : outlineComp)
    }

    // Plain Text (not StyledText): rich/styled text captures hover events and breaks the pill hover.
    MatusText {
        Layout.alignment: Qt.AlignVCenter
        size: Theming.fontSizeSmall
        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
        text: "No media playing"
        visible: !root.hasTrack
    }

    // Single-line title/artist only for the ring modes — the material mode
    // stacks them inside MaterialMedia instead.
    MatusSwapText {
        Layout.alignment: Qt.AlignVCenter
        Layout.maximumWidth: Math.round(110 * Theming.paddingMultiplier)
        size: Theming.fontSizeSmall
        color: Theming.surfaceOn
        elide: Text.ElideRight
        text: root.hasTrack ? (root.player.trackTitle || "") : ""
        visible: root.hasTrack && root.player.trackTitle && root.ringStyle !== "material"
    }

    MatusText {
        Layout.alignment: Qt.AlignVCenter
        size: Theming.fontSizeSmall
        weight: MatusText.Weight.Bold
        color: Theming.surfaceOn
        text: "· "
        visible: root.hasTrack && root.player.trackTitle && root.player.trackArtist && root.ringStyle !== "material"
    }

    MatusSwapText {
        Layout.alignment: Qt.AlignVCenter
        Layout.maximumWidth: Math.round(110 * Theming.paddingMultiplier)
        size: Theming.fontSizeSmall
        color: Theming.surfaceOn
        elide: Text.ElideRight
        text: root.hasTrack ? (root.player.trackArtist || "") : ""
        visible: root.hasTrack && root.player.trackArtist && root.ringStyle !== "material"
    }

    Component {
        id: filledComp

        FilledRing {
            sweep: root.sweep
            hovered: root.hoverActive
            iconName: root.iconName
            accent: root.accent
            iconColor: root.iconColor
        }
    }

    Component {
        id: outlineComp

        OutlineRing {
            sweep: root.sweep
            hovered: root.hoverActive
            iconName: root.iconName
            accent: root.accent
            iconColor: root.iconColor
        }
    }

    Component {
        id: materialComp

        MaterialMedia {}
    }

    // Material mode
    component MaterialMedia: RowLayout {
        spacing: Theming.spacingSm
        visible: root.hasTrack

        MatusMaskedImage {
            implicitWidth: Math.round(26 * Theming.paddingMultiplier)
            implicitHeight: Math.round(26 * Theming.paddingMultiplier)
            radius: width / 2
            color: Theming.withAlpha(Theming.primary, Theming.opacityHint)
            source: root.hasPlayer ? root.player.trackArtUrl : ""
            sourceSize: Qt.size(Math.round(52 * Theming.paddingMultiplier), Math.round(52 * Theming.paddingMultiplier))
            fallbackIcon: "music_note"
            fallbackIconColor: Theming.surfaceOn
            fallbackIconSize: Theming.iconSizeSm
            Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
            spacing: 0
            Layout.alignment: Qt.AlignVCenter

            MatusSwapText {
                Layout.maximumWidth: Math.round(110 * Theming.paddingMultiplier)
                size: Theming.fontSizeSmallest
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                elide: Text.ElideRight
                text: root.hasTrack ? (root.player.trackArtist || "") : ""
                visible: root.player.trackArtist !== ""
            }

            MatusSwapText {
                Layout.maximumWidth: Math.round(110 * Theming.paddingMultiplier)
                size: Theming.fontSizeSmallie
                color: Theming.surfaceOn
                elide: Text.ElideRight
                text: root.hasTrack ? (root.player.trackTitle || "") : ""
            }
        }

        MatusIconButton {
            iconName: root.isPlaying ? "pause" : "play_arrow"
            buttonSize: Math.round(28 * Theming.paddingMultiplier)
            iconSize: Theming.iconSizeSm
            restShape: MaterialShape.Shape.Cookie9Sided
            morphShape: MaterialShape.Shape.Cookie9Sided
            customBgColor: Theming.primary
            iconColor: Theming.primaryOn
            customRipple: Theming.withAlpha(Theming.primaryOn, Theming.opacityHint)
            clickable: root.hasPlayer
            Layout.alignment: Qt.AlignVCenter
            onClicked: root.player.togglePlaying()
        }

        MatusIconButton {
            iconName: "skip_next"
            buttonSize: Math.round(28 * Theming.paddingMultiplier)
            iconSize: Theming.iconSizeSm
            restShape: MaterialShape.Shape.Cookie9Sided
            morphShape: MaterialShape.Shape.Cookie9Sided
            customBgColor: Theming.primary
            iconColor: Theming.primaryOn
            customRipple: Theming.withAlpha(Theming.primaryOn, Theming.opacityHint)
            clickable: root.hasPlayer
            onClicked: root.player.next()
            Layout.alignment: Qt.AlignVCenter
        }
    }

    // "Filled" pie-slice ring: a solid wedge fills clockwise from 12 o'clock
    // proportional to `sweep`, over a dim full-circle track.
    component FilledRing: Item {
        id: ring

        // --- Public API ---
        property real sweep: 0
        property bool hovered: false
        property string iconName: ""
        property color accent: Theming.primary
        property color iconColor: Theming.surfaceOn

        // --- Geometry ---
        // Even size — integral center keeps the glyph raster off half-pixel boundaries
        readonly property real ringSize: 2 * Math.round(Theming.iconCircleSize * 0.82 / 2)
        readonly property real lineWidth: Math.max(1, Math.round(2 * Theming.paddingMultiplier))
        readonly property real arcRadius: ringSize / 2 - lineWidth / 2 - 0.5
        readonly property real center: ringSize / 2
        readonly property color fillColor: Theming.withAlpha(ring.accent, 0.3)

        implicitWidth: ringSize
        implicitHeight: ringSize

        // Track: dim full-circle backdrop for the pie to read against.
        Rectangle {
            anchors.fill: parent
            radius: ring.ringSize / 2
            color: Theming.withAlpha(ring.fillColor, 0.15)
        }

        // Active fill: pie wedge swept clockwise from 12 o'clock.
        Shape {
            anchors.fill: parent
            asynchronous: true
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                strokeColor: ring.fillColor
                strokeWidth: ring.lineWidth
                fillColor: ring.fillColor
                capStyle: ShapePath.RoundCap
                startX: ring.center
                startY: ring.center

                PathAngleArc {
                    moveToStart: false
                    centerX: ring.center
                    centerY: ring.center
                    radiusX: ring.arcRadius
                    radiusY: ring.arcRadius
                    startAngle: -90
                    sweepAngle: ring.sweep
                }
                PathLine {
                    x: ring.center
                    y: ring.center
                }
            }
        }

        MatusIcon {
            text: ring.iconName
            fill: ring.hovered || (root.isPlaying && ring.iconName === "music_note") ? 1 : 0
            color: ring.iconColor
            font.pixelSize: Theming.fontSizeLarge
            anchors.centerIn: parent

            Behavior on fill {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }
        }
    }

    // Outline ring : value arc + dimmed track arc, each inset by
    // a gap angle so the round caps never touch at any fill level. Both arcs
    // track the animated sweep so the track recedes as the value springs in.
    component OutlineRing: Item {
        id: outline

        // --- Public API ---
        property real sweep: 0
        property bool hovered: false
        property string iconName: ""
        property color accent: Theming.primary
        property color iconColor: Theming.surfaceOn

        // --- Geometry ---
        // Even size — integral center keeps the glyph raster off half-pixel boundaries (matches matus bar icon widget size)
        readonly property real ringSize: 2 * Math.round(Theming.iconCircleSize * 0.82 / 2)
        readonly property real lineWidth: Math.max(1, Math.round(2 * Theming.paddingMultiplier))
        readonly property real arcRadius: ringSize / 2 - lineWidth / 2 - 0.5
        readonly property real center: ringSize / 2
        readonly property real gapAngle: 10

        implicitWidth: ringSize
        implicitHeight: ringSize

        Shape {
            anchors.fill: parent
            asynchronous: true
            preferredRendererType: Shape.CurveRenderer

            // Value arc, inset by the gap on both ends.
            ShapePath {
                strokeColor: outline.accent
                strokeWidth: outline.lineWidth
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: outline.center
                    centerY: outline.center
                    radiusX: outline.arcRadius
                    radiusY: outline.arcRadius
                    startAngle: -90 + outline.gapAngle
                    sweepAngle: Math.max(0, outline.sweep - outline.gapAngle * 2)
                }
            }

            // Track arc covering the remainder, inset by the gap.
            ShapePath {
                strokeColor: Theming.withAlpha(outline.accent, 0.5)
                strokeWidth: outline.lineWidth
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap

                PathAngleArc {
                    centerX: outline.center
                    centerY: outline.center
                    radiusX: outline.arcRadius
                    radiusY: outline.arcRadius
                    startAngle: -90 + outline.sweep + outline.gapAngle
                    sweepAngle: Math.max(0, 360 - outline.sweep - outline.gapAngle * 2)
                }
            }
        }

        MatusIcon {
            text: outline.iconName
            fill: outline.hovered || (root.isPlaying && outline.iconName === "music_note") ? 1 : 0
            color: outline.iconColor
            font.pixelSize: Theming.fontSizeLarge
            anchors.centerIn: parent

            Behavior on fill {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }
        }
    }
}
