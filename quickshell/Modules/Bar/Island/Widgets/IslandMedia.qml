pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Components

// Media playback widget for the Dynamic Island rest state:
// Shows album art, animated synchronized lyrics (with word-by-word karaoke highlight and multi-voice support)
// or track title, and mini cava visualiser while audio plays.
RowLayout {
    id: root

    // --- Public API ---
    property bool active: false

    // --- Local State ---
    readonly property var activePlayer: MatusMprisService.activePlayer
    readonly property string mediaTitle: activePlayer ? (activePlayer.trackTitle || "Playing") : ""

    readonly property bool lyricsEnabled: MatusConfig.bar.island.mediaLyrics
    readonly property bool hasLyrics: MatusLyricsService.state === "ready" && MatusLyricsService.synced && MatusLyricsService.lines.length > 0
    readonly property bool activeIndexValid: MatusLyricsService.activeIndex >= 0 && MatusLyricsService.activeIndex < MatusLyricsService.lines.length
    readonly property bool lyricActive: lyricsEnabled && !showingTitleFirst && hasLyrics && activeIndexValid

    property bool showingTitleFirst: false

    // --- Lyric Display State ---
    readonly property real maxLyricWidth: Math.round(650 * Theming.paddingMultiplier)
    readonly property string fontKey: measure.font.family + "/" + measure.font.pixelSize + "/" + measure.font.weight
    property real currentLineWidth: Math.round(160 * Theming.paddingMultiplier)
    property string pagedKey: ""
    property string pageKey: ""
    property var pages: []
    property bool snapping: false
    property real shift: 0

    // --- Functions ---
    function showTitleFirst() {
        showingTitleFirst = true
        titleTimer.restart()
        clearLine()
    }

    function flat(value) {
        return (value || "").replace(/\s*\n\s*/g, " ")
    }

    function escapeHtml(text) {
        return (text || "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    }

    function highlightedHtml(words, activeOnly, wordStart, accent, unsung) {
        if (!words || words.length === 0)
            return ""
        return words.map(w => {
            const active = w.t === wordStart
            const text = escapeHtml(w.x).replace(/\s*\n\s*/g, " ")
            if (activeOnly)
                return active ? text : '<font color="transparent">' + text + '</font>'
            const sung = w.t < wordStart
            const c = sung ? accent : (active ? "transparent" : unsung)
            return '<font color="' + c + '">' + text + '</font>'
        }).join("")
    }

    function widthOf(value) {
        if (!value)
            return 0
        measure.text = value.replace(/\s+$/, "")
        return Math.ceil(measure.width) + 2
    }

    function accentFor(part) {
        if (!part)
            return Theming.primary
        if (part.chorus)
            return Theming.tertiary
        const accents = [Theming.primary, Theming.secondary, Theming.tertiary]
        return accents[(part.voiceIndex || 0) % accents.length]
    }

    function lastStarted(words, at) {
        let index = -1
        for (let i = 0; i < words.length; i++) {
            if (words[i].t <= at)
                index = i
        }
        return index
    }

    function paginate(chunks) {
        const words = []
        for (let i = 0; i < chunks.length; i++) {
            const text = flat(chunks[i])
            const open = words.length > 0 && !words[words.length - 1].closed
            if (open) {
                words[words.length - 1].last = i
                words[words.length - 1].text += text
            } else {
                words.push({
                    first: i,
                    last: i,
                    text: text
                })
            }
            words[words.length - 1].closed = /\s$/.test(text)
        }
        const result = []
        let page = null
        for (const word of words) {
            if (page && widthOf(page.text + word.text) > root.maxLyricWidth) {
                result.push(page)
                page = null
            }
            if (!page) {
                page = {
                    first: word.first,
                    last: word.last,
                    text: word.text
                }
                continue
            }
            page.last = word.last
            page.text += word.text
        }
        if (page)
            result.push(page)
        return result
    }

    function place() {
        if (!root.visible || !root.lyricActive)
            return
        const lines = MatusLyricsService.lines
        const idx = MatusLyricsService.activeIndex
        if (idx < 0 || idx >= lines.length) {
            clearLine()
            return
        }

        const parts = lines[idx]?.parts ?? []
        const at = MatusLyricsService.currentTime()

        // Prioritize actively singing vocal part, then lead vocal, then first part
        const next = parts.find(c => !c.background && at >= c.t && at < c.e) ?? parts.find(c => at >= c.t && at < c.e) ?? parts.find(c => !c.background) ?? parts[0] ?? null

        if (!next) {
            clearLine()
            return
        }

        const key = idx + "/" + next.t + "/" + (next.voice || "") + "/" + (next.background ? "bg" : "lead")
        const paged = key + "/" + Math.round(root.maxLyricWidth) + "/" + root.fontKey
        if (paged !== pagedKey) {
            pagedKey = paged
            const chunks = (next.w && next.w.length > 0) ? next.w.map(w => w.x) : (flat(next.x).match(/\S+\s*/g) ?? [flat(next.x)])
            pages = paginate(chunks)
        }

        if (!pages || pages.length === 0) {
            clearLine()
            return
        }

        if (next.w && next.w.length > 0) {
            placeWords(key, next, at)
            return
        }
        placeLine(key, next, at)
    }

    function placeWords(key, line, at) {
        nextPage.stop()
        const index = lastStarted(line.w, at)
        const page = pages.find(candidate => index <= candidate.last) ?? pages[pages.length - 1]
        const pageWords = line.w.slice(page.first, page.last + 1)
        turnTo(key + "/" + page.first, page.text, pageWords, true, accentFor(line), line.background === true, true)
        currentFace.updateWordProgress(line, at)
    }

    function placeLine(key, line, at) {
        nextPage.stop()
        const span = line.e - line.t
        const timed = pages.length > 1 && Number.isFinite(span) && span > 0
        const pageIndex = timed ? Math.max(0, Math.min(pages.length - 1, Math.floor((at - line.t) / span * pages.length))) : 0
        const page = pages[pageIndex]
        turnTo(key + "/" + page.first, page.text, [], false, accentFor(line), line.background === true, true)
        if (!timed || !root.active || !MatusLyricsService.playing || MatusLyricsService.rate <= 0 || pageIndex >= pages.length - 1)
            return
        const boundary = line.t + span * (pageIndex + 1) / pages.length
        nextPage.interval = Math.max(1, Math.min(2147483647, (boundary - at) * 1000 / MatusLyricsService.rate))
        nextPage.start()
    }

    function turnTo(key, text, words, timed, accent, isBg, active) {
        root.currentLineWidth = Math.min(root.maxLyricWidth, Math.max(Math.round(48 * Theming.paddingMultiplier), widthOf(text)))
        if (key === pageKey) {
            currentFace.accentColor = accent
            currentFace.lineActive = active
            return
        }
        pageKey = key
        slide.stop()
        const animate = root.active && currentFace.text !== ""
        outgoingFace.text = animate ? currentFace.text : ""
        outgoingFace.words = animate ? currentFace.words : []
        outgoingFace.timedWords = animate ? currentFace.timedWords : false
        outgoingFace.accentColor = currentFace.accentColor
        outgoingFace.isBackgroundVocal = currentFace.isBackgroundVocal
        outgoingFace.lineActive = currentFace.lineActive

        snap(text, words, timed, accent, isBg, active)
        shift = animate ? 1 : 0
        if (animate)
            slide.start()
    }

    function snap(text, words, timed, accent, isBg, active) {
        snapping = true
        currentFace.text = text
        currentFace.words = words
        currentFace.timedWords = timed
        currentFace.accentColor = accent
        currentFace.isBackgroundVocal = isBg
        currentFace.lineActive = active
        snapping = false
    }

    function clearLine() {
        nextPage.stop()
        slide.stop()
        pagedKey = ""
        pageKey = ""
        pages = []
        outgoingFace.text = ""
        outgoingFace.words = []
        outgoingFace.timedWords = false
        snap("", [], false, Theming.primary, false, false)
        shift = 0
    }

    spacing: Theming.spacing
    onActiveChanged: {
        cavaBars.syncRetain()
        root.place()
    }
    onMediaTitleChanged: {
        if (root.mediaTitle !== "" && root.mediaTitle !== "Playing")
            showTitleFirst()
    }
    onActivePlayerChanged: {
        if (root.mediaTitle !== "" && root.mediaTitle !== "Playing")
            showTitleFirst()
    }
    onLyricActiveChanged: {
        if (root.lyricActive)
            root.place()
        else
            root.clearLine()
    }
    onVisibleChanged: place()

    Component.onCompleted: root.place()

    // Delay timer to display media title for 2s only when new media starts playing
    Timer {
        id: titleTimer

        interval: 2000
        onTriggered: {
            root.showingTitleFirst = false
            root.place()
        }
    }

    // Timer to advance pages for line-synced lyrics with no word cues
    Timer {
        id: nextPage

        onTriggered: root.place()
    }

    // Slide transition between outgoing and incoming lyric lines / pages
    NumberAnimation {
        id: slide

        target: root
        property: "shift"
        to: 0
        duration: MatusMotion.durationMedium2
        easing.type: Easing.BezierSpline
        easing.bezierCurve: MatusMotion.curveEmphasizedDecel
        onFinished: {
            outgoingFace.text = ""
            outgoingFace.words = []
        }
    }

    // Off-screen non-visual text metrics for pagination and fill width measurement
    TextMetrics {
        id: measure

        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmall
        font.weight: Theming.fontWeightMedium
    }

    Connections {
        function onIsPlayingChanged() {
            root.place()
        }

        target: root.activePlayer
        ignoreUnknownSignals: true
    }

    Connections {
        function onWordRevisionChanged() {
            root.place()
        }

        function onActiveIndexChanged() {
            root.place()
        }

        function onStateChanged() {
            root.place()
        }

        function onSyncedChanged() {
            root.place()
        }

        function onRepositionRequested() {
            root.place()
        }

        target: MatusLyricsService
    }

    // Album art (rounded-rect crop, music_note placeholder)
    MatusMaskedImage {
        source: root.activePlayer ? root.activePlayer.trackArtUrl : ""
        sourceSize: Qt.size(width, height)
        cache: false
        Layout.preferredWidth: Math.round(30 * Theming.paddingMultiplier)
        Layout.preferredHeight: Math.round(20 * Theming.paddingMultiplier)
        radius: Theming.radiusSm
        color: Theming.surfaceVariant
        fallbackIcon: "music_note"
        fallbackIconColor: Theming.primary
        fallbackIconSize: Math.round(width * 0.46)
        Layout.alignment: Qt.AlignVCenter
    }

    // Title display when lyrics are inactive / title is showing
    MatusText {
        visible: !root.lyricActive
        text: root.mediaTitle
        color: Theming.surfaceOn
        size: Theming.fontSizeSmall
        weight: MatusText.Weight.Medium
        elide: Text.ElideRight
        Layout.alignment: Qt.AlignVCenter
        Layout.maximumWidth: root.maxLyricWidth
    }

    // Animated lyric presentation container
    Item {
        id: lyricContainer

        visible: root.lyricActive
        clip: true
        Layout.preferredWidth: Math.min(root.maxLyricWidth, Math.max(Math.round(48 * Theming.paddingMultiplier), root.currentLineWidth))
        Layout.preferredHeight: Math.round(20 * Theming.paddingMultiplier)
        Layout.alignment: Qt.AlignVCenter

        Face {
            id: outgoingFace

            y: (root.shift - 1) * height
            opacity: root.shift
            visible: text !== ""
        }

        Face {
            id: currentFace

            y: root.shift * height
            opacity: 1 - root.shift
        }
    }

    // Mini frequency visualiser beside the track title. Cava hold is sound-driven for 5 seconds
    MatusCavaBars {
        id: cavaBars

        property bool retained: false

        readonly property bool soundActive: root.active && (!MatusCavaService.isSilent || (root.activePlayer && root.activePlayer.isPlaying))

        function syncRetain() {
            if (soundActive) {
                silenceTimer.stop()
                if (!retained) {
                    retained = true
                    MatusCavaService.retain()
                }
                return
            }

            if (retained && !silenceTimer.running)
                silenceTimer.restart()
        }

        visible: root.active
        barCount: 5
        maxBarHeight: Math.round(16 * Theming.paddingMultiplier)
        Layout.alignment: Qt.AlignVCenter

        onSoundActiveChanged: syncRetain()
        Component.onCompleted: syncRetain()
        Component.onDestruction: if (retained)
            MatusCavaService.release()

        Timer {
            id: silenceTimer

            interval: 5000
            onTriggered: {
                if (cavaBars.retained && !cavaBars.soundActive) {
                    cavaBars.retained = false
                    MatusCavaService.release()
                }
            }
        }
    }

    // Reusable face component representing one line / page of lyrics
    component Face: Item {
        id: face

        property string text: ""
        property var words: []
        property bool timedWords: false
        property real wordStart: -1
        property real wordProgress: 1
        property color accentColor: Theming.primary
        property bool isBackgroundVocal: false
        property bool lineActive: false
        readonly property color unsungColor: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)

        function updateWordProgress(part, at) {
            wordMotion.stop()
            if (!timedWords || !part) {
                wordStart = -1
                wordProgress = 1
                return
            }
            const timing = MatusLyricsService.wordTiming(part, at)
            wordStart = timing.t
            wordProgress = timing.e > timing.t ? Math.max(0, Math.min(1, (at - timing.t) / (timing.e - timing.t))) : 1
            if (!root.active || !MatusLyricsService.playing || MatusLyricsService.rate <= 0 || timing.e <= at || wordProgress >= 1)
                return
            wordMotion.from = wordProgress
            wordMotion.duration = Math.ceil(Math.min(2147483647, (timing.e - at) * 1000 / MatusLyricsService.rate))
            wordMotion.start()
        }

        width: parent ? parent.width : 0
        height: parent ? parent.height : 0

        NumberAnimation {
            id: wordMotion

            target: face
            property: "wordProgress"
            to: 1
        }

        // Base text layer: rendered with per-word colors (sung = accent, unsung = dim, active = transparent)
        MatusText {
            id: baseText

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            text: face.timedWords ? root.highlightedHtml(face.words, false, face.wordStart, face.accentColor, face.unsungColor) : face.text
            textFormat: face.timedWords ? Text.StyledText : Text.PlainText
            size: Theming.fontSizeSmall
            weight: face.isBackgroundVocal ? MatusText.Weight.Regular : MatusText.Weight.Medium
            color: face.timedWords ? face.accentColor : (face.lineActive ? face.accentColor : face.unsungColor)
            font.italic: face.isBackgroundVocal
            elide: Text.ElideNone

            Behavior on color {
                enabled: !face.timedWords

                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Active word fade sweep layer: only the active word, tinted smoothly from unsung to accent
        MatusText {
            id: sweepText

            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            visible: face.timedWords && face.wordStart >= 0
            text: face.timedWords ? root.highlightedHtml(face.words, true, face.wordStart, face.accentColor, face.unsungColor) : ""
            textFormat: Text.StyledText
            size: Theming.fontSizeSmall
            weight: face.isBackgroundVocal ? MatusText.Weight.Regular : MatusText.Weight.Medium
            color: Qt.tint(face.unsungColor, Theming.withAlpha(face.accentColor, face.wordProgress))
            font.italic: face.isBackgroundVocal
            elide: Text.ElideNone
        }
    }
}
