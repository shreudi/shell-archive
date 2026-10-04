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

    // --- Dynamic Hyprland Layer Rules ---

    function updateHyprlandIgnoreAlpha() {
        var isTransparent = appearance.baseTransparency > 0 && appearance.baseTransparency < 1.0;
        var effectiveBlur = appearance.blurEnabled && isTransparent;
        var ignoreVal = Math.max(0, appearance.baseTransparency - 0.03).toFixed(2);
        var luaScript = "hl.layer_rule({ name = 'matushell-blur', match = { namespace = '^matushell:.*' }, blur = " + (effectiveBlur ? "true" : "false") + " }); ";
        if (effectiveBlur) {
            luaScript += "hl.layer_rule({ name = 'matushell-ignore-alpha', match = { namespace = '^matushell:.*' }, ignore_alpha = " + ignoreVal + " }); ";
        }
        luaScript += "hl.layer_rule({ name = 'matushell-nonblur', match = { namespace = '^matushell:(reservation|wallpaper|screencorners|bgwidgets|snip|colorpicker)$' }, blur = false });";
        Quickshell.execDetached(["hyprctl", "eval", luaScript]);
    }

    onConfigLoadedChanged: if (configLoaded)
        updateHyprlandIgnoreAlpha()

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
                property int height: 40
                property int pillHeight: 32
                property int iconButtonSize: 30
                property string iconStyle: "material"
                property int groupPillSpacing: 6
                property int groupNoneSpacing: 4
                property string position: "top"
                property string mode: "float"
                property string floatStyle: "free"
                property string islandStyle: "pill"
                property string connectedShape: "hugging"
                property int connectedFrameThickness: 2
                property string autoHide: "smart"
                property bool shadow: false
                property int shadowStrength: 85
                property string groupStyle: "pills"
                property bool unifyGroupStyle: true
                property string leftGroupStyle: "pills"
                property string middleGroupStyle: "pills"
                property string rightGroupStyle: "pills"
                property string groupColor: "primaryContainer"
                property bool unifyGroupColors: true
                property string leftGroupColor: "primaryContainer"
                property string middleGroupColor: "primaryContainer"
                property string rightGroupColor: "primaryContainer"
                property int width: 88
                property int floatTopMargin: 16
                property int floatSideMargin: 16
                property int floatRadius: 16
                property int floatBottomMargin: 0
                property var leftLayout: ["osIcon", "workspaces", "mediaPlayer", "wallpaperToggle", "colorPicker", "notes", "powerMenuToggle"]
                property var middleLayout: ["audioVisualiser", "clock", "weather", "audioVisualiser"]
                property var rightLayout: ["systemTray", "settingsToggle", "systemMonitor", "controlCenterToggle", "powerProfileToggle", "notificationToggle"]

                // Structured per-widget config map; Hub writes only these.
                property JsonObject widgets: JsonObject {
                    property JsonObject clock: JsonObject {
                        property string format: "hh:mm"
                        property bool showDate: true
                        property string style: "material"
                        property string pillSide: "left"
                    }

                    property JsonObject monitors: JsonObject {
                        property bool showCpu: true
                        property bool showMemory: false
                        property bool showTemp: true
                        property bool showGpu: true
                        property bool showGpuTemp: true
                        property int gpuSelection: 0
                        property bool showValue: false
                        property string ringStyle: "outline"
                        property int cpuWarningThreshold: 90
                        property int memoryWarningThreshold: 95
                        property int tempWarningThreshold: 80
                        property int gpuWarningThreshold: 90
                        property int gpuTempWarningThreshold: 80
                    }

                    property JsonObject mediaPlayer: JsonObject {
                        property string ringStyle: "outline"
                    }

                    property JsonObject tray: JsonObject {
                        property bool compact: true
                        property bool clickExpand: false
                        property int iconStyle: 0
                    }

                    property JsonObject audioVisualiser: JsonObject {
                        property int pillWidth: 104
                        property real pillGain: 2.0
                    }

                    property JsonObject activeWindow: JsonObject {
                        property string showMode: "both"
                        property string alignment: "left"
                    }

                    property JsonObject powerProfile: JsonObject {
                        // "simple" (bare glyphs) | "material" (capsule gauge + shape-morphing chip)
                        property string style: "material"
                        // "both" | "auto" (one indicator: battery on laptops, profile circle on desktops)
                        property string display: "both"
                        property bool showPercentage: true
                    }
                }

                // Island add-on widgets: each merges into the island's rest/expanded
                // faces and can be opted out — falling back to its standalone surface
                // (OSD window, power modal, polkit dialog) or silence (workspace flash).
                // Media, weather+clock, and the dashboard are internal faces — always on.
                property JsonObject island: JsonObject {
                    property bool osd: true
                    property bool power: true
                    property bool polkit: true
                    property bool workspaces: true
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
                property int iconSize: 38
                property string mode: "float"
                property int floatBottomMargin: 16
                property int floatRadius: 20
                // Hover preview: "connected" merges into the dock top edge; "float" is a detached rounded card
                property string previewMode: "float"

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
                property bool blurEnabled: false
                property bool shadowsEnabled: true
                property bool bezelMode: false
                property bool notifFullscreenPopups: false
                // Notification popup screen corner: "top-left" | "top-right" | "bottom-left" | "bottom-right"
                // (bottom-left moves the snip preview thumbnail to the bottom-right to avoid overlap)
                property string notifPosition: "bottom-right"
                property bool osdFullscreenPopups: true
                property bool showCriticalAlways: true
                property int screenCornerMode: 2
                property int screenCornerRadius: 23
                property real lockTransparency: 0.85
                property real baseTransparency: 1.0
                property real layerTransparency: 1.0
                property string popoutMode: "connected"
                property int wsMinCount: 3
                property string wsStyle: "material"
                // Index style: opacity of the active numeral, 0-100 (ii's activeIndicatorOpacity)
                property int wsActiveOpacity: 100
                // Index style: numeral preset, workspace n shows map[n-1] (ii's numberMap); [] = plain numbers
                property var wsNumberMap: []
                property string osIconMode: "auto"
                property string osIconPath: ""
                property bool osIconTint: false
                property string osIconLook: "simple"
                property string powerMenuLook: "simple"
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
                // Bar visualiser click action: none | mediaPlayer | dashboard
                property string clickAction: "none"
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
                    property string iconSide: "right"
                    property string style: "material"
                }

                property JsonObject sound: JsonObject {
                    property bool enabled: true
                    property int volume: 100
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
