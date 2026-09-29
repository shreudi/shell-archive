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
    // Emphasis scale: active is full size (1.0), upcoming is slightly smaller (~0.90),
    // and passed lines scale down moderately (~0.72-0.85)
    readonly property real textScale: {
        if (!emphasize || reach === 0)
            return 1.0;
        if (isPassed) {
            if (reach === 1)
                return 0.85;
            if (reach === 2)
                return 0.78;
            return 0.72;
        }
        if (reach === 1)
            return 0.90;
        if (reach === 2)
            return 0.85;
        return 0.82;
    }
    readonly property int wordRevision: highlighted ? service.wordRevision : -1
    readonly property bool sweep: smoothHighlight
    readonly property bool animateWords: current && timedWords && sweep && service.playing && visible && inViewport
    readonly property int alignment: part.side === 0 ? Text.AlignHCenter : part.side < 0 ? Text.AlignLeft : Text.AlignRight
    readonly property real fontPixelSize: part.background ? Math.round(leadFontSize * Theming.fontSizeLarge / Theming.fontSizeHuge) : Math.round(leadFontSize)
    readonly property color unsungColor: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
    readonly property real blurAmount: {
        if (!synced || !following || !inViewport || distance === 0)
            return 0.0;
        if (isPassed)
            return Math.min(0.6, 0.25 + distance * 0.1);
        if (distance === 2)
            return 0.2;
        if (distance >= 3)
            return 0.45;
        return 0.0;
    }
    readonly property real targetOpacity: {
        if (!emphasize || reach === 0)
            return 1.0;
        if (isPassed) {
            if (reach === 1)
                return 0.40;
            if (reach === 2)
                return 0.22;
            if (reach === 3)
                return 0.10;
            return 0;
        }
        if (reach === 1)
            return 0.60;
        if (reach === 2)
            return 0.38;
        if (reach === 3)
            return 0.20;
        return 0;
    }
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

    implicitHeight: Math.ceil(line.implicitHeight * textScale) + Theming.spacingSm
    opacity: root.part.background ? targetOpacity * 0.85 : targetOpacity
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
        weight: root.synced && !root.part.background ? (root.highlighted ? MatusText.Weight.Bold : (root.isPassed ? MatusText.Weight.Medium : MatusText.Weight.DemiBold)) : MatusText.Weight.Medium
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
