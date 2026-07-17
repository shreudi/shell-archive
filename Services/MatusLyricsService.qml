pragma Singleton
pragma ComponentBehavior: Bound

import "lrcparser.js" as Lrc
import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import qs.Core

Item {
    id: root

    property var player: MatusMprisService.activePlayer
    property int currentIndex: -1
    property bool loading: false
    property bool isManualSeeking: false
    property bool lyricsVisible: MatusConfig.lyricsVisible
    property string backend: "Local"
    property string preferredBackend: MatusConfig.lyricsBackend
    property real currentSongId: 0
    property string loadedLocalFile: ""
    property real offset: 0
    property int currentRequestId: 0
    property var lyricsMap: ({})

    readonly property string _configBase: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation).toString().replace(/^file:\/\//, "")
    readonly property string lyricsDir: _configBase + "/Matushell/lyrics"
    readonly property string lyricsMapFile: lyricsDir + "/lyrics_map.json"

    readonly property alias model: lyricsModel
    readonly property alias candidatesModel: fetchedCandidatesModel

    function getMetadata() {
        if (!player || !player.metadata)
            return null

        var artist = player.metadata["xesam:artist"]
        var title = player.metadata["xesam:title"]
        if (Array.isArray(artist))
            artist = artist.join(", ")

        return {
            artist: artist || "Unknown",
            title: title || "Unknown"
        }
    }

    function _metaKey(meta) {
        return meta.artist + " - " + meta.title
    }

    function savePrefs() {
        var meta = getMetadata()
        if (!meta)
            return

        var key = _metaKey(meta)
        var existing = root.lyricsMap[key] || {}
        root.lyricsMap[key] = {
            offset: root.offset,
            backend: root.backend,
            neteaseId: existing.neteaseId || null
        }
        root.lyricsMap = root.lyricsMap
        var jsonStr = JSON.stringify(root.lyricsMap).replace(/'/g, "'\\''")
        saveLyricsMap.command = ["sh", "-c", "mkdir -p '" + root.lyricsDir + "' && echo '" + jsonStr + "' > '" + root.lyricsMapFile + "'"]
        saveLyricsMap.running = true
    }

    function toggleVisibility() {
        MatusConfig.lyricsVisible = !MatusConfig.lyricsVisible
        if (MatusConfig.lyricsVisible)
            loadLyrics()
    }

    function loadLyrics() {
        loadDebounce.restart()
    }

    function _doLoadLyrics() {
        var meta = getMetadata()
        if (!meta) {
            lyricsModel.clear()
            root.currentIndex = -1
            return
        }

        loading = true
        lyricsModel.clear()
        currentIndex = -1
        root.currentSongId = 0
        root.currentRequestId++
        var requestId = root.currentRequestId

        var key = _metaKey(meta)
        var saved = root.lyricsMap[key]
        root.offset = saved ? saved.offset : 0.0

        if (root.preferredBackend === "NetEase") {
            root.backend = "NetEase"
            fetchNetEase(meta.title, meta.artist, requestId)
            return
        }

        if (root.preferredBackend === "Local") {
            root.backend = "Local"
            _searchLocalFiles(meta.artist, meta.title, requestId)
            return
        }

        // Auto mode: try local first, then fall back to NetEase
        root.backend = "Local"
        _searchLocalFiles(meta.artist, meta.title, requestId)
    }

    function _searchLocalFiles(artist, title, requestId) {
        var cleanDir = lyricsDir.replace(/\/$/, "")
        var flatPath = cleanDir + "/" + artist + " - " + title + ".lrc"
        var escapedArtist = String(artist).replace(/'/g, "'\\''")
        var escapedTitle = String(title).replace(/'/g, "'\\''")
        findLyricsInSubdirs.command = ["sh", "-c", "find '" + cleanDir + "' -type f -iname '*" + escapedArtist + "*" + escapedTitle + "*.lrc' | head -n 1"]
        findLyricsInSubdirs.requestId = requestId
        findLyricsInSubdirs.running = true
        lrcFile.path = ""
        lrcFile.path = flatPath
    }

    function updateModel(parsedArray) {
        root.currentIndex = -1
        lyricsModel.clear()
        for (var i = 0; i < parsedArray.length; i++)
            lyricsModel.append({
                time: parsedArray[i].time,
                lyricLine: parsedArray[i].text
            })
    }

    function fallbackToOnline() {
        var meta = getMetadata()
        if (!meta)
            return

        fetchNetEase(meta.title, meta.artist, root.currentRequestId)
    }

    function _searchNetEase(title, artist, reqId, onResults) {
        var query = encodeURIComponent(title + " " + artist).replace(/'/g, "%27")
        var url = "https://music.163.com/api/search/get?s=" + query + "&type=1&limit=5"
        var headers = "User-Agent: Mozilla/5.0 (X11; Linux x86_64; rv:120.0) Gecko/20100101 Firefox/120.0\r\nReferer: https://music.163.com/"
        searchNetEase.command = ["sh", "-c", "curl -s -H '" + headers + "' '" + url + "'"]
        searchNetEase._reqId = reqId
        searchNetEase._onResults = onResults
        searchNetEase.running = true
    }

    function fetchNetEaseCandidates(title, artist, reqId) {
        _searchNetEase(title, artist, reqId, function(songs) {})
    }

    function fetchNetEase(title, artist, reqId) {
        _searchNetEase(title, artist, reqId, function(songs) {
            var bestMatch = null
            var inputArtist = String(artist).toLowerCase()
            for (var i = 0; i < songs.length; i++) {
                var sArtist = String(songs[i].artists[0].name).toLowerCase()
                if (inputArtist.includes(sArtist) || sArtist.includes(inputArtist)) {
                    bestMatch = songs[i]
                    break
                }
            }
            if (!bestMatch) {
                loading = false
                return
            }

            var key = artist + " - " + title
            root.lyricsMap[key] = {
                offset: root.lyricsMap[key] ? root.lyricsMap[key].offset : 0.0,
                backend: "NetEase",
                neteaseId: bestMatch.id
            }
            root.currentSongId = bestMatch.id
            savePrefs()
            fetchNetEaseLyrics(bestMatch.id, reqId)
        })
    }

    function fetchNetEaseLyrics(id, reqId) {
        var url = "https://music.163.com/api/song/lyric?id=" + id + "&lv=1&kv=1&tv=-1"
        fetchLyricsProc.command = ["sh", "-c", "curl -s '" + url + "'"]
        fetchLyricsProc._reqId = reqId
        fetchLyricsProc.running = true
    }

    function selectCandidate(songId) {
        var meta = getMetadata()
        if (!meta)
            return

        root.backend = "NetEase"
        root.currentSongId = songId
        var key = _metaKey(meta)
        root.lyricsMap[key] = {
            offset: root.lyricsMap[key] ? root.lyricsMap[key].offset : 0.0,
            neteaseId: songId
        }
        savePrefs()
        fetchNetEaseLyrics(songId, currentRequestId)
    }

    function updatePosition() {
        if (isManualSeeking || loading || !player || lyricsModel.count === 0)
            return

        var pos = player.position - root.offset
        var newIdx = -1
        for (var i = lyricsModel.count - 1; i >= 0; i--) {
            if (pos >= lyricsModel.get(i).time - 0.1) {
                newIdx = i
                break
            }
        }
        if (newIdx !== currentIndex)
            root.currentIndex = newIdx
    }

    function jumpTo(index, time) {
        root.isManualSeeking = true
        root.currentIndex = index
        if (player)
            player.position = time + root.offset + 0.01

        seekTimer.restart()
    }

    ListModel {
        id: lyricsModel
    }

    ListModel {
        id: fetchedCandidatesModel
    }

    Timer {
        interval: 100
        running: player ? player.isPlaying : false
        repeat: true
        onTriggered: updatePosition()
    }

    Timer {
        id: seekTimer

        interval: 500
        onTriggered: root.isManualSeeking = false
    }

    Timer {
        id: fallbackTimer

        interval: 200
        onTriggered: {
            if (lyricsModel.count === 0) {
                root.backend = "NetEase"
                fallbackToOnline()
            }
        }
    }

    Timer {
        id: loadDebounce

        interval: 50
        onTriggered: root._doLoadLyrics()
    }

    Connections {
        function onActivePlayerChanged() {
            root.player = MatusMprisService.activePlayer
            loadLyrics()
        }

        target: MatusMprisService
    }

    Connections {
        function onMetadataChanged() {
            loadLyrics()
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
                root.lyricsMap = JSON.parse(text())
            } catch (e) {
                root.lyricsMap = {}
            }
        }
    }

    FileView {
        id: lrcFile

        printErrors: false
        onLoaded: {
            fallbackTimer.stop()
            var parsed = Lrc.parseLrc(text())
            if (parsed.length > 0) {
                root.backend = "Local"
                root.loadedLocalFile = path
                updateModel(parsed)
                loading = false
            } else if (root.preferredBackend !== "Local") {
                root.backend = "NetEase"
                fallbackToOnline()
            } else {
                loading = false
            }
        }
    }

    Process {
        id: saveLyricsMap

        command: ["sh", "-c", "true"]
    }

    Process {
        id: findLyricsInSubdirs

        property int requestId: -1
        property bool foundFile: false

        stdout: StdioCollector {
            onStreamFinished: {
                var data = this.text.trim()
                if (findLyricsInSubdirs.requestId === root.currentRequestId && data.length > 0) {
                    findLyricsInSubdirs.foundFile = true
                    fallbackTimer.stop()
                    root.loadedLocalFile = data
                    lrcFile.path = ""
                    lrcFile.path = data
                }
            }
        }

        onExited: {
            if (requestId === root.currentRequestId && !foundFile && root.preferredBackend === "Auto") {
                if (lyricsModel.count === 0)
                    fallbackTimer.restart()
            }
            foundFile = false
        }
    }

    Process {
        id: searchNetEase

        property int _reqId: -1
        property var _onResults: null

        stdout: StdioCollector {
            onStreamFinished: {
                if (searchNetEase._reqId !== root.currentRequestId)
                    return

                try {
                    var res = JSON.parse(this.text)
                    var songs = res.result && res.result.songs ? res.result.songs : []

                    fetchedCandidatesModel.clear()
                    for (var i = 0; i < songs.length; i++)
                        fetchedCandidatesModel.append({
                            id: songs[i].id,
                            title: songs[i].name || "Unknown Title",
                            artist: songs[i].artists ? songs[i].artists.map(function(a) {
                                return a.name
                            }).join(", ") : "Unknown Artist"
                        })

                    if (searchNetEase._onResults)
                        searchNetEase._onResults(songs)
                } catch (e) {
                    MatusLogger.warn("Lyrics", "NetEase search parse error: " + e)
                    loading = false
                }
            }
        }
    }

    Process {
        id: fetchLyricsProc

        property int _reqId: -1

        stdout: StdioCollector {
            onStreamFinished: {
                if (fetchLyricsProc._reqId !== root.currentRequestId)
                    return

                try {
                    var res = JSON.parse(this.text)
                    if (res.lrc && res.lrc.lyric) {
                        updateModel(Lrc.parseLrc(res.lrc.lyric))
                        loading = false
                    } else {
                        loading = false
                    }
                } catch (e) {
                    MatusLogger.warn("Lyrics", "NetEase lyrics parse error: " + e)
                    loading = false
                }
            }
        }
    }
}
