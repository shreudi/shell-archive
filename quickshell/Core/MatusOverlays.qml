pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Services

// Cross-module coordination hub for the unified shell. Four concerns:
//   1. REGISTRY — content modules publish themselves here during construction
//      (Component.onCompleted); parents and siblings read the references back
//      (e.g. ReservationWindows reads barContent, ShellBackgrounds reads
//      activeOverlay to render the popout background).
//   2. TOGGLE SIGNALS — bar widgets and GlobalShortcuts emit; ShellOverlays /
//      DrawersContent consume. Emitters never hold overlay references.
//   3. HELPERS — fullscreen detection shared by all shell surfaces.
//   4. LIFECYCLE — overlay lifecycle registry: warm-panel flush/evict policy
//      (macro-transition flushes, shared idle eviction timer).
Singleton {
    id: root

    // --- Registry (written by content modules, read by shell hosts) ---
    property int activePopups: 0
    property var barContent: null
    property var drawersContent: null
    property var systemTrayPopup: null
    property var activeOverlay: null

    // ponytail: composite readiness gate. Visible shell surfaces wait on this
    // before revealing, eliminating the default-config -> saved-config snap at
    // boot. Colors are valid from frame 1 (baked Theming defaults), so only
    // config + both content modules need to be ready.
    readonly property bool shellReady: MatusConfig.configLoaded && barContent !== null && drawersContent !== null

    // --- Overlay Lifecycle Registry ---
    // Warm-panel lifecycle policy, centralized here like DMS's PopoutService
    // (flush on macro transitions). Entries: key -> { loader, warm, interval };
    // written by hosts at Component.onCompleted. One shared eviction timer
    // preserves matushell's inactivity guarantee (performance.md §12) — DMS has
    // none (warm until lock). Wrapper inactivity timers shadow-run until the
    // loader migration deletes them; both flush paths are idempotent.
    property int evictionInterval: 300000

    property var registry: ({})

    property var lastUsed: ({})

    property int warmCount: 0

    // --- Toggle Signals (emitted by widgets + shortcuts, consumed by hosts) ---
    signal toggleSystemTray(var anchorWidget, var trayItemData)
    signal toggleMediaPlayer(var anchorWidget)
    signal toggleDashboard(var view, var anchorWidget)
    signal toggleActiveWindow(var anchorWidget)
    signal toggleControlCenter
    signal togglePowerMenu
    signal toggleNotifPanel
    signal togglePowerProfile(var anchorWidget)
    signal toggleSystemMonitor
    signal toggleLauncher
    signal toggleWallpaperPicker
    signal toggleHub
    signal toggleWidgetSettings
    signal pickColor
    signal snipRequested(int mode)
    signal recordRequested(int mode)
    signal recordFullscreenNow
    signal showTextOsd(string icon, string text)
    signal flushOverlays

    // --- Helpers ---
    // workspace.active is always false for special workspaces, so visibility
    // comes from lastIpcObject.specialWorkspace, kept fresh by the wiring below.
    function isMonitorFullscreen(monitor) {
        if (!monitor)
            return false;

        const sp = monitor.lastIpcObject ? monitor.lastIpcObject.specialWorkspace : null;
        const visibleSpecialName = (sp && sp.name) ? sp.name : "";

        return Hyprland.workspaces.values.some(function (workspace) {
            if (!workspace.monitor || workspace.monitor.name !== monitor.name)
                return false;

            const isVisible = workspace.active || (visibleSpecialName !== "" && workspace.name === visibleSpecialName);
            if (!isVisible)
                return false;

            return workspace.toplevels.values.some(function (toplevel) {
                if (!toplevel)
                    return false;

                // Hyprland fullscreen enum: 0 none, 1 maximized, 2 fullscreen
                // Only mode 2 true fullscreen hides.
                const isWaylandFs = Boolean(toplevel.wayland && toplevel.wayland.fullscreen);
                const fs = toplevel.lastIpcObject ? toplevel.lastIpcObject.fullscreen : 0;
                const isIpcFs = fs === true || fs === 2; // legacy Hyprland reported a boolean

                return isWaylandFs || isIpcFs;
            });
        });
    }

    function registerOverlay(key, loader, warm, interval) {
        const entries = registry;
        const wasWarm = entries[key] && entries[key].warm;
        if (warm && !wasWarm)
            warmCount++;
        else if (!warm && wasWarm)
            warmCount--;
        entries[key] = {
            "loader": loader,
            "warm": warm,
            "interval": interval > 0 ? interval : evictionInterval,
            "pendingMethod": "",
            "pendingArgs": null
        };
        registry = entries;
        touchOverlay(key);
    }

    function unregisterOverlay(key) {
        const entries = registry;
        if (entries[key] && entries[key].warm)
            warmCount--;
        delete entries[key];
        registry = entries;
    }

    // Freshness stamp: set on open (requestOverlay) and refreshed by the
    // eviction tick while open, so eviction measures idle time like the
    // wrapper timers do (interval from last open/close, not from first open).
    function touchOverlay(key) {
        const stamps = lastUsed;
        stamps[key] = Date.now();
        lastUsed = stamps;
    }

    function flushOverlay(key) {
        const entry = registry[key];
        if (entry && entry.loader) {
            if (entry.loader.active && (!entry.loader.item || !entry.loader.item.isOpen))
                entry.loader.active = false;
        }
    }

    function flushWarmOverlays() {
        for (const key in registry)
            if (registry[key].warm)
                flushOverlay(key);
    }

    // Registry dispatch for toggle sites: touches the freshness stamp, then
    // toggles via the loader (methodName/args forwarded to deep-link).
    function requestOverlay(key, methodName, args) {
        const entry = registry[key];
        if (!entry || !entry.loader)
            return;
        touchOverlay(key);
        if (entry.loader.item) {
            const method = methodName || "toggle";
            if (typeof entry.loader.item[method] === "function")
                entry.loader.item[method].apply(entry.loader.item, args || []);
        } else {
            entry.pendingMethod = methodName || "toggle";
            entry.pendingArgs = args || null;
            entry.loader.active = true;
            // Window-hosting LazyLoaders create synchronously on activation, so
            // a pending toggle dispatches right away; async Loaders report in
            // via their onLoaded handler.
            notifyLoaded(key);
        }
    }

    function notifyLoaded(key) {
        const entry = registry[key];
        if (!entry || !entry.loader || !entry.loader.item)
            return;
        if (entry.pendingMethod !== "") {
            const method = entry.pendingMethod;
            const args = entry.pendingArgs;
            entry.pendingMethod = "";
            entry.pendingArgs = null;
            if (typeof entry.loader.item[method] === "function")
                entry.loader.item[method].apply(entry.loader.item, args || []);
        }
    }

    function evictStaleOverlays() {
        const now = Date.now();
        for (const key in registry) {
            const entry = registry[key];
            if (!entry.warm || !entry.loader || !entry.loader.active)
                continue;
            const item = entry.loader.item;
            if (item && item.isOpen) {
                touchOverlay(key);
                continue;
            }
            if (now - (lastUsed[key] || 0) >= entry.interval) {
                MatusLogger.log("Ovl", "Evicting idle warm overlay: " + key);
                flushOverlay(key);
            }
        }
    }

    // Macro-transition flush policy: sleep / lock / screen-off / explicit
    // flushOverlays clear warm panels + heap; bar-position change closes the
    // open overlay and flushes without gc (gc() stays macro-only, §12).
    onFlushOverlays: {
        flushWarmOverlays();
        gc();
    }

    // Keeps lastIpcObject.specialWorkspace fresh for isMonitorFullscreen.
    // Load-bearing do not move behind a lazy component.
    Connections {
        function onRawEvent(event) {
            if (event.name === "activespecial" || event.name === "activespecialv2") {
                specialWsRefresh.schedule();
            } else if (["fullscreen", "fullscreenstate", "minimize", "changefloatingmode", "pin", "openwindow", "closewindow", "movewindow"].includes(event.name)) {
                toplevelsRefresh.schedule();
            }
        }

        target: Hyprland
    }

    MatusDebounce {
        id: specialWsRefresh

        interval: 150
        onTriggered: {
            Hyprland.refreshMonitors();
            Hyprland.refreshWorkspaces();
        }
    }

    // make sure to always keep toplevels up to date, so that isMonitorFullscreen can be accurate
    // and not stale leaving it stuck in fullscreen state
    MatusDebounce {
        id: toplevelsRefresh

        interval: 150
        onTriggered: Hyprland.refreshToplevels()
    }

    // Macro-transition flush consumers (handlers above own the policy; these
    // Connections are the triggers) + the shared eviction tick, which is
    // zero-cost while no warm entries are registered.
    Connections {
        function onSleepRequested() {
            root.flushWarmOverlays();
            gc();
        }

        function onLockRequested() {
            root.flushWarmOverlays();
            gc();
        }

        function onScreenIsOffChanged() {
            if (MatusIdleService.screenIsOff) {
                root.flushWarmOverlays();
                gc();
            }
        }

        target: MatusIdleService
    }

    Connections {
        function onPositionChanged() {
            if (root.activeOverlay)
                root.activeOverlay.close();
            root.flushWarmOverlays();
        }

        target: MatusConfig.bar
    }

    Timer {
        id: evictionTimer

        interval: 60000
        repeat: true
        running: root.warmCount > 0
        onTriggered: root.evictStaleOverlays()
    }
}
