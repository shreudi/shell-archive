pragma ComponentBehavior: Bound

import "LyricsLayout.js" as LyricsModel
import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Components.Visual

// One transcript item (a lyric group, an instrumental break, or a plain
// unsynced line). Each vocal part is wrapped into rows with per-word pixel
// segments (LyricsModel.js) and rendered as coverage text + ShaderEffectSource +
// ShaderEffect (lyrics_fill.frag.qsb) sweeping a fill edge across the actual
// glyphs on the playback clock.
Item {
    id: root

    // --- Public API ---
    required property var item
    required property int index
    required property var controller
    required property var leadMetrics
    required property var backgroundMetrics
    property real clock: -1
    property bool promoted: false
    property int centreItem: -1
    property bool synced: true
    property bool following: true
    property bool playing: false
    property bool sweep: true
    property bool animationsEnabled: true
    property real leadFontSize: Math.max(Theming.fontSizeLarger, Math.min(Theming.fontSizeHuge, Math.round(18 * Theming.fontMultiplier)))
    property real breakSize: Theming.iconSize
    property string textAlignment: "center"

    // --- Local State ---
    property real shift: 0
    // A line that playback moves on from keeps its highlight a moment before it dims.
    property bool lingering: false
    // A line left by a seek turns inactive at once and stays unsung until the dimming hides its real fill.
    property bool holding: false

    readonly property bool isBreak: item.kind === "break"
    readonly property int moveDuration: Math.round((item.move ?? LyricsModel.metrics.moveMin) * 1000)
    readonly property bool isPlain: item.kind === "plain"
    readonly property bool lit: promoted || lingering
    readonly property real shownClock: holding ? -1 : clock
    readonly property real breakProgress: isBreak ? Math.max(0, Math.min(1, (shownClock - item.t) / Math.max(0.001, item.e - item.t))) : 0
    readonly property color restingColor: Theming.withAlpha(Theming.surfaceVariantOn, synced && following ? LyricsModel.metrics.lineInactiveAlpha : 1)
    readonly property bool shrunk: synced && following && !isPlain && !promoted
    readonly property int weight: !synced || item.group?.parts[0]?.background ? MatusText.Weight.Medium : MatusText.Weight.Bold
    readonly property real fontPixelSize: Math.round(leadFontSize)
    readonly property int distance: synced && following && centreItem >= 0 ? Math.abs(index - centreItem) : 0
    readonly property real targetBlur: {
        if (distance <= 0)
            return 0.0
        switch (distance) {
        case 1:
            return 0.05
        case 2:
            return 0.55
        default:
            return 0.9
        }
    }
    property real blurAmount: targetBlur
    property var layouts: []

    signal activated

    function relayout() {
        if (item.kind !== "line" || width <= 0 || !leadMetrics || !backgroundMetrics) {
            layouts = []
            return
        }
        layouts = LyricsModel.partLayouts(item.group.parts, width, leadMetrics, backgroundMetrics, Theming.spacingXs)
    }

    // The push starts from where the line was, so the view can snap and the lines catch up.
    function push(delta, delay) {
        pushMotion.stop()
        shift += delta
        pushPause.duration = delay
        pushMotion.start()
    }

    function settle() {
        pushMotion.stop()
        shift = 0
    }

    implicitHeight: isPlain ? plainLoader.height + Theming.spacingSm * 2 : LyricsModel.rowHeight(item, layouts, breakSize, Theming.spacingSm, Theming.spacingXs)

    height: implicitHeight
    Accessible.role: Accessible.StaticText
    Accessible.name: isBreak ? "Track has no lyrics because it is instrumental" : isPlain ? item.text : item.group.x

    onWidthChanged: relayout()

    onItemChanged: relayout()

    onLeadMetricsChanged: relayout()

    onBackgroundMetricsChanged: relayout()

    onPromotedChanged: {
        lingerTimer.stop()
        fadeTimer.stop()
        lingering = !promoted && !controller.jumping
        holding = !promoted && controller.jumping
        if (holding) {
            fadeTimer.start()
        } else if (lingering) {
            lingerTimer.start()
        }
    }

    Component.onCompleted: relayout()

    ListView.onPooled: settle()

    ListView.onReused: {
        settle()
        lingerTimer.stop()
        fadeTimer.stop()
        lingering = false
        holding = false
    }

    Behavior on blurAmount {
        enabled: root.animationsEnabled && !root.holding

        NumberAnimation {
            duration: root.moveDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: LyricsModel.metrics.trackCurve
        }
    }

    Timer {
        id: lingerTimer

        interval: LyricsModel.metrics.lineLinger
        onTriggered: {
            root.lingering = false
            fadeTimer.start()
        }
    }

    Timer {
        id: fadeTimer

        interval: root.moveDuration
        onTriggered: {
            root.holding = false
        }
    }

    SequentialAnimation {
        id: pushMotion

        PauseAnimation {
            id: pushPause
        }

        NumberAnimation {
            target: root
            property: "shift"
            to: 0
            duration: root.moveDuration
            easing.type: Easing.BezierSpline
            easing.bezierCurve: LyricsModel.metrics.trackCurve
        }
    }

    Item {
        id: face

        width: root.width
        height: root.height
        transform: Translate {
            y: root.shift
        }

        layer.enabled: root.blurAmount > 0.001
        layer.smooth: true
        layer.effect: MultiEffect {
            blurEnabled: true
            blurMax: 4
            blur: root.blurAmount
        }

        Repeater {
            model: root.layouts

            LyricsPart {
                required property var modelData

                y: Theming.spacingSm + modelData.y
                width: face.width
                layout: modelData
            }
        }

        // break indicator
        Loader {
            id: breakLoader

            y: Theming.spacingSm
            width: parent.width
            height: root.breakSize
            active: root.isBreak
            scale: root.shrunk ? LyricsModel.metrics.lineInactiveScale : 1
            transformOrigin: {
                if (root.textAlignment === "left")
                    return Item.Left
                if (root.textAlignment === "right")
                    return Item.Right
                return Item.Center
            }
            sourceComponent: Item {
                anchors.fill: parent

                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    x: {
                        if (root.textAlignment === "left")
                            return 0
                        if (root.textAlignment === "right")
                            return Math.max(0, parent.width - width)
                        return Math.round((parent.width - width) / 2)
                    }
                    spacing: Math.round(10 * Theming.spacingMultiplier)

                    Repeater {
                        model: 3

                        Rectangle {
                            required property int index

                            readonly property real step: 1.0 / 3.0
                            readonly property real stepStart: index * step
                            readonly property real dotProgress: root.lit ? Math.max(0, Math.min(1, (root.breakProgress - stepStart) / step)) : 0
                            readonly property bool dotDone: dotProgress >= 1.0
                            readonly property bool dotActive: dotProgress > 0 && !dotDone

                            width: Math.round(7 * Theming.paddingMultiplier)
                            height: width
                            radius: width / 2
                            color: dotDone ? Theming.primary : (dotActive ? Theming.withAlpha(Theming.primary, 0.35 + 0.65 * dotProgress) : root.restingColor)
                            scale: dotActive ? 1.25 : 1.0

                            Behavior on color {
                                enabled: root.animationsEnabled

                                ColorAnimation {
                                    duration: root.moveDuration
                                }
                            }

                            Behavior on scale {
                                enabled: root.animationsEnabled

                                NumberAnimation {
                                    duration: MatusMotion.durationShort4
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: MatusMotion.curveStandardDecel
                                }
                            }
                        }
                    }
                }
            }

            Behavior on scale {
                enabled: root.animationsEnabled

                NumberAnimation {
                    duration: root.moveDuration
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: LyricsModel.metrics.trackCurve
                }
            }
        }

        Loader {
            id: plainLoader

            y: Theming.spacingSm
            width: parent.width
            height: plainLoader.item?.implicitHeight ?? 0
            active: root.isPlain

            sourceComponent: MatusText {
                width: parent.width
                text: root.item.text || " "
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                size: Theming.fontSizeLarge
                weight: MatusText.Weight.Medium
                horizontalAlignment: {
                    if (root.textAlignment === "left")
                        return Text.AlignLeft
                    if (root.textAlignment === "right")
                        return Text.AlignRight
                    return Text.AlignHCenter
                }
                wrapMode: Text.WrapAtWordBoundaryOrAnywhere
                Accessible.ignored: true
            }
        }

        MouseArea {
            anchors.fill: parent
            enabled: !root.isPlain && root.controller.canSeekLines
            cursorShape: Qt.PointingHandCursor
            onClicked: root.activated()
        }
    }

    // Per-singer accent: distinct voices cycle the matugen accents, a single
    // lead voice takes the primary, choruses the tertiary
    component LyricsPart: Item {
        id: lyricsPart

        required property var layout

        readonly property var part: layout.part
        readonly property bool timed: (part.w && part.w.length > 0) || layout.rows.some(r => r.segments && r.segments.length > 0)
        readonly property bool rtl: LyricsModel.isRtl(part.x)
        readonly property int alignment: {
            if (root.textAlignment === "left")
                return Text.AlignLeft
            if (root.textAlignment === "right")
                return Text.AlignRight
            return part.side === 0 ? Text.AlignHCenter : (part.side < 0) !== rtl ? Text.AlignLeft : Text.AlignRight
        }
        readonly property bool sung: root.shownClock >= part.t
        // A background part can still be sung after its line left the centre.
        readonly property bool lit: root.lit || (sung && root.shownClock < part.e)
        readonly property color accent: {
            if (part.chorus)
                return Theming.tertiary
            if (part.side !== 0) {
                const accents = [Theming.primary, Theming.secondary, Theming.tertiary]
                return accents[part.voiceIndex % accents.length]
            }
            return Theming.primary
        }
        // While browsing every line rests in the same colour, so the playing one reads by its fill alone.
        readonly property color restColor: lit && root.following ? Theming.withAlpha(accent, LyricsModel.metrics.sweepRestAlpha) : root.restingColor
        readonly property color fillColor: lit ? accent : root.restingColor
        readonly property real partFontSize: part.background ? Math.round(root.leadFontSize * Theming.fontSizeLarge / Theming.fontSizeHuge) : root.fontPixelSize
        readonly property int partWeight: part.background ? MatusText.Weight.Medium : root.weight

        height: layout.rows.length * layout.rowHeight
        // A background part still being sung keeps its size while the rest of its line shrinks.
        scale: root.shrunk && !(part.background && root.clock >= part.t && root.clock < part.e) ? LyricsModel.metrics.lineInactiveScale : 1
        transformOrigin: {
            if (root.textAlignment === "left")
                return Item.Left
            if (root.textAlignment === "right")
                return Item.Right
            return Item.Center
        }
        LayoutMirroring.enabled: false
        LayoutMirroring.childrenInherit: true

        Behavior on scale {
            enabled: root.animationsEnabled

            NumberAnimation {
                duration: root.moveDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: LyricsModel.metrics.trackCurve
            }
        }

        Repeater {
            model: lyricsPart.layout.rows

            Item {
                id: row

                required property var modelData
                required property int index

                // The edge sweeps each cue over its own time with a soft lead ahead of it, wide enough
                // to glide through a short syllable instead of flicking across it. Line timed parts
                // have no cues, so the whole line changes colour when it starts.
                readonly property real lead: root.sweep ? lyricsPart.layout.rowHeight * LyricsModel.metrics.sweepLead : 0
                readonly property real edge: {
                    if (!lyricsPart.timed || width <= 0)
                        return 0
                    const value = root.sweep ? LyricsModel.smoothEdge(modelData.segments, root.shownClock, lead, LyricsModel.metrics.sweepWindow) : LyricsModel.fillEdge(modelData.segments, root.shownClock, false, 0)
                    return Math.min(1, value / width)
                }
                readonly property real feather: width > 0 ? lead / width : 0
                readonly property color restColor: !lyricsPart.timed && lyricsPart.sung ? lyricsPart.fillColor : lyricsPart.restColor

                readonly property real centerX: Math.max(0, (lyricsPart.width - width) / 2)
                readonly property real shiftAmount: Math.round(centerX * LyricsModel.metrics.vocalShiftShare)

                x: {
                    if (root.textAlignment === "left")
                        return 0
                    if (root.textAlignment === "right")
                        return Math.max(0, lyricsPart.width - width)
                    return Math.round(lyricsPart.alignment === Text.AlignHCenter ? centerX : lyricsPart.alignment === Text.AlignLeft ? centerX - shiftAmount : centerX + shiftAmount)
                }
                y: index * lyricsPart.layout.rowHeight
                width: modelData.width
                height: lyricsPart.layout.rowHeight

                // Uses MatusText directly with QtRendering and variable axes —
                // renders the exact same Google Sans Flex font as before.
                MatusText {
                    id: glyphs

                    width: row.width
                    height: row.height
                    text: row.modelData.text
                    size: lyricsPart.partFontSize
                    weight: lyricsPart.partWeight
                    renderType: Text.QtRendering
                    lineHeight: 1.25
                    verticalAlignment: Text.AlignVCenter
                    color: Theming.surfaceOn
                    wrapMode: Text.NoWrap
                    Accessible.ignored: true
                }

                ShaderEffectSource {
                    id: glyphSource

                    sourceItem: glyphs
                    hideSource: true
                    smooth: true
                }

                ShaderEffect {
                    property var source: glyphSource
                    property color restColor: row.restColor
                    property color fillColor: lyricsPart.fillColor
                    property real edge: row.edge
                    property real feather: row.feather
                    property real rtl: lyricsPart.rtl ? 1 : 0

                    anchors.fill: parent
                    blending: true
                    fragmentShader: Qt.resolvedUrl("../../../../../Shaders/qsb/lyrics_fill.frag.qsb")

                    Behavior on restColor {
                        enabled: root.animationsEnabled

                        ColorAnimation {
                            duration: root.moveDuration
                        }
                    }

                    Behavior on fillColor {
                        enabled: root.animationsEnabled

                        ColorAnimation {
                            duration: root.moveDuration
                        }
                    }
                }
            }
        }
    }
}
