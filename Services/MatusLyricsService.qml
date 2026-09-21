pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services

// Synchronized lyrics service for active MPRIS media players.
// Networking, API fallback searches (NetEase -> LRCLIB -> Local), and disk caching
// are managed by the Go daemon (matus). QML handles real-time position sync.
Item {
    id: root

    // --- Public API ---
    property var player: MatusMprisService.activePlayer
    property int currentIndex: -1
    property bool loading: false
    property bool isManualSeeking: false
    property bool lyricsVisible: MatusState.lyricsVisible
    property real offset: 0.0
    property string currentBackend: ""
    property string currentBackendId: ""

    readonly property bool hasPlayer: !!player
    readonly property alias model: lyricsModel

    // --- Local State ---
    property int currentRequestId: 0
    property int lastSearchedIdx: 0

    // --- Public Functions ---
    function getMetadata() {
        if (!player || !player.metadata)
            return null;

        var rawArtist = player.metadata["xesam:artist"];
        var artist = "";
        if (Array.isArray(rawArtist)) {
            artist = rawArtist.join(", ");
        } else if (rawArtist && typeof rawArtist === "object" && typeof rawArtist.length === "number") {
            var parts = [];
            for (var i = 0; i < rawArtist.length; i++)
                parts.push(rawArtist[i]);
            artist = parts.join(", ");
        } else if (rawArtist) {
            artist = String(rawArtist);
        }

        var rawTitle = player.metadata["xesam:title"];
        var title = rawTitle ? String(rawTitle) : "";

        var rawAlbum = player.metadata["xesam:album"];
        var album = rawAlbum ? String(rawAlbum) : "";

        var length = player.metadata["mpris:length"];
        var duration = 0;
        if (length)
            duration = Math.round(parseFloat(length) / 1000000.0);

        return {
            "artist": artist || "Unknown",
            "title": title || "Unknown",
            "album": album || "",
            "duration": duration
        };
    }

    function toggleVisibility() {
        MatusState.lyricsVisible = !MatusState.lyricsVisible;
        if (MatusState.lyricsVisible)
            loadLyrics();
    }

    function loadLyrics() {
        if (!MatusState.lyricsVisible)
            return;
        loadDebounce.restart();
    }

    function savePrefs() {
        var meta = getMetadata();
        if (!meta)
            return;
        MatusDaemonService.send("save_lyrics_pref", {
            "artist": meta.artist,
            "title": meta.title,
            "offset": root.offset,
            "backend": root.currentBackend,
            "id": root.currentBackendId
        });
    }

    function jumpTo(index, time) {
        root.isManualSeeking = true;
        root.currentIndex = index;
        root.lastSearchedIdx = index;
        if (player)
            player.position = time + root.offset + 0.01;
        seekTimer.restart();
    }

    // --- Internal Functions ---
    function executeLoadLyrics() {
        var meta = getMetadata();
        if (!meta) {
            lyricsModel.clear();
            root.currentIndex = -1;
            root.currentBackend = "";
            root.currentBackendId = "";
            root.loading = false;
            return;
        }

        root.loading = true;
        lyricsModel.clear();
        root.currentIndex = -1;
        root.currentBackend = "";
        root.currentBackendId = "";
        root.currentRequestId++;

        MatusLogger.log("Lrc", "Requesting lyrics for: " + meta.artist + " - " + meta.title);
        MatusDaemonService.send("fetch_lyrics", {
            "artist": meta.artist,
            "title": meta.title,
            "album": meta.album,
            "duration": meta.duration
        });
    }

    function updateModel(lines) {
        root.currentIndex = -1;
        lyricsModel.clear();
        root.lastSearchedIdx = 0;
        if (!lines || lines.length === 0)
            return;

        for (var i = 0; i < lines.length; i++) {
            lyricsModel.append({
                "time": lines[i].time,
                "lyricLine": lines[i].lyricLine || ""
            });
        }
    }

    function updatePosition() {
        if (isManualSeeking || loading || !player || lyricsModel.count === 0)
            return;

        var pos = player.position - root.offset;
        var newIdx = -1;
        var startIdx = root.lastSearchedIdx;

        if (startIdx >= lyricsModel.count || pos < lyricsModel.get(startIdx).time - 0.1)
            startIdx = 0;

        for (var i = startIdx; i < lyricsModel.count; i++) {
            if (pos >= lyricsModel.get(i).time - 0.1) {
                newIdx = i;
            } else {
                break;
            }
        }

        if (newIdx !== -1) {
            root.lastSearchedIdx = newIdx;
            if (newIdx !== currentIndex)
                root.currentIndex = newIdx;
        }
    }

    Component.onCompleted: {
        if (player)
            loadLyrics();
    }

    // --- Listeners & Timers ---
    ListModel {
        id: lyricsModel
    }

    Timer {
        interval: 100
        running: (player ? player.isPlaying : false) && MatusState.lyricsVisible
        repeat: true
        onTriggered: root.updatePosition()
    }

    Timer {
        id: seekTimer

        interval: 500
        onTriggered: root.isManualSeeking = false
    }

    Timer {
        id: loadDebounce

        interval: 50
        onTriggered: root.executeLoadLyrics()
    }

    Connections {
        function onMessageReceived(type, data) {
            if (type !== "lyrics" || !data)
                return;

            var meta = root.getMetadata();
            if (!meta)
                return;

            // Discard stale responses if track changed in flight
            if (data.artist !== meta.artist || data.title !== meta.title)
                return;

            root.currentBackend = data.backend || "";
            root.currentBackendId = data.id || "";
            root.offset = data.offset || 0.0;
            root.updateModel(data.lines || []);
            root.loading = false;
        }

        target: MatusDaemonService
    }

    Connections {
        function onActivePlayerChanged() {
            root.player = MatusMprisService.activePlayer;
            if (!root.player) {
                lyricsModel.clear();
                root.currentIndex = -1;
                root.currentBackend = "";
                root.currentBackendId = "";
                root.loading = false;
            } else {
                root.loadLyrics();
            }
        }

        target: MatusMprisService
    }

    Connections {
        function onMetadataChanged() {
            root.loadLyrics();
        }

        target: root.player
        ignoreUnknownSignals: true
    }
}
