pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Item {
    id: root

    readonly property string configPath: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/Matushell/settings.json"

    property alias weatherLocation: adapter.weatherLocation
    property alias weatherIconSide: adapter.weatherIconSide

    property alias nightLightEnabled: adapter.nightLightEnabled
    property alias nightLightNightTemp: adapter.nightLightNightTemp
    property alias nightLightDayTemp: adapter.nightLightDayTemp
    property alias nightLightNightTime: adapter.nightLightNightTime
    property alias nightLightDayTime: adapter.nightLightDayTime

    property alias idleInhibited: adapter.idleInhibited
    property alias idleLockEnabled: adapter.idleLockEnabled
    property alias idleLockTimeout: adapter.idleLockTimeout
    property alias idleScreenOffEnabled: adapter.idleScreenOffEnabled
    property alias idleScreenOffTimeout: adapter.idleScreenOffTimeout
    property alias idleSuspendEnabled: adapter.idleSuspendEnabled
    property alias idleSuspendTimeout: adapter.idleSuspendTimeout
    property alias idleLockBeforeSleep: adapter.idleLockBeforeSleep

    property alias animOvershootEnabled: adapter.animOvershootEnabled
    property alias animSpeedScale: adapter.animSpeedScale
    property alias animOvershootStrength: adapter.animOvershootStrength

    property alias fontScale: adapter.fontScale
    property alias paddingScale: adapter.paddingScale
    property alias spacingScale: adapter.spacingScale
    property alias radiusScale: adapter.radiusScale

    property alias dndEnabled: adapter.dndEnabled
    property alias blurEnabled: adapter.blurEnabled
    property alias shadowsEnabled: adapter.shadowsEnabled
    property alias notifFullscreenPopups: adapter.notifFullscreenPopups
    property alias disableShellOnFullscreen: adapter.disableShellOnFullscreen
    property alias gamemodeDnd: adapter.gamemodeDnd
    property alias gamemodeKeepAwake: adapter.gamemodeKeepAwake
    property alias gamemodeDisableShellOnFullscreen: adapter.gamemodeDisableShellOnFullscreen
    property alias gamemodeCavaDisable: adapter.gamemodeCavaDisable
    property alias gamemodeWallpaperDisable: adapter.gamemodeWallpaperDisable
    property alias gamemodeHyprAnimations: adapter.gamemodeHyprAnimations
    property alias gamemodeHyprBlur: adapter.gamemodeHyprBlur
    property alias gamemodeHyprShadows: adapter.gamemodeHyprShadows
    property alias gamemodeHyprOpaque: adapter.gamemodeHyprOpaque
    property alias gamemodeHyprTearing: adapter.gamemodeHyprTearing
    property alias gamemodeHyprDirectScanout: adapter.gamemodeHyprDirectScanout
    property alias gamemodeHyprHwCursor: adapter.gamemodeHyprHwCursor
    property alias gamemodeHyprGapsRounding: adapter.gamemodeHyprGapsRounding
    property alias popoutMode: adapter.popoutMode
    property alias wsMinCount: adapter.wsMinCount
    property alias wsStyle: adapter.wsStyle
    property alias lockTransparency: adapter.lockTransparency
    property alias baseTransparency: adapter.baseTransparency
    property alias layerTransparency: adapter.layerTransparency

    property alias barHeight: adapter.barHeight
    property alias barMode: adapter.barMode
    property alias barConnectedShape: adapter.barConnectedShape
    property alias barAutoHide: adapter.barAutoHide
    property alias barWidth: adapter.barWidth
    property alias barFloatTopMargin: adapter.barFloatTopMargin
    property alias barFloatRadius: adapter.barFloatRadius
    property alias barFloatBottomMargin: adapter.barFloatBottomMargin
    property alias barTrayCompact: adapter.barTrayCompact
    property alias barTrayClickExpand: adapter.barTrayClickExpand
    property alias barTrayIconStyle: adapter.barTrayIconStyle

    property alias clockFormat: adapter.clockFormat
    property alias clockShowDate: adapter.clockShowDate
    property alias clockStyle: adapter.clockStyle
    property alias clockPillBackground: adapter.clockPillBackground
    property alias clockPillSide: adapter.clockPillSide

    property alias barMonitorShowCpu: adapter.barMonitorShowCpu
    property alias barMonitorShowMemory: adapter.barMonitorShowMemory
    property alias barMonitorShowTemp: adapter.barMonitorShowTemp
    property alias barMonitorShowGpu: adapter.barMonitorShowGpu
    property alias barMonitorShowGpuTemp: adapter.barMonitorShowGpuTemp
    property alias barMonitorGpuSelection: adapter.barMonitorGpuSelection
    property alias barMonitorShowValue: adapter.barMonitorShowValue
    property alias barMonitorRingStyle: adapter.barMonitorRingStyle
    property alias barMonitorPill: adapter.barMonitorPill
    property alias barMonitorCpuWarningThreshold: adapter.barMonitorCpuWarningThreshold
    property alias barMonitorMemoryWarningThreshold: adapter.barMonitorMemoryWarningThreshold
    property alias barMonitorTempWarningThreshold: adapter.barMonitorTempWarningThreshold
    property alias barMonitorGpuWarningThreshold: adapter.barMonitorGpuWarningThreshold
    property alias barMonitorGpuTempWarningThreshold: adapter.barMonitorGpuTempWarningThreshold

    property alias barLeftLayout: adapter.barLeftLayout
    property alias barMiddleLayout: adapter.barMiddleLayout
    property alias barRightLayout: adapter.barRightLayout

    property alias screenCornerMode: adapter.screenCornerMode
    property alias screenCornerRadius: adapter.screenCornerRadius
    readonly property int screenFrameThickness: 10

    property alias lastPlayerIdentity: adapter.lastPlayerIdentity
    property alias lyricsVisible: adapter.lyricsVisible
    property alias dockPinned: adapter.dockPinned
    property alias dockPinnedApps: adapter.dockPinnedApps
    property alias dockEnabled: adapter.dockEnabled
    property alias dockIconStyle: adapter.dockIconStyle
    property alias dockShowPinButton: adapter.dockShowPinButton
    property alias dockShowLauncherButton: adapter.dockShowLauncherButton
    property alias dockPreviewEnabled: adapter.dockPreviewEnabled

    property alias osIconMode: adapter.osIconMode
    property alias osIconPath: adapter.osIconPath
    property alias osIconTint: adapter.osIconTint

    property alias wallpaperEnabled: adapter.wallpaperEnabled
    property alias wallpaperPath: adapter.wallpaperPath
    property alias wallpaperDirectory: adapter.wallpaperDirectory
    property alias wallpaperDirectories: adapter.wallpaperDirectories
    property alias wallpaperTransition: adapter.wallpaperTransition
    property alias wallpaperParallaxEnabled: adapter.wallpaperParallaxEnabled
    property alias wallpaperParallaxZoom: adapter.wallpaperParallaxZoom
    property alias wallpaperGenerator: adapter.wallpaperGenerator
    property alias useCustomGenerator: adapter.useCustomGenerator
    property alias colorScheme: adapter.colorScheme
    property alias matugenType: adapter.matugenType

    property alias visualizerEnabled: adapter.visualizerEnabled
    property alias visualizerBars: adapter.visualizerBars
    property alias visualizerAutoHideDock: adapter.visualizerAutoHideDock
    property alias visualizerSource: adapter.visualizerSource
    property alias visualizerOpensMediaPlayer: adapter.visualizerOpensMediaPlayer
    property alias visualizerPillWidth: adapter.visualizerPillWidth
    property alias visualizerPillEnabled: adapter.visualizerPillEnabled
    property alias visualizerStyle: adapter.visualizerStyle
    property alias visualizerFps: adapter.visualizerFps
    property alias visualizerColor: adapter.visualizerColor

    readonly property var defaults: QtObject {
        readonly property string weatherLocation: ""
        readonly property string weatherIconSide: "left"
        readonly property bool nightLightEnabled: false
        readonly property int nightLightNightTemp: 4500
        readonly property int nightLightDayTemp: 6500
        readonly property string nightLightNightTime: "18:00"
        readonly property string nightLightDayTime: "06:00"
        readonly property bool idleInhibited: false
        readonly property bool idleLockEnabled: true
        readonly property int idleLockTimeout: 180
        readonly property bool idleScreenOffEnabled: true
        readonly property int idleScreenOffTimeout: 300
        readonly property bool idleSuspendEnabled: true
        readonly property int idleSuspendTimeout: 600
        readonly property bool idleLockBeforeSleep: true
        readonly property bool animOvershootEnabled: true
        readonly property int animSpeedScale: 100
        readonly property int animOvershootStrength: 100
        readonly property int fontScale: 5
        readonly property int paddingScale: 5
        readonly property int spacingScale: 5
        readonly property int radiusScale: 5
        readonly property bool dndEnabled: false
        readonly property bool blurEnabled: true
        readonly property bool shadowsEnabled: true
        readonly property bool notifFullscreenPopups: false
        readonly property bool disableShellOnFullscreen: false
        readonly property bool gamemodeDnd: true
        readonly property bool gamemodeKeepAwake: true
        readonly property bool gamemodeDisableShellOnFullscreen: true
        readonly property bool gamemodeCavaDisable: true
        readonly property bool gamemodeWallpaperDisable: true
        readonly property bool gamemodeHyprAnimations: true
        readonly property bool gamemodeHyprBlur: true
        readonly property bool gamemodeHyprShadows: true
        readonly property bool gamemodeHyprOpaque: true
        readonly property bool gamemodeHyprTearing: true
        readonly property bool gamemodeHyprDirectScanout: true
        readonly property bool gamemodeHyprHwCursor: true
        readonly property bool gamemodeHyprGapsRounding: true
        readonly property bool connectedOverlay: true
        readonly property string popoutMode: "connected"
        readonly property int wsMinCount: 3
        readonly property string wsStyle: "material"
        readonly property real lockTransparency: 0.85
        readonly property real baseTransparency: 1.0
        readonly property real layerTransparency: 1.0
        readonly property int barHeight: 38
        readonly property string barMode: "connected"
        readonly property string barConnectedShape: "hugging"
        readonly property string barAutoHide: "off"
        readonly property int barWidth: 80
        readonly property int barFloatTopMargin: 0
        readonly property int barFloatRadius: 0
        readonly property int barFloatBottomMargin: 0
        readonly property bool barTrayCompact: true
        readonly property bool barTrayClickExpand: false
        readonly property int barTrayIconStyle: 0
        readonly property string clockFormat: "hh:mm"
        readonly property bool clockShowDate: true
        readonly property string clockStyle: "text"
        readonly property bool clockPillBackground: false
        readonly property string clockPillSide: "right"
        readonly property bool barMonitorShowCpu: true
        readonly property bool barMonitorShowMemory: true
        readonly property bool barMonitorShowTemp: false
        readonly property bool barMonitorShowGpu: true
        readonly property bool barMonitorShowGpuTemp: true
        readonly property int barMonitorGpuSelection: 0
        readonly property bool barMonitorShowValue: false
        readonly property string barMonitorRingStyle: "filled"
        readonly property bool barMonitorPill: false
        readonly property int barMonitorCpuWarningThreshold: 90
        readonly property int barMonitorMemoryWarningThreshold: 95
        readonly property int barMonitorTempWarningThreshold: 80
        readonly property int barMonitorGpuWarningThreshold: 90
        readonly property int barMonitorGpuTempWarningThreshold: 80
        readonly property var barLeftLayout: ["osIcon", "workspaces", "verticalSpacer", "mediaPlayer", "settingsToggle", "wallpaperToggle", "colorPicker"]
        readonly property var barMiddleLayout: ["audioVisualizer", "clock", "audioVisualizer"]
        readonly property var barRightLayout: ["systemTray", "dotSpacer", "systemMonitor", "dotSpacer", "controlCenterToggle", "powerProfileToggle", "notificationToggle"]
        readonly property int screenCornerMode: 2
        readonly property int screenCornerRadius: 23
        readonly property string lastPlayerIdentity: ""
        readonly property bool lyricsVisible: false
        readonly property bool dockPinned: false
        readonly property var dockPinnedApps: ["firefox", "kitty", "org.gnome.Nautilus"]
        readonly property bool dockEnabled: true
        readonly property int dockIconStyle: 0
        readonly property bool dockShowPinButton: true
        readonly property bool dockShowLauncherButton: true
        readonly property bool dockPreviewEnabled: true
        readonly property string osIconMode: "auto"
        readonly property string osIconPath: ""
        readonly property bool osIconTint: false
        readonly property bool wallpaperEnabled: true
        readonly property string wallpaperPath: ""
        readonly property string wallpaperDirectory: ""
        readonly property var wallpaperDirectories: []
        readonly property string wallpaperTransition: "random"
        readonly property bool wallpaperParallaxEnabled: true
        readonly property real wallpaperParallaxZoom: 1.07
        readonly property string colorScheme: "smart"
        readonly property string matugenType: "scheme-smart"
        readonly property string wallpaperGenerator: ""
        readonly property bool useCustomGenerator: false
        readonly property bool visualizerEnabled: true
        readonly property int visualizerBars: 60
        readonly property bool visualizerAutoHideDock: false
        readonly property string visualizerSource: "auto"
        readonly property bool visualizerOpensMediaPlayer: false
        // Base px for the bar pill visualizer width (scaled by paddingMultiplier)
        readonly property int visualizerPillWidth: 104
        readonly property bool visualizerPillEnabled: true
        // "wave" (smooth mountain) or "bars" (segmented columns)
        readonly property string visualizerStyle: "wave"
        readonly property int visualizerFps: 60
        // Theme color role key used by the visualizer palette
        readonly property string visualizerColor: "primary"
    }

    readonly property bool configLoaded: configFile._fileLoaded

    signal configReloadedExternally

    function _updateHyprlandIgnoreAlpha() {
        var ignoreVal = baseTransparency.toFixed(2);
        var effectiveBlur = blurEnabled && baseTransparency > 0;
        var luaScript = "hl.layer_rule({ name = 'matushell-blur', match = { namespace = '^matushell:.*' }, blur = " + (effectiveBlur ? "true" : "false") + " }); ";
        if (effectiveBlur) {
            luaScript += "hl.layer_rule({ name = 'matushell-ignore-alpha', match = { namespace = '^matushell:.*' }, ignore_alpha = " + ignoreVal + " }); ";
        }
        luaScript += "hl.layer_rule({ name = 'matushell-screencorners', match = { namespace = '^matushell:screencorners$' }, blur = false });";
        luaScript += "hl.layer_rule({ name = 'matushell-visualizer', match = { namespace = '^matushell:visualizer$' }, blur = false });";
        luaScript += "hl.layer_rule({ name = 'matushell-snip', match = { namespace = '^matushell:snip$' }, blur = false });";
        Quickshell.execDetached(["hyprctl", "eval", luaScript]);
    }

    // Reconcile persisted state against the dependency map (covers configs saved
    // before the override existed).
    function _enforceGamemodeRules() {
        if (notifFullscreenPopups) {
            if (gamemodeHyprDirectScanout)
                gamemodeHyprDirectScanout = false;
            if (gamemodeDisableShellOnFullscreen)
                gamemodeDisableShellOnFullscreen = false;
        }
        if ((!gamemodeHyprHwCursor || !gamemodeDisableShellOnFullscreen) && gamemodeHyprDirectScanout)
            gamemodeHyprDirectScanout = false;
    }

    onBaseTransparencyChanged: if (configLoaded)
        _updateHyprlandIgnoreAlpha()
    onBlurEnabledChanged: if (configLoaded)
        _updateHyprlandIgnoreAlpha()
    onConfigLoadedChanged: if (configLoaded) {
        _updateHyprlandIgnoreAlpha();
        _enforceGamemodeRules();
    }

    // Dependency map:
    // - Direct Scanout depends on Hardware Cursor + Disable Shell on Fullscreen;
    //   it cannot turn on while either is off (UI gates the row, this guards
    //   programmatic/legacy changes).
    // - Hardware Cursor and Disable Shell on Fullscreen are independent —
    //   disabling either one disables Direct Scanout (never the reverse).
    // - notifFullscreenPopups outranks both: while enabled, Direct Scanout and
    //   Disable Shell on Fullscreen are forced off.
    onGamemodeHyprDirectScanoutChanged: {
        if (!configLoaded)
            return;
        if (!gamemodeHyprDirectScanout)
            return;
        if (notifFullscreenPopups || !gamemodeHyprHwCursor || !gamemodeDisableShellOnFullscreen)
            gamemodeHyprDirectScanout = false;
    }

    onGamemodeHyprHwCursorChanged: {
        if (!configLoaded)
            return;
        if (!gamemodeHyprHwCursor && gamemodeHyprDirectScanout)
            gamemodeHyprDirectScanout = false;
    }

    onGamemodeDisableShellOnFullscreenChanged: {
        if (!configLoaded)
            return;
        if (!gamemodeDisableShellOnFullscreen && gamemodeHyprDirectScanout)
            gamemodeHyprDirectScanout = false;
    }

    onNotifFullscreenPopupsChanged: {
        if (!configLoaded)
            return;
        if (notifFullscreenPopups) {
            if (gamemodeHyprDirectScanout)
                gamemodeHyprDirectScanout = false;
            if (gamemodeDisableShellOnFullscreen)
                gamemodeDisableShellOnFullscreen = false;
        }
    }

    // restore dynamic layer rules instantly when hyprctl reload drops them
    Connections {
        function onRawEvent(event) {
            if (event.name === "configreloaded" && root.configLoaded) {
                root._updateHyprlandIgnoreAlpha();
            }
        }

        target: Hyprland
    }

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

            // All properties initialize FROM root.defaults (single source of truth).
            // When JSON loads, deserialization overwrites these values, breaking the
            // binding — so defaults only serves as the initial/factory value.
            // idleInhibited is intentionally NOT in defaults (transient runtime flag).

            property string weatherLocation: root.defaults.weatherLocation
            property string weatherIconSide: root.defaults.weatherIconSide

            property bool nightLightEnabled: root.defaults.nightLightEnabled
            property int nightLightNightTemp: root.defaults.nightLightNightTemp
            property int nightLightDayTemp: root.defaults.nightLightDayTemp
            property string nightLightNightTime: root.defaults.nightLightNightTime
            property string nightLightDayTime: root.defaults.nightLightDayTime

            property bool idleInhibited: false

            property bool idleLockEnabled: root.defaults.idleLockEnabled
            property int idleLockTimeout: root.defaults.idleLockTimeout
            property bool idleScreenOffEnabled: root.defaults.idleScreenOffEnabled
            property int idleScreenOffTimeout: root.defaults.idleScreenOffTimeout
            property bool idleSuspendEnabled: root.defaults.idleSuspendEnabled
            property int idleSuspendTimeout: root.defaults.idleSuspendTimeout
            property bool idleLockBeforeSleep: root.defaults.idleLockBeforeSleep

            property bool animOvershootEnabled: root.defaults.animOvershootEnabled
            property int animSpeedScale: root.defaults.animSpeedScale
            property int animOvershootStrength: root.defaults.animOvershootStrength

            property int fontScale: root.defaults.fontScale
            property int paddingScale: root.defaults.paddingScale
            property int spacingScale: root.defaults.spacingScale
            property int radiusScale: root.defaults.radiusScale
            property bool dndEnabled: root.defaults.dndEnabled
            property bool blurEnabled: root.defaults.blurEnabled
            property bool shadowsEnabled: root.defaults.shadowsEnabled
            property bool notifFullscreenPopups: root.defaults.notifFullscreenPopups
            property bool disableShellOnFullscreen: root.defaults.disableShellOnFullscreen
            property bool gamemodeDnd: root.defaults.gamemodeDnd
            property bool gamemodeKeepAwake: root.defaults.gamemodeKeepAwake
            property bool gamemodeDisableShellOnFullscreen: root.defaults.gamemodeDisableShellOnFullscreen
            property bool gamemodeCavaDisable: root.defaults.gamemodeCavaDisable
            property bool gamemodeWallpaperDisable: root.defaults.gamemodeWallpaperDisable
            property bool gamemodeHyprAnimations: root.defaults.gamemodeHyprAnimations
            property bool gamemodeHyprBlur: root.defaults.gamemodeHyprBlur
            property bool gamemodeHyprShadows: root.defaults.gamemodeHyprShadows
            property bool gamemodeHyprOpaque: root.defaults.gamemodeHyprOpaque
            property bool gamemodeHyprTearing: root.defaults.gamemodeHyprTearing
            property bool gamemodeHyprDirectScanout: root.defaults.gamemodeHyprDirectScanout
            property bool gamemodeHyprHwCursor: root.defaults.gamemodeHyprHwCursor
            property bool gamemodeHyprGapsRounding: root.defaults.gamemodeHyprGapsRounding
            property bool connectedOverlay: root.defaults.connectedOverlay
            property string popoutMode: root.defaults.popoutMode
            property int wsMinCount: root.defaults.wsMinCount
            property string wsStyle: root.defaults.wsStyle
            property real lockTransparency: root.defaults.lockTransparency
            property real baseTransparency: root.defaults.baseTransparency
            property real layerTransparency: root.defaults.layerTransparency
            property int barHeight: root.defaults.barHeight
            property string barMode: root.defaults.barMode
            property string barConnectedShape: root.defaults.barConnectedShape
            property string barAutoHide: root.defaults.barAutoHide
            property int barWidth: root.defaults.barWidth
            property int barFloatTopMargin: root.defaults.barFloatTopMargin
            property int barFloatRadius: root.defaults.barFloatRadius
            property int barFloatBottomMargin: root.defaults.barFloatBottomMargin
            property bool barTrayCompact: root.defaults.barTrayCompact
            property bool barTrayClickExpand: root.defaults.barTrayClickExpand
            property int barTrayIconStyle: root.defaults.barTrayIconStyle
            property string clockFormat: root.defaults.clockFormat
            property bool clockShowDate: root.defaults.clockShowDate
            property string clockStyle: root.defaults.clockStyle
            property bool clockPillBackground: root.defaults.clockPillBackground
            property string clockPillSide: root.defaults.clockPillSide
            property bool barMonitorShowCpu: root.defaults.barMonitorShowCpu
            property bool barMonitorShowMemory: root.defaults.barMonitorShowMemory
            property bool barMonitorShowTemp: root.defaults.barMonitorShowTemp
            property bool barMonitorShowGpu: root.defaults.barMonitorShowGpu
            property bool barMonitorShowGpuTemp: root.defaults.barMonitorShowGpuTemp
            property int barMonitorGpuSelection: root.defaults.barMonitorGpuSelection
            property bool barMonitorShowValue: root.defaults.barMonitorShowValue
            property string barMonitorRingStyle: root.defaults.barMonitorRingStyle
            property bool barMonitorPill: root.defaults.barMonitorPill
            property int barMonitorCpuWarningThreshold: root.defaults.barMonitorCpuWarningThreshold
            property int barMonitorMemoryWarningThreshold: root.defaults.barMonitorMemoryWarningThreshold
            property int barMonitorTempWarningThreshold: root.defaults.barMonitorTempWarningThreshold
            property int barMonitorGpuWarningThreshold: root.defaults.barMonitorGpuWarningThreshold
            property int barMonitorGpuTempWarningThreshold: root.defaults.barMonitorGpuTempWarningThreshold
            property var barLeftLayout: root.defaults.barLeftLayout
            property var barMiddleLayout: root.defaults.barMiddleLayout
            property var barRightLayout: root.defaults.barRightLayout
            property int screenCornerMode: root.defaults.screenCornerMode
            property int screenCornerRadius: root.defaults.screenCornerRadius
            property string lastPlayerIdentity: root.defaults.lastPlayerIdentity
            property bool lyricsVisible: root.defaults.lyricsVisible
            property bool dockPinned: root.defaults.dockPinned
            property var dockPinnedApps: root.defaults.dockPinnedApps
            property bool dockEnabled: root.defaults.dockEnabled
            property int dockIconStyle: root.defaults.dockIconStyle
            property bool dockShowPinButton: root.defaults.dockShowPinButton
            property bool dockShowLauncherButton: root.defaults.dockShowLauncherButton
            property bool dockPreviewEnabled: root.defaults.dockPreviewEnabled
            property string osIconMode: root.defaults.osIconMode
            property string osIconPath: root.defaults.osIconPath
            property bool osIconTint: root.defaults.osIconTint
            property bool wallpaperEnabled: root.defaults.wallpaperEnabled
            property string wallpaperPath: root.defaults.wallpaperPath
            property string wallpaperDirectory: root.defaults.wallpaperDirectory
            property var wallpaperDirectories: root.defaults.wallpaperDirectories
            property string wallpaperTransition: root.defaults.wallpaperTransition
            property bool wallpaperParallaxEnabled: root.defaults.wallpaperParallaxEnabled
            property real wallpaperParallaxZoom: root.defaults.wallpaperParallaxZoom
            property string colorScheme: root.defaults.colorScheme
            property string matugenType: root.defaults.matugenType
            property string wallpaperGenerator: root.defaults.wallpaperGenerator
            property bool useCustomGenerator: root.defaults.useCustomGenerator
            property bool visualizerEnabled: root.defaults.visualizerEnabled
            property int visualizerBars: root.defaults.visualizerBars
            property bool visualizerAutoHideDock: root.defaults.visualizerAutoHideDock
            property string visualizerSource: root.defaults.visualizerSource
            property bool visualizerOpensMediaPlayer: root.defaults.visualizerOpensMediaPlayer
            property int visualizerPillWidth: root.defaults.visualizerPillWidth
            property bool visualizerPillEnabled: root.defaults.visualizerPillEnabled
            property string visualizerStyle: root.defaults.visualizerStyle
            property int visualizerFps: root.defaults.visualizerFps
            property string visualizerColor: root.defaults.visualizerColor
        }
    }
}
