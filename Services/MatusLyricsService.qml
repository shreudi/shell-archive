pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Mpris
import qs.Core
import qs.Services

// Synchronized lyrics service for the active MPRIS player, ported from
// DankMaterialShell's LyricsController. Fetching (6 providers raced with
// word-sync priority + sidecar files) and disk caching live in the Go daemon
// (dankgo/lyrics). QML owns the playback clock: an anchor+rate extrapolation
// with 0.05s seek tolerance and a single event-driven timer armed at each next
// lyric cue — no per-frame polling. Word-by-word karaoke timing falls out of
// wordTiming(); views recompute highlights when wordRevision increments.
Item {
    id: root

    // --- Public API ---
    property var player: MatusMprisService.activePlayer
    property bool lyricsVisible: MatusState.lyricsVisible
    // The Dashboard music stage consumes lyrics independently of the
    // MediaPlayer popout toggle; either viewer being open keeps the clock alive.
    property bool dashboardOpen: false
    readonly property bool viewerActive: lyricsVisible || dashboardOpen
    property string state: "idle" // idle | loading | ready | instrumental | none
    readonly property bool loading: state === "loading"
    readonly property bool hasPlayer: !!player
    readonly property bool playing: player ? player.isPlaying : false
    readonly property bool stopped: player ? player.playbackState === MprisPlaybackState.Stopped : true
    readonly property real rate: player && player.rate > 0 ? player.rate : 1
    property bool synced: false
    property var lines: []
    property int activeIndex: -1
    property real sampleTime: 0
    property int wordRevision: 0
    property string attributionName: ""
    property string attributionUrl: ""
    property string attributionText: ""
    property bool following: true

    // --- Internal State ---
    property real anchorPosition: 0
    property real anchorWall: 0
    property bool anchorPlaying: false
    property real anchorRate: 1
    property real positionWall: 0
    property var cueTimes: []
    property string requestedKey: ""
    property int requestSerial: 0

    // Emitted when new lyrics land so the view can re-center
    signal repositionRequested

    // Interpolated playback position in seconds; accurate between the 1.5s
    // MPRIS position pushes via anchor + rate extrapolation.
    function currentTime() {
        if (!anchorPlaying)
            return anchorPosition;
        return anchorPosition + (Date.now() - anchorWall) * anchorRate / 1000;
    }

    function wordTiming(part, at) {
        const cues = part?.cues ?? [];
        const index = indexFor(at, cues);
        const word = cues[index];
        if (!word)
            return {
                "t": -1,
                "e": -1
            };
        return {
            "t": word.t,
            "e": Math.min(part.e, cues[index + 1]?.t ?? Infinity, word.e)
        };
    }

    function toggleVisibility() {
        MatusState.lyricsVisible = !MatusState.lyricsVisible;
        if (MatusState.lyricsVisible)
            loadLyrics();
    }

    function loadLyrics() {
        if (!viewerActive)
            return;
        requestDelay.restart();
    }

    // Shared open/close transition for both viewers (toggle + dashboard stage)
    function syncViewer() {
        if (!viewerActive) {
            tick.stop();
            anchorUpdate.stop();
            return;
        }
        if (state === "ready" || state === "instrumental") {
            reanchor(true);
            repositionRequested();
        } else {
            loadLyrics();
        }
    }

    function jumpTo(index, time) {
        following = true;
        // Optimistic highlight so StrictlyEnforceRange targets the clicked line
        // immediately instead of scrolling to the stale activeIndex; resync()
        // corrects it from the real position right after the seek.
        activeIndex = index;
        sampleTime = time;
        if (player)
            player.position = time + 0.01;
    }

    function resumeFollow() {
        following = true;
        repositionRequested();
    }

    function getMetadata() {
        if (!player || !player.metadata)
            return null;

        const rawArtist = player.metadata["xesam:artist"];
        let artist = "";
        if (Array.isArray(rawArtist))
            artist = rawArtist.join(", ");
        else if (rawArtist)
            artist = String(rawArtist);

        const rawTitle = player.metadata["xesam:title"];
        const rawAlbum = player.metadata["xesam:album"];
        const rawUrl = player.metadata["xesam:url"];
        const length = player.metadata["mpris:length"];

        return {
            "artist": artist || "Unknown",
            "title": rawTitle ? String(rawTitle) : "Unknown",
            "album": rawAlbum ? String(rawAlbum) : "",
            "duration": length ? Math.round(parseFloat(length) / 1000000.0) : 0,
            // file:// URL enables dankgo sidecar lookup (.lrc/.ttml next to the track)
            "fileUrl": rawUrl && String(rawUrl).startsWith("file://") ? String(rawUrl) : ""
        };
    }

    function trackKey(meta) {
        return JSON.stringify([meta.artist, meta.title, meta.album, meta.duration, meta.fileUrl]);
    }

    function executeLoadLyrics() {
        const meta = getMetadata();
        if (!meta) {
            clearContent();
            return;
        }

        const key = trackKey(meta);
        if (key === requestedKey && (state === "ready" || state === "instrumental"))
            return;
        requestedKey = key;
        requestSerial++;

        state = "loading";
        synced = false;
        lines = [];
        activeIndex = -1;
        attributionName = "";
        attributionUrl = "";
        attributionText = "";

        MatusLogger.log("Lrc", "Requesting lyrics for: " + meta.artist + " - " + meta.title);
        MatusDaemonService.send("fetch_lyrics", {
            "artist": meta.artist,
            "title": meta.title,
            "album": meta.album,
            "duration": meta.duration,
            "fileUrl": meta.fileUrl,
            "serial": root.requestSerial
        });
    }

    function receiveLyrics(data) {
        const meta = getMetadata();
        if (!meta || !data)
            return;
        // Discard replies from superseded requests: the daemon echoes our serial,
        // so late replies from a previous track can never win
        if (data.serial !== root.requestSerial)
            return;
        // Discard responses while the track changed but no new request shipped yet
        if (trackKey(meta) !== requestedKey)
            return;

        if (!data.found) {
            state = "none";
            lines = [];
            return;
        }

        if (data.instrumental) {
            state = "instrumental";
            lines = [];
            return;
        }

        const result = prepareLines(data.synced || [], data.voices || {});
        if (result.length > 0) {
            synced = true;
            lines = result;
        } else if (data.plain && data.plain.trim()) {
            synced = false;
            // One plain-text line per group; no timing, so the view renders
            // them without highlight or karaoke
            lines = data.plain.trim().split("\n").filter(line => line.trim()).map(line => ({
                        "t": 0,
                        "e": 0,
                        "x": line,
                        "parts": []
                    }));
        } else {
            state = "none";
            lines = [];
            return;
        }

        attributionName = data.attribution?.name ?? "";
        attributionUrl = data.attribution?.url ?? "";
        attributionText = data.attribution?.text ?? "";
        state = "ready";
        repositionRequested();
        reanchor();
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
                })).sort((a, b) => a.t - b.t);
        const singers = [...new Set(parts.filter(part => part.voice && !part.background && voices[part.voice]?.type !== "group").map(part => part.voice))];
        const nextStarts = new Map();
        const events = new Set();
        const trackLength = player?.length ?? 0;
        for (let i = parts.length - 1; i >= 0; i--) {
            const part = parts[i];
            const lane = part.voice + "\u0000" + part.background;
            const followingLane = nextStarts.get(lane);
            const next = followingLane?.t === part.t ? followingLane.next : followingLane?.t ?? Infinity;
            const cues = part.w.slice().sort((a, b) => a.t - b.t);
            const last = cues[cues.length - 1];
            // Infer missing line ends: last word end, else next line start in
            // the same voice lane, else track length
            if (part.e <= part.t) {
                const trackEnd = trackLength > part.t ? trackLength : Infinity;
                part.e = last?.e > last?.t ? Math.max(...cues.map(word => word.e)) : next > part.t ? Math.min(next, trackEnd) : trackEnd;
            }
            if (last && part.e <= last.t)
                part.e = next > last.t ? next : Infinity;
            if (next > part.t)
                part.e = Math.min(part.e, next);
            nextStarts.set(lane, {
                t: part.t,
                next
            });
            part.cues = cues;
            const voice = voices[part.voice];
            const singerIndex = singers.indexOf(part.voice);
            part.voiceIndex = Math.max(0, singerIndex);
            part.chorus = singers.length > 1 && singerIndex < 0 && voice?.type === "group";
            part.side = singers.length > 1 && singerIndex >= 0 ? (singerIndex % 2 === 0 ? -1 : 1) : 0;
            part.voiceName = typeof voice?.name === "string" ? voice.name : "";
            events.add(part.t);
            if (Number.isFinite(part.e))
                events.add(part.e);
            for (const word of cues)
                events.add(word.t);
        }
        const groups = new Map();
        for (const part of parts) {
            const key = part.group ? "group:" + part.group : "time:" + part.t;
            let group = groups.get(key);
            if (!group) {
                group = {
                    t: part.t,
                    e: part.e,
                    parts: [],
                    x: ""
                };
                groups.set(key, group);
            }
            group.t = Math.min(group.t, part.t);
            group.e = Math.max(group.e, part.e);
            group.parts.push(part);
        }
        const prepared = [...groups.values()].sort((a, b) => a.t - b.t);
        for (const group of prepared) {
            group.parts.sort((a, b) => Number(a.background) - Number(b.background) || a.t - b.t);
            group.x = group.parts.map(part => part.x).join("\n");
        }
        cueTimes = [...events].sort((a, b) => a - b).map(t => ({
                    t
                }));
        return prepared;
    }

    // Words are only trusted when every stamp is sane and the word texts
    // concatenate to exactly the line text (dankgo already enforces this,
    // this guards against sidecar junk).
    function wordsFor(line) {
        if (!Array.isArray(line.w) || !line.w.every(word => Number.isFinite(word.t) && word.t >= line.t && typeof word.x === "string"))
            return [];
        if (line.w.map(word => word.x).join("") !== line.x)
            return [];
        return line.w.map(word => ({
                    t: word.t,
                    e: Number.isFinite(word.e) && word.e > word.t ? word.e : word.t,
                    x: word.x
                }));
    }

    function clearContent() {
        state = "idle";
        lines = [];
        activeIndex = -1;
        cueTimes = [];
        attributionName = "";
        attributionUrl = "";
        attributionText = "";
    }

    // --- Playback Clock (anchor + rate extrapolation) ---
    function updatePlaybackClock() {
        const predicted = currentTime();
        const elapsed = (anchorPlaying && positionWall > 0) ? Math.max(0, (Date.now() - positionWall) * anchorRate / 1000) : 0;
        const sampled = (player?.position ?? 0) + elapsed;
        const pendingSeek = !stopped && anchorUpdate.running && Math.abs(sampled - predicted) >= 0.05;
        anchorUpdate.stop();
        anchorPosition = pendingSeek ? sampled : predicted;
        anchorWall = Date.now();
        anchorPlaying = playing;
        anchorRate = rate;
        resync();
    }

    function scheduleAnchor() {
        positionWall = Date.now();
        if (viewerActive && synced && !stopped && !anchorUpdate.running)
            anchorUpdate.start();
    }

    function reanchor(force = true) {
        anchorUpdate.stop();
        const observed = player?.position ?? 0;
        if (!force && anchorPlaying && Math.abs(observed - currentTime()) < 0.05)
            return false;
        anchorPosition = observed;
        anchorWall = Date.now();
        anchorPlaying = playing;
        anchorRate = rate;
        resync();
        return true;
    }

    function resync() {
        tick.stop();
        if (!viewerActive || !synced || lines.length === 0)
            return;
        const at = currentTime();
        sampleTime = at;
        const nextIndex = indexFor(at, lines);
        activeIndex = nextIndex;
        wordRevision++;
        const next = cueTimes[indexFor(at, cueTimes) + 1]?.t ?? Infinity;
        if (!playing || rate <= 0 || !Number.isFinite(next))
            return;
        // Arm ONE timer at the next lyric cue instead of polling
        tick.interval = Math.max(1, Math.min(2147483647, (next - at) * 1000 / rate));
        tick.start();
    }

    function indexFor(at, timeline) {
        let low = 0;
        let high = timeline.length - 1;
        let found = -1;
        while (low <= high) {
            const mid = (low + high) >> 1;
            if (timeline[mid].t <= at) {
                found = mid;
                low = mid + 1;
                continue;
            }
            high = mid - 1;
        }
        return found;
    }

    Component.onCompleted: {
        if (player)
            loadLyrics();
    }

    onLyricsVisibleChanged: syncViewer()

    onDashboardOpenChanged: syncViewer()

    // --- Listeners & Timers ---
    Timer {
        id: tick

        onTriggered: {
            if (anchorUpdate.running && root.reanchor(false))
                return;
            root.resync();
        }
    }

    Timer {
        id: anchorUpdate

        interval: 0
        onTriggered: root.reanchor(false)
    }

    Timer {
        id: requestDelay

        interval: 300
        onTriggered: root.executeLoadLyrics()
    }

    Connections {
        function onLyricsReceived(data) {
            root.receiveLyrics(data);
        }

        target: MatusDaemonService
    }

    Connections {
        function onActivePlayerChanged() {
            root.player = MatusMprisService.activePlayer;
            root.requestedKey = "";
            if (!root.player)
                root.clearContent();
            else
                root.loadLyrics();
        }

        target: MatusMprisService
    }

    Connections {
        function onIsPlayingChanged() {
            root.updatePlaybackClock();
        }

        function onPlaybackStateChanged() {
            root.updatePlaybackClock();
        }

        function onRateChanged() {
            root.updatePlaybackClock();
        }

        function onPositionChanged() {
            root.scheduleAnchor();
        }

        function onMetadataChanged() {
            root.loadLyrics();
        }

        target: root.player
        ignoreUnknownSignals: true
    }
}
