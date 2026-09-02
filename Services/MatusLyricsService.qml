pragma Singleton
pragma ComponentBehavior: Bound

import "lrcparser.js" as Lrc
import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import qs.Core

Item {
    id: root

    property var player: MatusMprisService.activePlayer
    property int currentIndex: -1
    property bool loading: false
    property bool isManualSeeking: false
    property bool lyricsVisible: MatusConfig.lyricsVisible
    property real offset: 0
    property int currentRequestId: 0
    property var lyricsMap: ({})

    readonly property string _configBase: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation).toString().replace(/^file:\/\//, "")
    readonly property string _cacheBase: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation).toString().replace(/^file:\/\//, "")
    readonly property string lyricsDir: _configBase + "/Matushell/lyrics"
    readonly property string localLyricsDir: lyricsDir + "/local"
    readonly property string cacheDir: _cacheBase + "/matushell/lyrics"
    readonly property string lyricsMapFile: lyricsDir + "/lyrics_map.json"

    // for cache checking and writing
    property string _currentBackend: ""      // "NetEase" | "LRCLIB" | "Local"
    property string _currentBackendId: ""    // NetEase song ID, LRCLIB ID, or local file path

    // dynamic calculation for player existence
    readonly property bool hasPlayer: !!player

    readonly property alias model: lyricsModel

    // internal states
    property bool _loadingCache: false
    property int _lastSearchedIdx: 0

    function getMetadata() {
        if (!player || !player.metadata)
            return null;

        var artist = player.metadata["xesam:artist"];
        var title = player.metadata["xesam:title"];
        var album = player.metadata["xesam:album"];
        var length = player.metadata["mpris:length"];

        if (Array.isArray(artist))
            artist = artist.join(", ");

        var duration = 0;
        if (length) {
            duration = Math.round(parseFloat(length) / 1000000.0); // length is in microseconds
        }

        return {
            artist: artist || "Unknown",
            title: title || "Unknown",
            album: album || "",
            duration: duration
        };
    }

    function _metaKey(meta) {
        return meta.artist + " - " + meta.title;
    }

    // Shell-escape a single-quoted string: close quote, insert escaped quote, reopen.
    // Required for paths that may contain ' (legal in usernames / home paths).
    function _shellQuote(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'";
    }

    function savePrefs() {
        var meta = getMetadata();
        if (!meta)
            return;
        var key = _metaKey(meta);
        root.lyricsMap[key] = {
            offset: root.offset,
            backend: root._currentBackend,
            id: root._currentBackendId
        };
        root.lyricsMap = root.lyricsMap;
        // printf '%s' avoids dash's echo backslash-escape interpretation, which
        // would mangle JSON literal \n / \" / \\ emitted by JSON.stringify.
        var jsonStr = JSON.stringify(root.lyricsMap);
        saveLyricsMap.command = ["sh", "-c", "mkdir -p " + _shellQuote(root.lyricsDir) + " && printf '%s' " + _shellQuote(jsonStr) + " > " + _shellQuote(root.lyricsMapFile)];
        saveLyricsMap.running = true;
    }

    function toggleVisibility() {
        MatusConfig.lyricsVisible = !MatusConfig.lyricsVisible;
        if (MatusConfig.lyricsVisible)
            loadLyrics();
    }

    function loadLyrics() {
        // Don't fetch unless the lyrics view is active. Sole consumer is
        // LyricsView.qml; when hidden, every song change would otherwise spawn
        // up to 3 curl processes + JSON.parse for nothing (perf doc §3, §5).
        // toggleVisibility() sets lyricsVisible=true BEFORE calling this, so the
        // user-initiated open path still loads.
        if (!MatusConfig.lyricsVisible)
            return;
        loadDebounce.restart();
    }

    function _doLoadLyrics() {
        // ponytail: sequential NetEase -> LRCLIB -> Local fallback, simple & robust
        var meta = getMetadata();
        if (!meta) {
            lyricsModel.clear();
            root.currentIndex = -1;
            root._currentBackend = "";
            root._currentBackendId = "";
            root.loading = false;
            return;
        }

        loading = true;
        lyricsModel.clear();
        currentIndex = -1;
        root._currentBackend = "";
        root._currentBackendId = "";
        root.currentRequestId++;
        var requestId = root.currentRequestId;

        var key = _metaKey(meta);
        MatusLogger.log("Lrc", "Loading lyrics for: " + key);
        var saved = root.lyricsMap[key];
        root.offset = saved ? (saved.offset || 0.0) : 0.0;

        if (saved && saved.backend && saved.id) {
            var cachePath = root.cacheDir + "/" + saved.backend + "/" + saved.id + ".lrc";
            MatusLogger.log("Lrc", "Saved config found (" + saved.backend + " ID: " + saved.id + "). Checking cache: " + cachePath);
            root._currentBackend = saved.backend;
            root._currentBackendId = saved.id;
            root._loadingCache = true;
            lrcFile.path = "";
            lrcFile._reqId = requestId;
            lrcFile.path = cachePath;
            return;
        }

        MatusLogger.log("Lrc", "No saved backend/ID or cache miss. Starting fallback chain.");
        // Cache miss -> start fallback chain
        root._fetchNetEase(meta, requestId);
    }

    function _writeCache(backend, id, text) {
        if (!text || !id)
            return;
        var path = root.cacheDir + "/" + backend + "/" + id + ".lrc";
        // printf '%s' preserves literal \n / \" / \\ in lyric text (dash's echo would mangle them).
        var cmd = ["sh", "-c", "mkdir -p " + _shellQuote(root.cacheDir + "/" + backend) + " && printf '%s' " + _shellQuote(text) + " > " + _shellQuote(path)];
        Quickshell.execDetached(cmd);
    }

    function _fetchNetEase(meta, reqId) {
        var rawQuery = meta.title + " " + meta.artist;
        MatusLogger.log("Lrc", "Step 1: Searching NetEase with query: " + rawQuery);
        var query = encodeURIComponent(rawQuery).replace(/'/g, "%27");
        var url = "https://music.163.com/api/search/get?s=" + query + "&type=1&limit=5";
        var headers = "User-Agent: Mozilla/5.0 (X11; Linux x86_64; rv:120.0) Gecko/20100101 Firefox/120.0\r\nReferer: https://music.163.com/";
        searchNetEase.command = ["sh", "-c", "curl -s -H '" + headers + "' '" + url + "'"];
        searchNetEase._reqId = reqId;
        searchNetEase._meta = meta;
        searchNetEase.running = true;
    }

    function _fetchNetEaseLyrics(id, reqId) {
        var url = "https://music.163.com/api/song/lyric?id=" + id + "&lv=1&kv=1&tv=-1";
        fetchNetEaseLyricsProc.command = ["sh", "-c", "curl -s '" + url + "'"];
        fetchNetEaseLyricsProc._reqId = reqId;
        fetchNetEaseLyricsProc._id = String(id);
        fetchNetEaseLyricsProc.running = true;
    }

    function _fetchLrclib(meta, reqId) {
        MatusLogger.log("Lrc", "Step 2: Searching LRCLIB...");
        var trackName = encodeURIComponent(meta.title).replace(/'/g, "%27");
        var artistName = encodeURIComponent(meta.artist).replace(/'/g, "%27");
        var albumName = meta.album ? encodeURIComponent(meta.album).replace(/'/g, "%27") : "";
        var duration = meta.duration ? meta.duration : "";

        var url = "https://lrclib.net/api/get?track_name=" + trackName + "&artist_name=" + artistName;
        if (albumName) {
            url += "&album_name=" + albumName;
        }
        if (duration) {
            url += "&duration=" + duration;
        }

        // LRCLIB asks clients to identify themselves; NetEase above must keep
        // the browser UA — its API rejects curl's default one.
        var headers = "User-Agent: matushell (Matushell desktop shell)";
        fetchLrclibProc.command = ["sh", "-c", "curl -s -H '" + headers + "' '" + url + "'"];
        fetchLrclibProc._reqId = reqId;
        fetchLrclibProc._meta = meta;
        fetchLrclibProc.running = true;
    }

    function _tryLocal(meta, reqId) {
        var cleanDir = root.localLyricsDir.replace(/\/$/, "");
        MatusLogger.log("Lrc", "Step 3: Searching local lyrics under: " + cleanDir);
        var flatPath = cleanDir + "/" + meta.artist + " - " + meta.title + ".lrc";

        var escapedArtist = String(meta.artist).replace(/'/g, "'\\''");
        var escapedTitle = String(meta.title).replace(/'/g, "'\\''");

        findLocalLyrics.command = ["sh", "-c", "find " + _shellQuote(cleanDir) + " -type f -iname '*" + escapedArtist + "*" + escapedTitle + "*.lrc' | head -n 1"];
        findLocalLyrics._reqId = reqId;
        findLocalLyrics._flatPath = flatPath;
        findLocalLyrics._found = false;
        findLocalLyrics.running = true;
    }

    function updateModel(parsedArray) {
        root.currentIndex = -1;
        lyricsModel.clear();
        root._lastSearchedIdx = 0;
        // Keep timestamped rows even when text is empty: they mark instrumental
        // breaks and act as positional anchors for updatePosition's monotonic
        // search. The LyricsView delegate hides empty-text rows visually via
        // its hasContent check (height: 0, visible: false), so stripping them
        // here is redundant and breaks timing alignment during interludes.
        for (var i = 0; i < parsedArray.length; i++) {
            lyricsModel.append({
                time: parsedArray[i].time,
                lyricLine: parsedArray[i].text || ""
            });
        }
    }

    function updatePosition() {
        if (isManualSeeking || loading || !player || lyricsModel.count === 0)
            return;

        // ponytail: monotonic forward search optimization
        var pos = player.position - root.offset;
        var newIdx = -1;

        var startIdx = root._lastSearchedIdx;
        if (startIdx >= lyricsModel.count || pos < lyricsModel.get(startIdx).time - 0.1) {
            startIdx = 0;
        }

        for (var i = startIdx; i < lyricsModel.count; i++) {
            if (pos >= lyricsModel.get(i).time - 0.1) {
                newIdx = i;
            } else {
                break;
            }
        }

        if (newIdx !== -1) {
            root._lastSearchedIdx = newIdx;
            if (newIdx !== currentIndex) {
                root.currentIndex = newIdx;
            }
        }
    }

    function jumpTo(index, time) {
        root.isManualSeeking = true;
        root.currentIndex = index;
        root._lastSearchedIdx = index;
        if (player)
            player.position = time + root.offset + 0.01;

        seekTimer.restart();
    }

    Component.onCompleted: {
        if (player)
            loadLyrics();
    }

    ListModel {
        id: lyricsModel
    }

    Timer {
        interval: 100
        running: (player ? player.isPlaying : false) && MatusConfig.lyricsVisible
        repeat: true
        onTriggered: updatePosition()
    }

    Timer {
        id: seekTimer

        interval: 500
        onTriggered: root.isManualSeeking = false
    }

    Timer {
        id: loadDebounce

        interval: 50
        onTriggered: root._doLoadLyrics()
    }

    Connections {
        function onActivePlayerChanged() {
            root.player = MatusMprisService.activePlayer;
            if (!root.player) {
                lyricsModel.clear();
                root.currentIndex = -1;
                root._currentBackend = "";
                root._currentBackendId = "";
                root.loading = false;
            } else {
                loadLyrics();
            }
        }

        target: MatusMprisService
    }

    Connections {
        function onMetadataChanged() {
            loadLyrics();
        }

        target: root.player
        ignoreUnknownSignals: true
    }

    FileView {
        id: lyricsMapFileView

        path: root.lyricsMapFile
        printErrors: false
        onLoaded: {
            try {
                root.lyricsMap = JSON.parse(text());
            } catch (e) {
                root.lyricsMap = {};
            }
        }
    }

    FileView {
        id: lrcFile

        // Captured request id from _doLoadLyrics at the time the cache path was
        // assigned. Used to gate fallbacks in onLoaded/onLoadFailed: if the user
        // switched songs while the cache check was in flight, this id no longer
        // matches currentRequestId and we must abort without touching shared
        // state (_loadingCache, loading) — the new song's chain owns it.
        property int _reqId: -1

        printErrors: false
        onLoaded: {
            var parsed = Lrc.parseLrc(text());
            if (parsed.length > 0) {
                if (root._loadingCache) {
                    MatusLogger.log("Lrc", "Cache hit. Loaded from cache successfully.");
                    root._loadingCache = false;
                    root.updateModel(parsed);
                    root.loading = false;
                } else {
                    root.updateModel(parsed);
                    root.savePrefs();
                    root.loading = false;
                }
            } else {
                if (root._loadingCache) {
                    // Stale cache load — user switched songs while this check was
                    // in flight. Abort without touching _loadingCache/loading: the
                    // new song's own load chain owns that state now.
                    if (lrcFile._reqId !== root.currentRequestId) {
                        MatusLogger.log("Lrc", "Cache load returned empty but request is stale. Aborting fallback.");
                        return;
                    }
                    MatusLogger.log("Lrc", "Cache file was empty or corrupted. Falling back to NetEase.");
                    root._loadingCache = false;
                    root._currentBackend = "";
                    root._currentBackendId = "";
                    var meta = root.getMetadata();
                    if (meta) {
                        root._fetchNetEase(meta, root.currentRequestId);
                    } else {
                        root.loading = false;
                    }
                } else {
                    root.loading = false;
                }
            }
        }
        onLoadFailed: {
            if (root._loadingCache) {
                // Stale cache load — user switched songs while this check was
                // in flight. Abort without touching _loadingCache/loading: the
                // new song's own load chain owns that state now.
                if (lrcFile._reqId !== root.currentRequestId) {
                    MatusLogger.log("Lrc", "Cache load failed but request is stale. Aborting fallback.");
                    return;
                }
                MatusLogger.log("Lrc", "Cache load failed (file missing or unreadable). Falling back to NetEase.");
                root._loadingCache = false;
                root._currentBackend = "";
                root._currentBackendId = "";
                var meta = root.getMetadata();
                if (meta) {
                    root._fetchNetEase(meta, root.currentRequestId);
                } else {
                    root.loading = false;
                }
            } else {
                root.loading = false;
            }
        }
    }

    FileView {
        id: checkFlatFileExists

        printErrors: false
        onLoaded: {
            if (root.currentRequestId === findLocalLyrics._reqId) {
                MatusLogger.log("Lrc", "Flat path lyrics found.");
                root._currentBackend = "Local";
                root._currentBackendId = path;
                var parsed = Lrc.parseLrc(text());
                if (parsed.length > 0) {
                    root.updateModel(parsed);
                    root.savePrefs();
                }
                root.loading = false;
            }
        }
        onLoadFailed: {
            if (root.currentRequestId === findLocalLyrics._reqId) {
                MatusLogger.log("Lrc", "No local lyrics found at flat path. Fallback chain exhausted.");
                root.loading = false;
            }
        }
    }

    Process {
        id: saveLyricsMap

        command: ["sh", "-c", "true"]
    }

    Process {
        id: findLocalLyrics

        property int _reqId: -1
        property string _flatPath: ""
        property bool _found: false

        stdout: StdioCollector {
            onStreamFinished: {
                var path = this.text.trim();
                if (findLocalLyrics._reqId === root.currentRequestId && path.length > 0) {
                    findLocalLyrics._found = true;
                    MatusLogger.log("Lrc", "Local lyrics found in subdirs: " + path);
                    root._currentBackend = "Local";
                    root._currentBackendId = path;
                    lrcFile.path = "";
                    lrcFile.path = path;
                }
            }
        }

        onExited: {
            if (findLocalLyrics._reqId === root.currentRequestId && !findLocalLyrics._found) {
                MatusLogger.log("Lrc", "Local recursive find failed. Checking flat path fallback: " + findLocalLyrics._flatPath);
                checkFlatFileExists.path = "";
                checkFlatFileExists.path = findLocalLyrics._flatPath;
            }
        }
    }

    Process {
        id: searchNetEase

        property int _reqId: -1
        property var _meta: null

        stdout: StdioCollector {
            onStreamFinished: {
                if (searchNetEase._reqId !== root.currentRequestId)
                    return;
                try {
                    var res = JSON.parse(this.text);
                    var songs = res.result && res.result.songs ? res.result.songs : [];
                    var bestMatch = null;
                    var inputArtist = String(searchNetEase._meta.artist).toLowerCase();

                    for (var i = 0; i < songs.length; i++) {
                        var sArtist = String(songs[i].artists[0].name).toLowerCase();
                        if (inputArtist.includes(sArtist) || sArtist.includes(inputArtist)) {
                            bestMatch = songs[i];
                            break;
                        }
                    }

                    if (bestMatch) {
                        MatusLogger.log("Lrc", "NetEase match found. ID: " + bestMatch.id + ". Fetching lyrics...");
                        root._currentBackend = "NetEase";
                        root._currentBackendId = String(bestMatch.id);
                        root._fetchNetEaseLyrics(bestMatch.id, searchNetEase._reqId);
                    } else {
                        MatusLogger.log("Lrc", "NetEase no matching artist found. Falling back to LRCLIB.");
                        root._fetchLrclib(searchNetEase._meta, searchNetEase._reqId);
                    }
                } catch (e) {
                    MatusLogger.warn("Lrc", "NetEase search parse error: " + e + ". Falling back to LRCLIB.");
                    root._fetchLrclib(searchNetEase._meta, searchNetEase._reqId);
                }
            }
        }
    }

    Process {
        id: fetchNetEaseLyricsProc

        property int _reqId: -1
        property string _id: ""

        stdout: StdioCollector {
            onStreamFinished: {
                if (fetchNetEaseLyricsProc._reqId !== root.currentRequestId)
                    return;
                try {
                    var res = JSON.parse(this.text);
                    if (res.lrc && res.lrc.lyric) {
                        var lyricText = res.lrc.lyric;
                        var parsed = Lrc.parseLrc(lyricText);
                        if (parsed.length > 0) {
                            MatusLogger.log("Lrc", "NetEase lyrics fetched successfully. Saving to cache.");
                            root._writeCache("NetEase", fetchNetEaseLyricsProc._id, lyricText);
                            root.updateModel(parsed);
                            root.savePrefs();
                            root.loading = false;
                        } else {
                            MatusLogger.log("Lrc", "NetEase lyrics were empty. Falling back to LRCLIB.");
                            var meta = root.getMetadata();
                            if (meta) {
                                root._fetchLrclib(meta, fetchNetEaseLyricsProc._reqId);
                            } else {
                                root.loading = false;
                            }
                        }
                    } else {
                        MatusLogger.log("Lrc", "NetEase response has no lrc field. Falling back to LRCLIB.");
                        var meta = root.getMetadata();
                        if (meta) {
                            root._fetchLrclib(meta, fetchNetEaseLyricsProc._reqId);
                        } else {
                            root.loading = false;
                        }
                    }
                } catch (e) {
                    MatusLogger.warn("Lrc", "NetEase lyrics parse error: " + e + ". Falling back to LRCLIB.");
                    var meta = root.getMetadata();
                    if (meta) {
                        root._fetchLrclib(meta, fetchNetEaseLyricsProc._reqId);
                    } else {
                        root.loading = false;
                    }
                }
            }
        }
    }

    Process {
        id: fetchLrclibProc

        property int _reqId: -1
        property var _meta: null

        stdout: StdioCollector {
            onStreamFinished: {
                if (fetchLrclibProc._reqId !== root.currentRequestId)
                    return;
                try {
                    var res = JSON.parse(this.text);
                    if (res && res.syncedLyrics) {
                        var parsed = Lrc.parseLrc(res.syncedLyrics);
                        if (parsed.length > 0) {
                            MatusLogger.log("Lrc", "LRCLIB synced lyrics found. ID: " + res.id + ". Saving to cache.");
                            root._currentBackend = "LRCLIB";
                            root._currentBackendId = String(res.id);
                            root._writeCache("LRCLIB", String(res.id), res.syncedLyrics);
                            root.updateModel(parsed);
                            root.savePrefs();
                            root.loading = false;
                            return;
                        }
                    }
                    MatusLogger.log("Lrc", "LRCLIB returned no synced lyrics. Falling back to Local.");
                    root._tryLocal(fetchLrclibProc._meta, fetchLrclibProc._reqId);
                } catch (e) {
                    MatusLogger.log("Lrc", "LRCLIB parse failed or 404. Falling back to Local.");
                    root._tryLocal(fetchLrclibProc._meta, fetchLrclibProc._reqId);
                }
            }
        }
    }
}
