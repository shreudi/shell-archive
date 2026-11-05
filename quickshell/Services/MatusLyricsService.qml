pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Mpris
import qs.Core
import qs.Services

// Synchronized lyrics service for the active MPRIS player, ported from
// Dux Shell's LyricsController. Fetching (6 providers raced with
// word-sync priority + sidecar files) and disk caching live in the Go daemon
// (dux-go/lyrics). QML owns the playback clock: an anchor+rate extrapolation
// with 0.05s seek tolerance and a single event-driven timer armed at each next
// lyric cue — no per-frame polling. Accuracy is anchored by a periodic DBus
// position probe through the daemon (Quickshell only fetches Position on
// track, state and seek events, so a player that reported a lagged position
// stays off until the next seek otherwise) with two-sample validation, plus
// floored-echo / stale-track guards. Requests run two-phase: cache-only
// first so cached tracks answer instantly, then a network retry.
Item {
    id: root

    // --- Public API ---
    property var player: MatusMprisService.activePlayer
    property string state: "idle" // idle | loading | ready | instrumental | none
    readonly property bool loading: state === "loading"
    readonly property bool hasPlayer: !!player
    readonly property bool playing: player ? player.isPlaying : false
    readonly property bool stopped: player ? player.playbackState === MprisPlaybackState.Stopped : true
    readonly property real rate: player && player.rate > 0 ? player.rate : 1
    readonly property bool canSeekLines: player?.canSeek ?? false
    // Track key of the last request, echoed so views can reset on track change
    readonly property string trackKey: requestedKey
    // Unique D-Bus bus name of the player — the daemon position probe's target
    property string busName: player ? player.dbusName : ""
    property bool synced: false
    property var lines: []
    // Plain (unsynced) lyrics as one string per line, synced=false companion of lines
    property var plainLines: []
    // activeIndex is time-exact; followIndex leads it by the line's move-paced
    // lead-in so the view scrolls to a line as it starts singing, not after
    property int activeIndex: -1
    property int followIndex: -1
    property real sampleTime: 0
    property int wordRevision: 0
    property string attributionName: ""
    property string attributionUrl: ""
    property string attributionText: ""
    property bool following: true
    // True while a user seek is landing: lines it leaves behind jump straight
    // to inactive instead of lingering over their old fill
    property bool jumping: false

    // --- Internal State ---
    property real anchorPosition: 0
    property real anchorWall: 0
    property bool anchorPlaying: false
    property real anchorRate: 1
    property real positionWall: 0
    property var cueTimes: []
    property string requestedKey: ""
    property int requestSerial: 0
    property bool networkLookup: false // first pass is cache-only
    property real restartHoldUntil: 0
    property var probeSample: null // previous probe {position, wall}
    property bool positionTrusted: true
    property int probeSerial: 0

    // Emitted when new lyrics land so the view can re-center
    signal repositionRequested

    // Interpolated playback position in seconds; accurate between the 1.5s
    // MPRIS position pushes via anchor + rate extrapolation.
    function currentTime() {
        if (!anchorPlaying)
            return anchorPosition
        return anchorPosition + (Date.now() - anchorWall) * anchorRate / 1000
    }

    function loadLyrics() {
        requestDelay.restart()
    }

    function seekToTime(time) {
        if (!player)
            return
        const duration = player.length ?? 0
        const target = duration > 0 ? Math.max(0.1, Math.min(duration * 0.99, time)) : Math.max(0.1, time)
        jumping = true
        player.position = target
        positionTrusted = true
        reanchor()
    }

    function seekToLine(index) {
        seekToTime(lines[index]?.t ?? 0)
    }

    function resumeFollow() {
        following = true
        repositionRequested()
    }

    function getMetadata() {
        if (!player || !player.metadata)
            return null

        const rawArtist = player.metadata["xesam:artist"]
        let artist = ""
        if (Array.isArray(rawArtist))
            artist = rawArtist.join(", ")
        else if (rawArtist)
            artist = String(rawArtist)

        const rawTitle = player.metadata["xesam:title"]
        const rawAlbum = player.metadata["xesam:album"]
        const rawUrl = player.metadata["xesam:url"]
        const length = player.metadata["mpris:length"]

        return {
            "artist": artist || "Unknown",
            "title": rawTitle ? String(rawTitle) : "Unknown",
            "album": rawAlbum ? String(rawAlbum) : "",
            "duration": length ? Math.round(parseFloat(length) / 1000000.0) : 0,
            // file:// URL enables dux-go sidecar lookup (.lrc/.ttml next to the track)
            "fileUrl": rawUrl && String(rawUrl).startsWith("file://") ? String(rawUrl) : ""
        }
    }

    function metaKey(meta) {
        return JSON.stringify([meta.artist, meta.title, meta.album, meta.duration, meta.fileUrl])
    }

    function executeLoadLyrics() {
        const meta = getMetadata()
        if (!meta) {
            clearContent()
            return
        }

        const key = metaKey(meta)
        if (key === requestedKey && (state === "ready" || state === "instrumental"))
            return
        requestedKey = key
        requestSerial++
        networkLookup = false
        // cache-only pass first: cached tracks answer instantly

        state = "loading"
        synced = false
        lines = []
        plainLines = []
        activeIndex = -1
        attributionName = ""
        attributionUrl = ""
        attributionText = ""

        MatusLogger.log("Lrc", "Requesting lyrics for: " + meta.artist + " - " + meta.title)
        MatusDaemonService.send("fetch_lyrics", {
            "artist": meta.artist,
            "title": meta.title,
            "album": meta.album,
            "duration": meta.duration,
            "fileUrl": meta.fileUrl,
            "cacheOnly": true,
            "serial": root.requestSerial
        })
    }

    function sendNetworkLookup(meta) {
        networkLookup = true
        requestSerial++
        MatusLogger.log("Lrc", "Cache miss, trying providers for: " + meta.artist + " - " + meta.title)
        MatusDaemonService.send("fetch_lyrics", {
            "artist": meta.artist,
            "title": meta.title,
            "album": meta.album,
            "duration": meta.duration,
            "fileUrl": meta.fileUrl,
            "cacheOnly": false,
            "serial": root.requestSerial
        })
    }

    function receiveLyrics(data) {
        const meta = getMetadata()
        if (!meta || !data)
            return
        // Discard replies from superseded requests: the daemon echoes our serial,
        // so late replies from a previous track can never win
        if (data.serial !== root.requestSerial)
            return
        // Discard responses while the track changed but no new request shipped yet
        if (metaKey(meta) !== requestedKey)
            return
        if (!data.found) {
            // Cache-only pass missed — retry once against the network before
            // giving up (dux-go only touches providers when cacheOnly is false)
            if (!networkLookup) {
                sendNetworkLookup(meta)
                return
            }
            state = "none"
            lines = []
            return
        }

        if (data.instrumental) {
            state = "instrumental"
            lines = []
            return
        }

        const result = prepareLines(data.synced || [], data.voices || {})
        if (result.length > 0) {
            synced = true
            lines = result
            plainLines = []
        } else if (data.plain && data.plain.trim()) {
            synced = false
            // Plain lines drive the view's unsynced rendering; lines stays
            // populated as one pseudo-group per line so consumers counting it
            // (background media widget) keep working
            plainLines = data.plain.trim().split("\n").filter(line => line.trim())
            lines = plainLines.map(line => ({
                        "t": 0,
                        "e": 0,
                        "x": line,
                        "parts": []
                    }))
        } else {
            state = "none"
            lines = []
            return
        }

        attributionName = data.attribution?.name ?? ""
        attributionUrl = data.attribution?.url ?? ""
        attributionText = data.attribution?.text ?? ""
        state = "ready"
        repositionRequested()
        reanchor()
    }

    function prepareLines(source, voices) {
        const parts = source.filter(line => Number.isFinite(line.t) && line.t >= 0 && typeof line.x === "string").map(line => ({
                    t: line.t,
                    e: Number.isFinite(line.e) && line.e > line.t ? line.e : 0,
                    x: line.x,
                    w: wordsFor(line),
                    voice: typeof line.voice === "string" ? line.voice : "",
                    background: line.background === true,
                    group: Number.isInteger(line.group) && line.group > 0 ? line.group : 0
                })).sort((a, b) => a.t - b.t)
        const singers = [...new Set(parts.filter(part => part.voice && !part.background && voices[part.voice]?.type !== "group").map(part => part.voice))]
        const nextStarts = new Map()
        const events = new Set()
        const trackLength = player?.length ?? 0
        for (let i = parts.length - 1; i >= 0; i--) {
            const part = parts[i]
            const lane = part.voice + "\u0000" + part.background
            const followingLane = nextStarts.get(lane)
            const next = followingLane?.t === part.t ? followingLane.next : followingLane?.t ?? Infinity
            const cues = part.w.slice().sort((a, b) => a.t - b.t)
            const last = cues[cues.length - 1]
            // Infer missing line ends: last word end, else next line start in
            // the same voice lane, else track length
            if (part.e <= part.t) {
                const trackEnd = trackLength > part.t ? trackLength : Infinity
                part.e = last?.e > last?.t ? Math.max(...cues.map(word => word.e)) : next > part.t ? Math.min(next, trackEnd) : trackEnd
            }
            if (last && part.e <= last.t)
                part.e = next > last.t ? next : Infinity
            if (next > part.t)
                part.e = Math.min(part.e, next)
            nextStarts.set(lane, {
                t: part.t,
                next
            })
            part.cues = cues
            const voice = voices[part.voice]
            const singerIndex = singers.indexOf(part.voice)
            part.voiceIndex = Math.max(0, singerIndex)
            part.chorus = singers.length > 1 && singerIndex < 0 && voice?.type === "group"
            part.side = singers.length > 1 && singerIndex >= 0 ? (singerIndex % 2 === 0 ? -1 : 1) : 0
            part.voiceName = typeof voice?.name === "string" ? voice.name : ""
            events.add(part.t)
            if (Number.isFinite(part.e))
                events.add(part.e)
            for (const word of cues)
                events.add(word.t)
        }
        const groups = new Map()
        for (const part of parts) {
            const key = part.group ? "group:" + part.group : "time:" + part.t
            let group = groups.get(key)
            if (!group) {
                group = {
                    t: part.t,
                    e: part.e,
                    parts: [],
                    x: ""
                }
                groups.set(key, group)
            }
            group.t = Math.min(group.t, part.t)
            group.e = Math.max(group.e, part.e)
            group.parts.push(part)
        }
        const prepared = [...groups.values()].sort((a, b) => a.t - b.t)
        // Song-paced move: the transition into a line takes a share of the gap
        // since the previous one, clamped to 0.4-1s (dux lyricsMoveShare)
        let prevT = -1
        for (const group of prepared) {
            group.move = prevT >= 0 ? Math.min(1, Math.max(0.4, (group.t - prevT) * 0.3)) : 1
            prevT = group.t
            group.parts.sort((a, b) => Number(a.background) - Number(b.background) || a.t - b.t)
            group.x = group.parts.map(part => part.x).join("\n")
        }
        cueTimes = [...events].sort((a, b) => a - b).map(t => ({
                    t
                }))
        return prepared
    }

    // Words are only trusted when every stamp is sane and the word texts
    // concatenate to exactly the line text (dux-go already enforces this,
    // this guards against sidecar junk).
    function wordsFor(line) {
        if (!Array.isArray(line.w) || !line.w.every(word => Number.isFinite(word.t) && word.t >= line.t && typeof word.x === "string"))
            return []
        if (line.w.map(word => word.x).join("") !== line.x)
            return []
        return line.w.map(word => ({
                    t: word.t,
                    e: Number.isFinite(word.e) && word.e > word.t ? word.e : word.t,
                    x: word.x
                }))
    }

    function clearContent() {
        state = "idle"
        synced = false
        lines = []
        plainLines = []
        activeIndex = -1
        followIndex = -1
        cueTimes = []
        attributionName = ""
        attributionUrl = ""
        attributionText = ""
    }

    // --- Playback Clock (anchor + rate extrapolation + probe) ---
    // A position landing back near zero while the clock is well past the start
    // is usually a track change whose metadata has not landed yet; blank the
    // clock briefly instead of flashing line 0 of the old lyrics
    function noteRestart(observed) {
        if (observed < 1 && anchorPlaying && currentTime() > 5)
            restartHoldUntil = Date.now() + 1500
    }

    // The position fetch quickshell issues on a track change can still answer
    // with the old track; reject observations far past the clock until probes
    // have confirmed sync
    function reachable(observed) {
        return positionTrusted || observed <= currentTime() + 5
    }

    function updatePlaybackClock() {
        const observed = player?.position ?? 0
        const predicted = currentTime()
        const elapsed = (anchorPlaying && positionWall > 0) ? Math.max(0, (Date.now() - positionWall) * anchorRate / 1000) : 0
        const sampled = observed + elapsed
        const pendingSeek = !stopped && anchorUpdate.running && Math.abs(sampled - predicted) >= 0.05 && reachable(sampled)
        anchorUpdate.stop()
        noteRestart(pendingSeek ? sampled : observed)
        anchorPosition = pendingSeek ? sampled : predicted
        anchorWall = Date.now()
        anchorPlaying = playing
        anchorRate = rate
        resync()
    }

    function scheduleAnchor() {
        positionWall = Date.now()
        if (synced && !stopped && !anchorUpdate.running)
            anchorUpdate.start()
    }

    function reanchor(force = true) {
        anchorUpdate.stop()
        const sampled = player?.position ?? 0
        const observed = reachable(sampled) ? sampled : currentTime()
        if (!force && anchorPlaying && Math.abs(observed - currentTime()) < 0.05)
            return false
        if (!force)
            noteRestart(observed)
        anchorPosition = observed
        anchorWall = Date.now()
        anchorPlaying = playing
        anchorRate = rate
        resync()
        return true
    }

    function shownTime() {
        return Date.now() < restartHoldUntil ? -1 : currentTime()
    }

    function probePosition() {
        probeSerial++
        MatusDaemonService.send("mpris_position", {
            "busName": root.busName,
            "serial": root.probeSerial
        })
    }

    function receiveProbe(data) {
        if (!data || data.serial !== root.probeSerial || !data.found)
            return
        const observed = data.position
        const wall = Date.now()
        // Two consecutive probes must agree with the extrapolation between
        // them before the clock trusts the player again
        if (!positionTrusted) {
            if (!probeSample) {
                probeSample = {
                    "position": observed,
                    "wall": wall
                }
                return
            }
            const predicted = probeSample.position + (wall - probeSample.wall) * rate / 1000
            if (Math.abs(observed - predicted) > 1.5) {
                probeSample = {
                    "position": observed,
                    "wall": wall
                }
                return
            }
            positionTrusted = true
        }
        probeSample = {
            "position": observed,
            "wall": wall
        }
        // Correct the anchor when the player's truth disagrees with the clock
        if (!stopped && Math.abs(observed - currentTime()) >= 1) {
            noteRestart(observed)
            if (Date.now() >= restartHoldUntil) {
                anchorPosition = observed
                anchorWall = wall
                anchorPlaying = playing
                anchorRate = rate
            }
            resync()
        }
    }

    function resync() {
        tick.stop()
        if (!synced || lines.length === 0)
            return
        // Track-restart hold: no highlight until the hold expires
        const holdLeft = restartHoldUntil - Date.now()
        if (holdLeft > 0) {
            sampleTime = -1
            activeIndex = -1
            followIndex = -1
            wordRevision++
            jumping = false
            tick.interval = Math.max(1, Math.min(2147483647, holdLeft))
            tick.start()
            return
        }
        const at = currentTime()
        sampleTime = at
        const nextIndex = indexFor(at, lines)
        activeIndex = nextIndex
        // Center the next line a moment before it starts singing, paced by its move
        const upcoming = lines[nextIndex + 1]
        const leadIn = upcoming ? upcoming.t - (upcoming.move ?? 1) * 0.4 : Infinity
        followIndex = leadIn <= at ? nextIndex + 1 : nextIndex
        wordRevision++
        const next = Math.min(cueTimes[indexFor(at, cueTimes) + 1]?.t ?? Infinity, leadIn > at ? leadIn : Infinity)
        if (!playing || rate <= 0 || !Number.isFinite(next)) {
            jumping = false
            return
        }
        // Arm ONE timer at the next lyric cue instead of polling
        tick.interval = Math.max(1, Math.min(2147483647, (next - at) * 1000 / rate))
        tick.start()
        jumping = false
    }

    function indexFor(at, timeline) {
        let low = 0
        let high = timeline.length - 1
        let found = -1
        while (low <= high) {
            const mid = (low + high) >> 1
            if (timeline[mid].t <= at) {
                found = mid
                low = mid + 1
                continue
            }
            high = mid - 1
        }
        return found
    }

    Component.onCompleted: {
        if (player)
            loadLyrics()
    }

    // --- Listeners & Timers ---
    Timer {
        id: tick

        onTriggered: {
            if (anchorUpdate.running && root.reanchor(false))
                return
            root.resync()
        }
    }

    Timer {
        id: anchorUpdate

        interval: 0
        onTriggered: root.reanchor(false)
    }

    // Periodic truth probe through the daemon: Quickshell only fetches
    // Position on track, state and seek events, so a player whose Position
    // lagged at fetch time would stay off until the next seek
    Timer {
        id: positionProbe

        interval: root.positionTrusted ? 5000 : 1000
        repeat: true
        triggeredOnStart: true
        running: root.synced && root.playing && !root.stopped && root.busName !== ""
        onTriggered: root.probePosition()
    }

    Timer {
        id: requestDelay

        interval: 300
        onTriggered: root.executeLoadLyrics()
    }

    Connections {
        function onLyricsReceived(data) {
            root.receiveLyrics(data)
        }

        function onMprisPositionReceived(data) {
            root.receiveProbe(data)
        }

        target: MatusDaemonService
    }

    Connections {
        function onActivePlayerChanged() {
            root.player = MatusMprisService.activePlayer
            root.requestedKey = ""
            root.probeSerial++
            root.positionTrusted = false
            root.probeSample = null
            if (!root.player)
                root.clearContent()
            else
                root.loadLyrics()
        }

        target: MatusMprisService
    }

    Connections {
        function onIsPlayingChanged() {
            root.updatePlaybackClock()
        }

        function onPlaybackStateChanged() {
            root.updatePlaybackClock()
        }

        function onRateChanged() {
            root.updatePlaybackClock()
        }

        function onPositionChanged() {
            const observed = player?.position ?? 0
            // pear-desktop floors Position to whole seconds on pause/resume/
            // track events; a push lagging the clock by <1s that sits on a
            // whole second is echo, not truth
            const lead = currentTime() - observed
            if (lead >= 0 && lead < 1 && Math.abs(observed - Math.round(observed)) < 0.005)
                return
            scheduleAnchor()
        }

        function onMetadataChanged() {
            root.probeSerial++
            root.positionTrusted = false
            root.probeSample = null
            root.loadLyrics()
        }

        target: root.player
        ignoreUnknownSignals: true
    }
}
