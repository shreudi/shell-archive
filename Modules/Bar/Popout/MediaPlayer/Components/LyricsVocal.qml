pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// One vocal part (line) of a lyric group, ported from DMS's LyricsVocal.
// Word-by-word karaoke: a base styled-text layer colors sung words instantly,
// while an identical overlay layer crossfades the active word from unsung to
// accent color via a NumberAnimation over the word's remaining duration.
// No shaders, no per-word Items — just two Text elements with per-word
// <font color> HTML. Both layers must keep identical font metrics or the
// words won't line up.
Item {
    id: root

    // --- Public API ---
    required property var service
    required property var part
    required property color accent
    property bool synced: true
    property bool following: true
    property int distance: 0
    property bool isPassed: false
    property bool smoothHighlight: true
    property bool inViewport: false
    property real leadFontSize: Theming.fontSizeLarger

    // --- Local State ---
    readonly property bool current: synced && service.sampleTime >= part.t && service.sampleTime < part.e
    readonly property bool highlighted: synced && service.sampleTime >= part.t && (current || distance === 0)
    readonly property bool timedWords: synced && part.w.length > 0
    readonly property bool emphasize: synced && following
    readonly property bool lead: current || (distance === 0 && !part.background)
    readonly property int reach: lead ? 0 : Math.max(1, distance)
    // Emphasis falloff by distance from the active line: scale + opacity steps
    readonly property real textScale: reach === 0 || !emphasize ? 1 : reach === 1 ? (Theming.fontSizeNormal + Theming.fontSizeLarge) / (Theming.fontSizeHuge * 2) : Theming.fontSizeSmall / Theming.fontSizeHuge
    readonly property int wordRevision: highlighted ? service.wordRevision : -1
    readonly property bool sweep: smoothHighlight
    readonly property bool animateWords: current && timedWords && sweep && service.playing && visible && inViewport
    readonly property int alignment: part.side === 0 ? Text.AlignHCenter : part.side < 0 ? Text.AlignLeft : Text.AlignRight
    readonly property real fontPixelSize: part.background || !emphasize ? Math.round(leadFontSize * Theming.fontSizeLarge / Theming.fontSizeHuge) : Math.round(leadFontSize)
    readonly property color unsungColor: Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityDisabled)
    readonly property real blurAmount: (synced && following && inViewport && isPassed && distance > 0) ? Math.min(0.6, 0.4 + distance * 0.05) : 0.0
    property real wordStart: -1
    property real wordProgress: 1

    function escapeHtml(text) {
        return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    }

    // Per-word colored HTML; activeOnly renders everything transparent except
    // the active word (for the overlay sweep layer)
    function highlightedText(activeOnly) {
        return part.w.map(word => {
            const active = highlighted && word.t === wordStart;
            const text = escapeHtml(word.x).replace(/\n/g, "<br>");
            if (activeOnly)
                return active ? text : '<font color="transparent">' + text + '</font>';
            const sung = highlighted && word.t < wordStart;
            const color = sung || (active && !sweep) ? accent : active ? "transparent" : unsungColor;
            return '<font color="' + color + '">' + text + '</font>';
        }).join("");
    }

    function updateWordProgress() {
        wordMotion.stop();
        if (!highlighted || !timedWords) {
            wordStart = -1;
            wordProgress = 1;
            return;
        }
        const at = service.currentTime();
        const timing = service.wordTiming(part, at);
        wordStart = timing.t;
        wordProgress = sweep && timing.e > timing.t ? Math.max(0, Math.min(1, (at - timing.t) / (timing.e - timing.t))) : 1;
        if (!animateWords || service.rate <= 0 || timing.e <= at || wordProgress >= 1)
            return;
        wordMotion.from = wordProgress;
        wordMotion.duration = Math.ceil(Math.min(2147483647, (timing.e - at) * 1000 / service.rate));
        wordMotion.start();
    }

    implicitHeight: Math.ceil(line.implicitHeight * textScale) + Theming.spacing
    opacity: reach === 0 || !emphasize ? 1 : reach === 1 ? (isPassed ? 0.45 : 0.6) : reach === 2 ? (isPassed ? 0.25 : 0.35) : 0
    onWordRevisionChanged: updateWordProgress()
    onAnimateWordsChanged: updateWordProgress()
    onSweepChanged: updateWordProgress()

    Behavior on opacity {
        enabled: root.synced

        NumberAnimation {
            duration: MatusMotion.durationFastEffects
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveFastEffects
        }
    }

    NumberAnimation {
        id: wordMotion

        target: root
        property: "wordProgress"
        to: 1
    }

    MatusText {
        id: line

        width: parent.width
        anchors.centerIn: parent
        text: root.timedWords ? root.highlightedText(false) : root.part.x || "\u00A0"
        textFormat: root.timedWords ? Text.StyledText : Text.PlainText
        Accessible.name: root.part.x
        Accessible.description: root.part.voiceName || ""
        renderType: Text.QtRendering // qt rendering because it's scaled and animated
        lineHeight: 1.25
        wrapMode: Text.WrapAtWordBoundaryOrAnywhere
        horizontalAlignment: root.alignment
        transformOrigin: root.alignment === Text.AlignLeft ? Item.Left : root.alignment === Text.AlignRight ? Item.Right : Item.Center
        size: root.fontPixelSize
        weight: root.synced && !root.part.background ? MatusText.Weight.Bold : MatusText.Weight.Medium
        color: root.highlighted ? root.accent : root.unsungColor
        scale: root.textScale
        layer.enabled: root.blurAmount > 0
        layer.effect: MultiEffect {
            blurEnabled: true
            blur: root.blurAmount
            blurMax: 16
        }

        Behavior on color {
            enabled: root.sweep

            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        Behavior on scale {
            enabled: root.synced

            NumberAnimation {
                duration: MatusMotion.durationDefaultSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveDefaultSpatial
            }
        }

        // Karaoke sweep overlay: only the active word, tinted from unsung to
        // accent by wordProgress
        MatusText {
            anchors.fill: parent
            visible: root.highlighted && root.timedWords && root.sweep
            text: root.timedWords ? root.highlightedText(true) : ""
            textFormat: Text.StyledText
            Accessible.ignored: true
            renderType: Text.QtRendering
            lineHeight: parent.lineHeight
            horizontalAlignment: parent.horizontalAlignment
            wrapMode: parent.wrapMode
            size: parent.size
            weight: parent.weight
            color: Qt.tint(root.unsungColor, Theming.withAlpha(root.accent, root.wordProgress))
        }
    }
}
