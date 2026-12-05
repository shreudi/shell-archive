pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services

// Everything color generation: delegates active recolors, live launcher
// carousel preview dry-runs, scheme type batches, and source color trios
// to the Go daemon (matus) over Unix socket.
Item {
    id: root

    // --- Public API ---

    readonly property var schemeTypes: ["scheme-tonal-spot", "scheme-content", "scheme-expressive", "scheme-fidelity", "scheme-fruit-salad", "scheme-monochrome", "scheme-neutral", "scheme-rainbow", "scheme-vibrant", "scheme-smart"]
    property var schemePreviews: ({})
    property var sourceColors: []

    // Chosen source index for the current wallpaper; 0 = matugen default.
    readonly property int sourceIndex: root.indexFor(root.wallpaperKey)

    property bool indexesSettled: false
    property bool sourceColorsSettled: false
    property bool schemeCacheSettled: false

    // --- Local State ---

    // Cache key: djb2 of the resolved wallpaper path.
    readonly property string wallpaperKey: MatusWallpaperService.hashPath(MatusWallpaperService.resolvedPath())
    readonly property string schemeCacheKey: root.wallpaperKey + "-" + root.sourceIndex

    // Trios are tied to the scheme type (invalidated on change).
    readonly property string trioKey: MatusConfig.wallpaper.matugenType

    // Internal palette file (Theming.qml watches it).
    readonly property string palettePath: MatusWallpaperService.cacheDir + "/colors.json"

    // Live color-preview contract for the launcher carousel.
    readonly property string previewKey: {
        if (!MatusConfig.wallpaper.enabled)
            return ""
        var resolved = MatusWallpaperService.resolvedPath()
        var wp = MatusWallpaperService.previewPath
        var clean = wp.length > 0 ? MatusWallpaperService.cleanPath(wp) : ""
        if (clean.length === 0 || clean === resolved) {
            if (root.previewSourceIndex < 0 || root.previewSourceIndex === root.sourceIndex)
                return ""
            return resolved + "|" + Theming.effectiveMode + "|" + MatusConfig.wallpaper.matugenType + "|" + root.previewSourceIndex
        }
        return clean + "|" + Theming.effectiveMode + "|" + MatusConfig.wallpaper.matugenType + "|" + root.indexFor(MatusWallpaperService.hashPath(clean))
    }

    // Live source-colour dry-run override for the APPLIED wallpaper.
    property int previewSourceIndex: -1

    // Key whose palette is currently live on Theming.
    property string previewDoneKey: ""

    // Set by applyWallpaper (holdPreview): keeps the preview palette on the shell.
    property bool previewHold: false

    // True once matugen has run (startup or apply).
    property bool startupRecolorDone: false

    property var indexes: ({})

    // A recolor requested before the persisted index map lands over the socket;
    // flushed when it does, or on daemon reconnect.
    property bool _recolorQueued: false

    // index (as string) → {"c": {dark, light}, "s": {dark, light}}
    property var sourceTrios: ({})
    property string sourceTriosType: ""

    // --- Public Functions ---

    // Chosen source index for a wallpaper cache key; 0 = matugen default.
    function indexFor(key) {
        var idx = root.indexes[key]
        return typeof idx === "number" ? Math.max(0, Math.min(idx, 4)) : 0
    }

    // Requests daemon to ensure scheme previews for the current wallpaper and source index.
    function ensureSchemePreviews() {
        if (!MatusConfig.wallpaper.enabled)
            return
        MatusDaemonService.send("ensure_scheme_previews", {
            "path": MatusWallpaperService.resolvedPath(),
            "sourceIndex": root.sourceIndex
        })
    }

    // Requests daemon to ensure source colors and trios for the current wallpaper.
    function ensureSourceColors() {
        if (!MatusConfig.wallpaper.enabled)
            return
        MatusDaemonService.send("ensure_source_colors", {
            "path": MatusWallpaperService.resolvedPath(),
            "type": MatusConfig.wallpaper.matugenType
        })
    }

    function schemeSwatchFor(schemeType) {
        var entry = root.schemePreviews[schemeType]
        if (!entry || !entry.p || !entry.c || !entry.s)
            return []
        var m = Theming.currentTheme
        var swatch = [entry.p[m], entry.c[m], entry.s[m]]
        return swatch[0] && swatch[1] && swatch[2] ? swatch : []
    }

    function sourceSwatchFor(index) {
        var src = root.sourceColors[index]
        if (!src)
            return []
        var trio = root.sourceTrios[String(index)]
        if (!trio || !trio.c || !trio.s)
            return [src]
        var m = Theming.currentTheme
        return trio.c[m] && trio.s[m] ? [src, trio.c[m], trio.s[m]] : [src]
    }

    // Persists the override and recolors through the daemon.
    function setSourceIndex(index) {
        if (index === root.sourceIndex)
            return
        var next = Object.assign({}, root.indexes)
        if (index <= 0)
            delete next[root.wallpaperKey]
        else
            next[root.wallpaperKey] = index
        root.indexes = next
        MatusDaemonService.send("set_source_index", {
            "wallpaperKey": root.wallpaperKey,
            "index": index
        })
        MatusLogger.log("Src", "Source color index " + index + " (key " + root.wallpaperKey + ")")
        Theming.recolorRequested()
    }

    // Triggers full recolor via Go daemon; returns false when the send was dropped.
    function recolor() {
        if (!MatusConfig.wallpaper.enabled)
            return false
        // The persisted index map arrives async after boot/reload — reading
        // sourceIndex before it lands would recolor with index 0.
        if (!root.indexesSettled) {
            root._recolorQueued = true
            return true
        }
        var p = MatusWallpaperService.resolvedPath()
        MatusLogger.log("Mat", "Recoloring mode " + Theming.effectiveMode + ": " + p)
        var ok = MatusDaemonService.send("recolor", {
            "path": p,
            "mode": Theming.effectiveMode,
            "type": MatusConfig.wallpaper.matugenType,
            "sourceIndex": root.sourceIndex,
            "oled": Theming.oledMatugenScope
        })
        // Keep the request alive across a daemon reconnect instead of dropping it
        if (!ok)
            root._recolorQueued = true
        return ok
    }

    // Boot recolor waits for config, the daemon, and the persisted source
    // indexes so the palette is generated with the user's override applied.
    // The flag is only consumed once the send actually goes through, and each
    // settled precondition re-kicks this so whichever arrives last triggers it.
    function maybeStartupRecolor() {
        if (root.startupRecolorDone || !MatusConfig.configLoaded || !MatusDaemonService.isConnected || !root.indexesSettled)
            return
        if (root.recolor())
            root.startupRecolorDone = true
    }

    // Keeps Theming's preview palette in sync with previewKey.
    function updatePreviewRun() {
        if (root.previewKey === "") {
            if (root.previewHold)
                return
            root.previewDoneKey = ""
            Theming.setPreviewPalette(null)
            MatusDaemonService.send("clear_preview_recolor")
            return
        }
        if (root.previewKey === root.previewDoneKey)
            return
        var resolved = MatusWallpaperService.resolvedPath()
        var wp = MatusWallpaperService.cleanPath(MatusWallpaperService.previewPath)
        var onApplied = wp.length === 0 || wp === resolved
        var path = onApplied ? resolved : wp
        var idx = onApplied ? root.previewSourceIndex : root.indexFor(MatusWallpaperService.hashPath(wp))

        MatusDaemonService.send("preview_recolor", {
            "path": path,
            "mode": Theming.effectiveMode,
            "type": MatusConfig.wallpaper.matugenType,
            "sourceIndex": idx,
            "oled": Theming.oledMatugenScope
        })
    }

    // Apply-time palette continuity.
    function holdPreview() {
        if (Theming.previewPalette === null)
            return
        root.previewHold = true
        previewHoldTimer.restart()
    }

    function releasePreviewHold() {
        if (!root.previewHold)
            return
        root.previewHold = false
        previewHoldTimer.stop()
        root.updatePreviewRun()
    }

    onPreviewKeyChanged: root.updatePreviewRun()

    onWallpaperKeyChanged: {
        root.previewSourceIndex = -1
        root.sourceColors = []
        root.sourceTrios = ({})
        root.sourceTriosType = ""
        root.sourceColorsSettled = false
        root.schemePreviews = ({})
        root.schemeCacheSettled = false
        root.ensureSourceColors()
        root.ensureSchemePreviews()
    }

    onSchemeCacheKeyChanged: {
        root.schemePreviews = ({})
        root.schemeCacheSettled = false
        root.ensureSchemePreviews()
    }

    onTrioKeyChanged: {
        root.sourceTrios = ({})
        root.sourceTriosType = ""
        root.ensureSourceColors()
    }

    Component.onCompleted: {
        root.maybeStartupRecolor()
        if (MatusDaemonService.isConnected) {
            MatusDaemonService.send("get_source_indexes")
            root.ensureSchemePreviews()
            root.ensureSourceColors()
        }
    }

    // --- Listeners & Timers ---

    Connections {
        function onMessageReceived(type, data) {
            if (!data)
                return
            if (type === "preview_palette") {
                // The daemon outlives shell reloads — an in-flight preview from
                // the previous session must not become this session's palette.
                if (root.previewKey === "")
                    return
                Theming.setPreviewPalette(data)
                root.previewDoneKey = root.previewKey
                return
            }

            if (type === "scheme_previews") {
                if (data.wallpaper === MatusWallpaperService.resolvedPath()) {
                    root.schemePreviews = data.schemes || ({})
                    root.schemeCacheSettled = true
                }
                return
            }

            if (type === "source_colors") {
                if (data.wallpaper === MatusWallpaperService.resolvedPath()) {
                    root.sourceColors = data.colors || []
                    root.sourceTrios = data.trios || ({})
                    root.sourceTriosType = data.type || ""
                    root.sourceColorsSettled = true
                }
                return
            }

            if (type === "source_indexes") {
                root.indexes = data.indexes || ({})
                root.indexesSettled = true
                var queued = root._recolorQueued
                root._recolorQueued = false
                root.maybeStartupRecolor()
                // Unconditional: an applyWallpaper in the boot window sets
                // startupRecolorDone, so this must not key off it
                if (queued)
                    root.recolor()
                return
            }

            if (type === "recolor_done") {
                root.ensureSchemePreviews()
                root.ensureSourceColors()
                return
            }
        }

        target: MatusDaemonService
    }

    Connections {
        function onIsConnectedChanged() {
            if (MatusDaemonService.isConnected) {
                MatusDaemonService.send("get_source_indexes")
                root.maybeStartupRecolor()
                root.ensureSchemePreviews()
                root.ensureSourceColors()
            }
        }

        target: MatusDaemonService
    }

    Connections {
        function onPreviewPathChanged() {
            root.previewSourceIndex = -1
        }

        target: MatusWallpaperService
    }

    Connections {
        function onConfigLoadedChanged() {
            root.maybeStartupRecolor()
        }

        target: MatusConfig
    }

    Connections {
        function onRecolorRequested() {
            root.recolor()
        }

        function onAppliedPaletteChanged() {
            root.releasePreviewHold()
        }

        target: Theming
    }

    Timer {
        id: previewHoldTimer

        interval: 5000
        onTriggered: root.releasePreviewHold()
    }
}
