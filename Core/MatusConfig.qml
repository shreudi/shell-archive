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
    property alias notifFullscreenPopups: adapter.notifFullscreenPopups
    property alias connectedOverlay: adapter.connectedOverlay
    property alias wsPillShape: adapter.wsPillShape
    property alias wsPillPad: adapter.wsPillPad
    property alias wsMinCount: adapter.wsMinCount
    property alias lockTransparency: adapter.lockTransparency
    property alias baseTransparency: adapter.baseTransparency
    property alias layerTransparency: adapter.layerTransparency

    property alias barHeight: adapter.barHeight
    property alias barMode: adapter.barMode
    property alias barConnectedShape: adapter.barConnectedShape
    property alias barAutoHide: adapter.barAutoHide
    property alias barWidth: adapter.barWidth
    property alias barConnectedStrength: adapter.barConnectedStrength
    property alias barFlatTopMargin: adapter.barFlatTopMargin
    property alias barFlatRadius: adapter.barFlatRadius
    property alias barFlatBottomMargin: adapter.barFlatBottomMargin
    property alias barTrayCompact: adapter.barTrayCompact
    property alias barTrayClickExpand: adapter.barTrayClickExpand
    property alias barTrayIconStyle: adapter.barTrayIconStyle

    property alias barLeftLayout: adapter.barLeftLayout
    property alias barMiddleLayout: adapter.barMiddleLayout
    property alias barRightLayout: adapter.barRightLayout

    property alias screenCornerMode: adapter.screenCornerMode
    property alias screenCornerRadius: adapter.screenCornerRadius

    property alias screenFrameMode: adapter.screenFrameMode
    // Frame ring thickness is fixed (not user-adjustable) so the bar/dock-to-frame
    // merge geometry is deterministic. See ScreenFrameContent.qml.
    readonly property int screenFrameThickness: 10

    property alias lastPlayerIdentity: adapter.lastPlayerIdentity
    property alias lyricsBackend: adapter.lyricsBackend
    property alias lyricsVisible: adapter.lyricsVisible
    property alias dockPinned: adapter.dockPinned
    property alias dockPinnedApps: adapter.dockPinnedApps
    property alias dockEnabled: adapter.dockEnabled
    property alias dockIconStyle: adapter.dockIconStyle

    readonly property var defaults: QtObject {
        readonly property string weatherLocation: ""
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
        readonly property bool notifFullscreenPopups: true
        readonly property bool connectedOverlay: false
        readonly property string wsPillShape: "pill"
        readonly property int wsPillPad: 16
        readonly property int wsMinCount: 3
        readonly property real lockTransparency: 0.85
        readonly property real baseTransparency: 1.0
        readonly property real layerTransparency: 1.0
        readonly property int barHeight: 36
        readonly property string barMode: "connected"
        readonly property string barConnectedShape: ""
        readonly property bool barAutoHide: false
        readonly property int barWidth: 60
        readonly property int barConnectedStrength: 25
        readonly property int barFlatTopMargin: 0
        readonly property int barFlatRadius: 0
        readonly property int barFlatBottomMargin: 0
        readonly property bool barTrayCompact: true
        readonly property bool barTrayClickExpand: false
        readonly property int barTrayIconStyle: 0
        readonly property var barLeftLayout: ["powerMenuToggle", "powerProfileToggle", "themeToggle", "mediaPlayer"]
        readonly property var barMiddleLayout: ["clock", "workspaces", "weather"]
        readonly property var barRightLayout: ["systemTray", "colorPicker", "controlCenterToggle", "dateWidget", "notificationToggle"]
        readonly property int screenCornerMode: 2
        readonly property int screenCornerRadius: 23
        readonly property int screenFrameMode: 2
        readonly property string lastPlayerIdentity: ""
        readonly property string lyricsBackend: "Auto"
        readonly property bool lyricsVisible: false
        readonly property bool dockPinned: false
        readonly property var dockPinnedApps: ["firefox", "kitty", "org.gnome.Nautilus"]
        readonly property bool dockEnabled: true
        readonly property int dockIconStyle: 0
    }

    readonly property bool configLoaded: configFile._fileLoaded

    signal configReloadedExternally()

    function _updateHyprlandIgnoreAlpha() {
        var ignoreVal = baseTransparency.toFixed(2);
        var effectiveBlur = blurEnabled && baseTransparency > 0;
        // Target only the unified shell surface — it hosts all shell backgrounds.
        // screencorners and reservation have static noblur rules in matus.lua.
        var luaScript = "hl.layer_rule({ name = 'matushell-blur', match = { namespace = '^matushell:.*' }, blur = " + (effectiveBlur ? "true" : "false") + " }); ";
        if (effectiveBlur) {
            luaScript += "hl.layer_rule({ name = 'matushell-ignore-alpha', match = { namespace = '^matushell:.*' }, ignore_alpha = " + ignoreVal + " }); ";
        }
        luaScript += "hl.layer_rule({ name = 'matushell-screencorners', match = { namespace = '^matushell:screencorners$' }, blur = false });";
        Quickshell.execDetached(["hyprctl", "eval", luaScript]);
    }

    onBaseTransparencyChanged: if (configLoaded) _updateHyprlandIgnoreAlpha()
    onBlurEnabledChanged: if (configLoaded) _updateHyprlandIgnoreAlpha()
    onConfigLoadedChanged: if (configLoaded) _updateHyprlandIgnoreAlpha()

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
        property bool _fileNotFound: false

        path: root.configPath
        watchChanges: true
        blockLoading: true
        onFileChanged: {
            if (!blockReloadTimer.running) {
                manualReloadTimer.restart();
            }
        }
        onLoaded: {
            _fileLoaded = true
            var needWrite = false
            if (adapter.barMode === "flat") {
                adapter.barMode = "float"
                needWrite = true
            } else if (adapter.barMode === "waterdrop") {
                adapter.barMode = "connected"
                adapter.barConnectedShape = "waterdrop"
                needWrite = true
            }

            if (adapter.barMode === "connected" && adapter.barConnectedShape === "") {
                adapter.barConnectedShape = "hugging"
                needWrite = true
            }

            if (adapter.barMode === "connected" && adapter.screenFrameMode === 0) {
                adapter.screenFrameMode = 2
                needWrite = true
            }

            if (needWrite) {
                writeAdapter()
            }
        }
        onAdapterUpdated: {
            if (_fileLoaded) {
                blockReloadTimer.restart();
                writeAdapter();
            }
        }
        onLoadFailed: function(error) {
            if (error === FileViewError.FileNotFound) {
                configFile._fileNotFound = true
                if (!_fileLoaded) {
                    _fileLoaded = true
                    if (adapter.barConnectedShape === "") {
                        adapter.barConnectedShape = "waterdrop"
                    }
                    if (adapter.screenFrameMode === 0) {
                        adapter.screenFrameMode = 2
                    }
                    writeAdapter()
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
            property bool notifFullscreenPopups: root.defaults.notifFullscreenPopups
            property bool connectedOverlay: root.defaults.connectedOverlay
            property string wsPillShape: root.defaults.wsPillShape
            property int wsPillPad: root.defaults.wsPillPad
            property int wsMinCount: root.defaults.wsMinCount
            property real lockTransparency: root.defaults.lockTransparency
            property real baseTransparency: root.defaults.baseTransparency
            property real layerTransparency: root.defaults.layerTransparency
            property int barHeight: root.defaults.barHeight
            property string barMode: root.defaults.barMode
            property string barConnectedShape: root.defaults.barConnectedShape
            property bool barAutoHide: root.defaults.barAutoHide
            property int barWidth: root.defaults.barWidth
            property int barConnectedStrength: root.defaults.barConnectedStrength
            property int barFlatTopMargin: root.defaults.barFlatTopMargin
            property int barFlatRadius: root.defaults.barFlatRadius
            property int barFlatBottomMargin: root.defaults.barFlatBottomMargin
            property bool barTrayCompact: root.defaults.barTrayCompact
            property bool barTrayClickExpand: root.defaults.barTrayClickExpand
            property int barTrayIconStyle: root.defaults.barTrayIconStyle
            property var barLeftLayout: root.defaults.barLeftLayout
            property var barMiddleLayout: root.defaults.barMiddleLayout
            property var barRightLayout: root.defaults.barRightLayout
            property int screenCornerMode: root.defaults.screenCornerMode
            property int screenCornerRadius: root.defaults.screenCornerRadius
            property int screenFrameMode: root.defaults.screenFrameMode
            property string lastPlayerIdentity: root.defaults.lastPlayerIdentity
            property string lyricsBackend: root.defaults.lyricsBackend
            property bool lyricsVisible: root.defaults.lyricsVisible
            property bool dockPinned: root.defaults.dockPinned
            property var dockPinnedApps: root.defaults.dockPinnedApps
            property bool dockEnabled: root.defaults.dockEnabled
            property int dockIconStyle: root.defaults.dockIconStyle
        }
    }
}