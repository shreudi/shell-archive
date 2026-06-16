pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell.Io

Item {
    id: root

    readonly property string configPath: StandardPaths.writableLocation(StandardPaths.GenericConfigLocation) + "/Matushell/settings.json"

    property alias tooltipClickToShow: adapter.tooltipClickToShow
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
    property alias notifFullscreenPopups: adapter.notifFullscreenPopups
    property alias launcherHuggingStrength: adapter.launcherHuggingStrength
    property alias wsPillBg: adapter.wsPillBg
    property alias wsPillPad: adapter.wsPillPad
    property alias lockTransparency: adapter.lockTransparency
    property alias barTransparency: adapter.barTransparency
    property alias panelTransparency: adapter.panelTransparency
    property alias layerTransparency: adapter.layerTransparency

    property alias barHeight: adapter.barHeight
    property alias barMode: adapter.barMode
    property alias barWidth: adapter.barWidth
    property alias barHuggingStrength: adapter.barHuggingStrength
    property alias barFlatTopMargin: adapter.barFlatTopMargin
    property alias barFlatRadius: adapter.barFlatRadius
    property alias barFlatBottomMargin: adapter.barFlatBottomMargin
    property alias barTrayCompact: adapter.barTrayCompact
    property alias barTrayTintIcons: adapter.barTrayTintIcons

    property alias barLeftLayout: adapter.barLeftLayout
    property alias barMiddleLayout: adapter.barMiddleLayout
    property alias barRightLayout: adapter.barRightLayout

    property alias screenCornerMode: adapter.screenCornerMode
    property alias screenCornerRadius: adapter.screenCornerRadius

    property alias lastPlayerIdentity: adapter.lastPlayerIdentity
    property alias lyricsBackend: adapter.lyricsBackend
    property alias lyricsVisible: adapter.lyricsVisible

    readonly property var defaults: QtObject {
        readonly property bool tooltipClickToShow: false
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
        readonly property bool notifFullscreenPopups: true
        readonly property int launcherHuggingStrength: 50
        readonly property bool wsPillBg: false
        readonly property int wsPillPad: 10
        readonly property real lockTransparency: 0.85
        readonly property real barTransparency: 1.0
        readonly property real panelTransparency: 1.0
        readonly property real layerTransparency: 1.0
        readonly property int barHeight: 36
        readonly property string barMode: "flat"
        readonly property int barWidth: 100
        readonly property int barHuggingStrength: 25
        readonly property int barFlatTopMargin: 0
        readonly property int barFlatRadius: 0
        readonly property int barFlatBottomMargin: 0
        readonly property bool barTrayCompact: true
        readonly property bool barTrayTintIcons: false
        readonly property var barLeftLayout: ["powerMenuToggle", "powerProfileToggle", "mediaPlayer", "systemMonitor"]
        readonly property var barMiddleLayout: ["clock", "workspaces", "weather"]
        readonly property var barRightLayout: ["dateWidget", "systemTray", "controlCenterToggle", "settingsToggle", "notificationToggle"]
        readonly property int screenCornerMode: 2
        readonly property int screenCornerRadius: 23
        readonly property string lastPlayerIdentity: ""
        readonly property string lyricsBackend: "Auto"
        readonly property bool lyricsVisible: false
    }

    readonly property bool configLoaded: configFile._fileLoaded

    signal configReloadedExternally()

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
        onLoaded: _fileLoaded = true
        onAdapterUpdated: {
            if (_fileLoaded) {
                blockReloadTimer.restart();
                writeAdapter();
            }
        }
        onLoadFailed: function(error) {
            if (error === FileViewError.FileNotFound) {
                if (!_fileLoaded) {
                    _fileLoaded = true
                    writeAdapter()
                }
            }
        }

        JsonAdapter {
            id: adapter

            property bool tooltipClickToShow: false
            property string weatherLocation: ""

            property bool nightLightEnabled: false
            property int nightLightNightTemp: 4500
            property int nightLightDayTemp: 6500
            property string nightLightNightTime: "18:00"
            property string nightLightDayTime: "06:00"

            property bool idleInhibited: false

            property bool idleLockEnabled: true
            property int idleLockTimeout: 180
            property bool idleScreenOffEnabled: true
            property int idleScreenOffTimeout: 300
            property bool idleSuspendEnabled: true
            property int idleSuspendTimeout: 600
            property bool idleLockBeforeSleep: true

            property bool animOvershootEnabled: true
            property int animSpeedScale: 100
            property int animOvershootStrength: 100

            property int fontScale: 5
            property int paddingScale: 5
            property int spacingScale: 5
            property int radiusScale: 5
            property bool dndEnabled: false
            property bool notifFullscreenPopups: true
            property int launcherHuggingStrength: 50
            property bool wsPillBg: false
            property int wsPillPad: 10
            property real lockTransparency: 0.85
            property real barTransparency: 1.0
            property real panelTransparency: 1.0
            property real layerTransparency: 1.0
            property int barHeight: 36
            property string barMode: "flat"
            property int barWidth: 100
            property int barHuggingStrength: 25
            property int barFlatTopMargin: 0
            property int barFlatRadius: 0
            property int barFlatBottomMargin: 0
            property bool barTrayCompact: true
            property bool barTrayTintIcons: false
            property var barLeftLayout: ["powerMenuToggle", "powerProfileToggle", "mediaPlayer", "systemMonitor"]
            property var barMiddleLayout: ["clock", "workspaces", "weather"]
            property var barRightLayout: ["dateWidget", "systemTray", "controlCenterToggle", "settingsToggle", "notificationToggle"]
            property int screenCornerMode: 2
            property int screenCornerRadius: 23
            property string lastPlayerIdentity: ""
            property string lyricsBackend: "Auto"
            property bool lyricsVisible: false
        }
    }
}