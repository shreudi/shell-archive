pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Item {
    id: root

    // --- Public API: Configuration Path & Metadata ---

    readonly property string configPath: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/matushell/config.json"
    readonly property bool gamemodeEffectiveDirectScanout: services.gamemode.hyprDirectScanout && services.gamemode.hyprHwCursor && services.gamemode.disableShellOnFullscreen
    readonly property bool configLoaded: configFile._fileLoaded

    // --- Public API: Domain Objects ---

    property JsonObject bar: adapter.bar
    property JsonObject dock: adapter.dock
    property JsonObject appearance: adapter.appearance
    property JsonObject animation: adapter.animation
    property JsonObject wallpaper: adapter.wallpaper
    property JsonObject visualiser: adapter.visualiser
    property JsonObject backgroundWidgets: adapter.backgroundWidgets
    property JsonObject services: adapter.services

    signal configReloadedExternally

    // --- Legacy Key Migration ---

    // Read-through: a legacy flat key moves into bar.widgets.<id> only while
    // the new key still sits at its default (i.e. was never written). One
    // warn when anything actually moved; idempotent across boots.
    function migrateLegacyBarWidgets() {
        let moved = false;
        const w = bar.widgets;
        const c = bar.clock;
        if (w.clock.format === "hh:mm" && c.format !== "hh:mm") {
            w.clock.format = c.format;
            moved = true;
        }
        if (w.clock.showDate === true && c.showDate !== true) {
            w.clock.showDate = c.showDate;
            moved = true;
        }
        if (w.clock.style === "text" && c.style !== "text") {
            w.clock.style = c.style;
            moved = true;
        }
        if (w.clock.pillBackground === false && c.pillBackground !== false) {
            w.clock.pillBackground = c.pillBackground;
            moved = true;
        }
        if (w.clock.pillSide === "right" && c.pillSide !== "right") {
            w.clock.pillSide = c.pillSide;
            moved = true;
        }
        const m = bar.monitors;
        if (w.monitors.showCpu === true && m.showCpu !== true) {
            w.monitors.showCpu = m.showCpu;
            moved = true;
        }
        if (w.monitors.showMemory === true && m.showMemory !== true) {
            w.monitors.showMemory = m.showMemory;
            moved = true;
        }
        if (w.monitors.showTemp === false && m.showTemp !== false) {
            w.monitors.showTemp = m.showTemp;
            moved = true;
        }
        if (w.monitors.showGpu === true && m.showGpu !== true) {
            w.monitors.showGpu = m.showGpu;
            moved = true;
        }
        if (w.monitors.showGpuTemp === true && m.showGpuTemp !== true) {
            w.monitors.showGpuTemp = m.showGpuTemp;
            moved = true;
        }
        if (w.monitors.gpuSelection === 0 && m.gpuSelection !== 0) {
            w.monitors.gpuSelection = m.gpuSelection;
            moved = true;
        }
        if (w.monitors.showValue === false && m.showValue !== false) {
            w.monitors.showValue = m.showValue;
            moved = true;
        }
        if (w.monitors.ringStyle === "filled" && m.ringStyle !== "filled") {
            w.monitors.ringStyle = m.ringStyle;
            moved = true;
        }
        if (w.monitors.pill === false && m.pill !== false) {
            w.monitors.pill = m.pill;
            moved = true;
        }
        if (w.monitors.cpuWarningThreshold === 90 && m.cpuWarningThreshold !== 90) {
            w.monitors.cpuWarningThreshold = m.cpuWarningThreshold;
            moved = true;
        }
        if (w.monitors.memoryWarningThreshold === 95 && m.memoryWarningThreshold !== 95) {
            w.monitors.memoryWarningThreshold = m.memoryWarningThreshold;
            moved = true;
        }
        if (w.monitors.tempWarningThreshold === 80 && m.tempWarningThreshold !== 80) {
            w.monitors.tempWarningThreshold = m.tempWarningThreshold;
            moved = true;
        }
        if (w.monitors.gpuWarningThreshold === 90 && m.gpuWarningThreshold !== 90) {
            w.monitors.gpuWarningThreshold = m.gpuWarningThreshold;
            moved = true;
        }
        if (w.monitors.gpuTempWarningThreshold === 80 && m.gpuTempWarningThreshold !== 80) {
            w.monitors.gpuTempWarningThreshold = m.gpuTempWarningThreshold;
            moved = true;
        }
        if (w.tray.compact === true && bar.trayCompact !== true) {
            w.tray.compact = bar.trayCompact;
            moved = true;
        }
        if (w.tray.clickExpand === false && bar.trayClickExpand !== false) {
            w.tray.clickExpand = bar.trayClickExpand;
            moved = true;
        }
        if (w.tray.iconStyle === 0 && bar.trayIconStyle !== 0) {
            w.tray.iconStyle = bar.trayIconStyle;
            moved = true;
        }
        const v = visualiser;
        if (w.audioVisualiser.pillEnabled === true && v.pillEnabled !== true) {
            w.audioVisualiser.pillEnabled = v.pillEnabled;
            moved = true;
        }
        if (w.audioVisualiser.pillWidth === 104 && v.pillWidth !== 104) {
            w.audioVisualiser.pillWidth = v.pillWidth;
            moved = true;
        }
        if (w.audioVisualiser.pillGain === 2.0 && v.pillGain !== 2.0) {
            w.audioVisualiser.pillGain = v.pillGain;
            moved = true;
        }
        if (moved)
            MatusLogger.warn("Cfg", "Migrated legacy bar.clock/bar.monitors/bar.tray/visualiser.pill keys to bar.widgets.<id> — legacy values are now ignored, edit bar.widgets.* instead");
    }

    // --- Dynamic Hyprland Layer Rules ---

    function updateHyprlandIgnoreAlpha() {
        var ignoreVal = appearance.baseTransparency.toFixed(2);
        var effectiveBlur = appearance.blurEnabled && appearance.baseTransparency > 0;
        var luaScript = "hl.layer_rule({ name = 'matushell-blur', match = { namespace = '^matushell:.*' }, blur = " + (effectiveBlur ? "true" : "false") + " }); ";
        if (effectiveBlur) {
            luaScript += "hl.layer_rule({ name = 'matushell-ignore-alpha', match = { namespace = '^matushell:.*' }, ignore_alpha = " + ignoreVal + " }); ";
        }
        luaScript += "hl.layer_rule({ name = 'matushell-screencorners', match = { namespace = '^matushell:screencorners$' }, blur = false });";
        luaScript += "hl.layer_rule({ name = 'matushell-snip', match = { namespace = '^matushell:snip$' }, blur = false });";
        luaScript += "hl.layer_rule({ name = 'matushell-bgwidgets', match = { namespace = '^matushell:bgwidgets$' }, blur = false });";
        Quickshell.execDetached(["hyprctl", "eval", luaScript]);
    }

    onConfigLoadedChanged: if (configLoaded) {
        updateHyprlandIgnoreAlpha();
        migrateLegacyBarWidgets();
    }

    Connections {
        function onRawEvent(event) {
            if (event.name === "configreloaded" && root.configLoaded) {
                root.updateHyprlandIgnoreAlpha();
            }
        }

        target: Hyprland
    }

    Connections {
        function onBaseTransparencyChanged() {
            if (root.configLoaded)
                root.updateHyprlandIgnoreAlpha();
        }
        function onBlurEnabledChanged() {
            if (root.configLoaded)
                root.updateHyprlandIgnoreAlpha();
        }

        target: adapter.appearance
    }

    // --- Persistence & File Synchronization ---

    Timer {
        id: blockReloadTimer

        interval: 500
        repeat: false
    }

    Timer {
        id: manualReloadTimer

        interval: 100
        repeat: false
        onTriggered: {
            configFile.reload();
            root.configReloadedExternally();
        }
    }

    FileView {
        id: configFile

        property bool _fileLoaded: false

        path: root.configPath
        watchChanges: true
        blockLoading: true
        onFileChanged: {
            if (!blockReloadTimer.running) {
                manualReloadTimer.restart();
            }
        }
        onLoaded: {
            _fileLoaded = true;
        }
        onAdapterUpdated: {
            if (_fileLoaded) {
                blockReloadTimer.restart();
                writeAdapter();
            }
        }
        onLoadFailed: function (error) {
            if (error === FileViewError.FileNotFound) {
                if (!_fileLoaded) {
                    _fileLoaded = true;
                    writeAdapter();
                }
            }
        }

        JsonAdapter {
            id: adapter

            property JsonObject bar: JsonObject {
                property int height: 38
                property string mode: "connected"
                property string connectedShape: "hugging"
                property int connectedFrameThickness: 10
                property string autoHide: "off"
                // Widget group mode: "pills" (today's floating pills), "grouped"
                // (seam-merged), "segmented" (boxed + 1px border), "none" (bare)
                property string groupStyle: "pills"
                property int width: 80
                property int floatTopMargin: 0
                property int floatRadius: 0
                property int floatBottomMargin: 0
                property bool trayCompact: true
                property bool trayClickExpand: false
                property int trayIconStyle: 0
                property var leftLayout: ["osIcon", "workspaces", "verticalSpacer", "mediaPlayer", "settingsToggle", "wallpaperToggle", "colorPicker"]
                property var middleLayout: ["audioVisualiser", "clock", "audioVisualiser"]
                property var rightLayout: ["systemTray", "dotSpacer", "systemMonitor", "dotSpacer", "controlCenterToggle", "powerProfileToggle", "notificationToggle"]

                // Structured per-widget config map. Legacy flat keys (bar.clock.*,
                // bar.monitors.*, bar.tray*, visualiser.pill*) are read-through
                // migrated once on load; Hub writes only these.
                property JsonObject widgets: JsonObject {
                    property JsonObject clock: JsonObject {
                        property string format: "hh:mm"
                        property bool showDate: true
                        property string style: "text"
                        property bool pillBackground: false
                        property string pillSide: "right"
                    }

                    property JsonObject monitors: JsonObject {
                        property bool showCpu: true
                        property bool showMemory: true
                        property bool showTemp: false
                        property bool showGpu: true
                        property bool showGpuTemp: true
                        property int gpuSelection: 0
                        property bool showValue: false
                        property string ringStyle: "filled"
                        property bool pill: false
                        property int cpuWarningThreshold: 90
                        property int memoryWarningThreshold: 95
                        property int tempWarningThreshold: 80
                        property int gpuWarningThreshold: 90
                        property int gpuTempWarningThreshold: 80
                    }

                    property JsonObject tray: JsonObject {
                        property bool compact: true
                        property bool clickExpand: false
                        property int iconStyle: 0
                    }

                    property JsonObject audioVisualiser: JsonObject {
                        property bool pillEnabled: true
                        property int pillWidth: 104
                        property real pillGain: 2.0
                    }
                }

                property JsonObject clock: JsonObject {
                    property string format: "hh:mm"
                    property bool showDate: true
                    property string style: "text"
                    property bool pillBackground: false
                    property string pillSide: "right"
                }

                property JsonObject monitors: JsonObject {
                    property bool showCpu: true
                    property bool showMemory: true
                    property bool showTemp: false
                    property bool showGpu: true
                    property bool showGpuTemp: true
                    property int gpuSelection: 0
                    property bool showValue: false
                    property string ringStyle: "filled"
                    property bool pill: false
                    property int cpuWarningThreshold: 90
                    property int memoryWarningThreshold: 95
                    property int tempWarningThreshold: 80
                    property int gpuWarningThreshold: 90
                    property int gpuTempWarningThreshold: 80
                }

                // Gate connected frame thickness to (2-10) range with logging if out of range
                onConnectedFrameThicknessChanged: {
                    const clamped = Math.max(2, Math.min(10, connectedFrameThickness));
                    if (clamped !== connectedFrameThickness) {
                        MatusLogger.error("Cfg", "bar.connectedFrameThickness " + connectedFrameThickness + " out of range (2-10), clamped to " + clamped);
                        connectedFrameThickness = clamped;
                    }
                }
            }

            property JsonObject dock: JsonObject {
                property bool pinned: false
                property var pinnedApps: ["firefox", "kitty", "org.gnome.Nautilus"]
                property bool enabled: true
                property int iconStyle: 0
                property bool showPinButton: true
                property bool showLauncherButton: true
                property bool previewEnabled: true
                // Base icon size in px before paddingMultiplier
                property int iconSize: 35
                // "connected": merges into the bottom screen edge; "float": rounded capsule lifted by floatBottomMargin
                property string mode: "connected"
                property int floatBottomMargin: 10
                property int floatRadius: 20
                // Hover preview: "connected" merges into the dock top edge; "float" is a detached rounded card
                property string previewMode: "connected"

                // Clamp hand-edited values to the Hub stepper ranges with logging if out of range
                onIconSizeChanged: {
                    const clamped = Math.max(20, Math.min(60, iconSize));
                    if (clamped !== iconSize) {
                        MatusLogger.error("Cfg", "dock.iconSize " + iconSize + " out of range (20-60), clamped to " + clamped);
                        iconSize = clamped;
                    }
                }

                onFloatBottomMarginChanged: {
                    const clamped = Math.max(0, Math.min(30, floatBottomMargin));
                    if (clamped !== floatBottomMargin) {
                        MatusLogger.error("Cfg", "dock.floatBottomMargin " + floatBottomMargin + " out of range (0-30), clamped to " + clamped);
                        floatBottomMargin = clamped;
                    }
                }

                onFloatRadiusChanged: {
                    const clamped = Math.max(0, Math.min(30, floatRadius));
                    if (clamped !== floatRadius) {
                        MatusLogger.error("Cfg", "dock.floatRadius " + floatRadius + " out of range (0-30), clamped to " + clamped);
                        floatRadius = clamped;
                    }
                }
            }

            property JsonObject appearance: JsonObject {
                property int fontScale: 5
                property int paddingScale: 5
                property int spacingScale: 5
                property int radiusScale: 5
                property bool dndEnabled: false
                property bool blurEnabled: true
                property bool shadowsEnabled: true
                property bool notifFullscreenPopups: false
                property bool showCriticalAlways: true
                property int screenCornerMode: 2
                property int screenCornerRadius: 23
                property real lockTransparency: 0.85
                property real baseTransparency: 1.0
                property real layerTransparency: 1.0
                property string popoutMode: "connected"
                property int wsMinCount: 3
                property string wsStyle: "material"
                property string osIconMode: "auto"
                property string osIconPath: ""
                property bool osIconTint: false
            }

            property JsonObject animation: JsonObject {
                property bool overshootEnabled: true
                property int speedScale: 100
                property int overshootStrength: 100
            }

            property JsonObject wallpaper: JsonObject {
                property bool enabled: true
                property string path: ""
                property var directories: []
                property string transition: "random"
                property bool parallaxEnabled: true
                property real parallaxZoom: 1.07
                property bool parallaxExtraZoom: false
                property real parallaxExtraZoomAmount: 1.05
                property string generator: ""
                property bool useCustomGenerator: false
                property string colorScheme: "smart"
                property string matugenType: "scheme-smart"
            }

            property JsonObject visualiser: JsonObject {
                property bool enabled: true
                property string source: "auto"
                property int bars: 60
                property int fps: 60
                property real gain: 2.0
                property bool autoHideDock: false
                property string style: "wave"
                property string color: "primary"
                property int rounding: 6
                property int spacing: 4
                property bool opensMediaPlayer: false
                property bool pillEnabled: true
                property int pillWidth: 104
                property real pillGain: 2.0
            }

            property JsonObject backgroundWidgets: JsonObject {
                property JsonObject clock: JsonObject {
                    property JsonObject analog: JsonObject {
                        property bool enabled: true
                        property real x: 194
                        property real y: 144
                        property JsonObject cookie: JsonObject {
                            property string shape: "Cookie7Sided"
                            property string dialNumberStyle: "numbers"
                            property string hourHandStyle: "classic"
                            property string minuteHandStyle: "classic"
                            property string secondHandStyle: "classic"
                            property string dateStyle: "bubble"
                            property bool timeIndicators: false
                            property bool constantlyRotate: false
                        }
                    }

                    property JsonObject digital: JsonObject {
                        property bool enabled: false
                        property string style: "pixel"
                        property real x: 0
                        property real y: 0
                        property JsonObject pixel: JsonObject {
                            property string orientation: "vertical"
                            property bool hour12: false
                            property string softColor: "primary"
                            property string boldColor: "inverseSurface"
                            property string font: "gsans"
                        }
                        property JsonObject stacked: JsonObject {
                            property bool hour12: false
                            property bool showDate: true
                            property string timeColor: "primary"
                            property string labelColor: "surface"
                            property string alignment: "left"
                            property string fontWeight: "medium"
                            property string labelFontWeight: "light"
                            property int fontSize: 84
                            property int labelFontSize: 42
                        }
                    }
                }

                property JsonObject atAGlance: JsonObject {
                    property bool enabled: false
                    property real x: 64
                    property real y: 64
                    property bool showGreeting: true
                    property bool showDate: true
                    property bool showQuote: true
                    property bool showWeather: true
                    property bool showMedia: true
                    property real customWidth: 0
                    property string alignment: "left"
                    property int fontSize: 24
                    property string greetingColor: "primary"
                    property string dateColor: "surface"
                    property string contentColor: "surface"
                }

                property JsonObject weather: JsonObject {
                    property bool enabled: false
                    property string style: "pill"
                    property JsonObject card: JsonObject {
                        property real x: 0
                        property real y: 0
                        property string sizeMode: "1x3"
                        property bool expanded: false
                        property string backgroundColor: "primaryContainer"
                        property string accentColor: "primary"
                    }

                    property JsonObject pill: JsonObject {
                        property real x: 0
                        property real y: 0
                        property string backgroundColor: "surface"
                        property string accentColor: "primary"
                    }
                }
            }

            property JsonObject services: JsonObject {
                property JsonObject idle: JsonObject {
                    property bool lockEnabled: true
                    property int lockTimeout: 180
                    property bool screenOffEnabled: true
                    property int screenOffTimeout: 300
                    property bool suspendEnabled: true
                    property int suspendTimeout: 600
                    property bool lockBeforeSleep: true
                }

                property JsonObject nightLight: JsonObject {
                    property bool enabled: false
                    property bool autoSchedule: true
                    property int nightTemp: 4500
                    property int dayTemp: 6500
                    property string nightTime: "18:00"
                    property string dayTime: "06:00"
                }

                property JsonObject recording: JsonObject {
                    property int fps: 0
                    property string quality: "very_high"
                    property int bitrate: 0
                    property string tune: "quality"
                }

                property JsonObject weather: JsonObject {
                    property string location: ""
                    property string iconSide: "left"
                }

                property JsonObject gamemode: JsonObject {
                    property bool dnd: true
                    property bool keepAwake: true
                    property bool disableShellOnFullscreen: true
                    property bool cavaDisable: true
                    property bool wallpaperDisable: true
                    property bool hyprAnimations: true
                    property bool hyprBlur: true
                    property bool hyprShadows: true
                    property bool hyprOpaque: true
                    property bool hyprTearing: true
                    property bool hyprDirectScanout: true
                    property bool hyprHwCursor: true
                    property bool hyprGapsRounding: true
                }
            }
        }
    }
}
