pragma Singleton
pragma ComponentBehavior: Bound

import QtCore
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string _configUrl: StandardPaths.writableLocation(StandardPaths.ConfigLocation)
    readonly property string _configDir: Quickshell.path(_configUrl)

    property int barPosition: 0
    property real barSpacing: 4
    property bool gothCornersEnabled: true
    property real gothCornerRadius: 12
    property bool soundsEnabled: false
    property real brightnessScale: 1.0
    property int batteryChargeLimit: 100
    property string preferredBattery: ""
    property bool networkAutoScan: false
    property int clipboardMaxItems: 100
    property int notificationMaxVisible: 4
    property int notificationMaxQueued: 32
    property var hiddenOutputDeviceNames: []
    property var barWidgets: {
        "left": ["workspaces", "themeToggle"],
        "center": ["clock"],
        "right": ["date", "audio", "battery", "network"]
    }

    signal settingsChanged(string key, var value)

    function set(key, value) {
        if (root.hasOwnProperty(key) && root[key] !== value) {
            root[key] = value
            settingsChanged(key, value)
            _save()
        }
    }

    function get(key, defaultValue) {
        if (root.hasOwnProperty(key))
            return root[key]
        return defaultValue
    }

    FileView {
        id: fileView
        path: root._configDir + "/Matushell/settings.json"
        watchChanges: true
        onFileChanged: reload()

        onAdapterUpdated: writeAdapter()

        JsonAdapter {
            id: jsonAdapter
            property int barPosition: 0
            property real barSpacing: 4
            property bool gothCornersEnabled: true
            property real gothCornerRadius: 12
            property bool soundsEnabled: false
            property real brightnessScale: 1.0
            property int batteryChargeLimit: 100
            property string preferredBattery: ""
            property bool networkAutoScan: false
            property int clipboardMaxItems: 100
            property int notificationMaxVisible: 4
            property int notificationMaxQueued: 32
            property var hiddenOutputDeviceNames: []
            property var barWidgets: {
                "left": ["workspaces", "themeToggle"],
                "center": ["clock"],
                "right": ["date", "audio", "battery", "network"]
            }

            onBarPositionChanged: root.barPosition = barPosition
            onBarSpacingChanged: root.barSpacing = barSpacing
            onGothCornersEnabledChanged: root.gothCornersEnabled = gothCornersEnabled
            onGothCornerRadiusChanged: root.gothCornerRadius = gothCornerRadius
            onSoundsEnabledChanged: root.soundsEnabled = soundsEnabled
            onBrightnessScaleChanged: root.brightnessScale = brightnessScale
            onBatteryChargeLimitChanged: root.batteryChargeLimit = batteryChargeLimit
            onPreferredBatteryChanged: root.preferredBattery = preferredBattery
            onNetworkAutoScanChanged: root.networkAutoScan = networkAutoScan
            onClipboardMaxItemsChanged: root.clipboardMaxItems = clipboardMaxItems
            onNotificationMaxVisibleChanged: root.notificationMaxVisible = notificationMaxVisible
            onNotificationMaxQueuedChanged: root.notificationMaxQueued = notificationMaxQueued
            onHiddenOutputDeviceNamesChanged: root.hiddenOutputDeviceNames = hiddenOutputDeviceNames
            onBarWidgetsChanged: root.barWidgets = barWidgets
        }
    }

    function _save() {
        const adapter = jsonAdapter
        if (!adapter) return
        adapter.barPosition = root.barPosition
        adapter.barSpacing = root.barSpacing
        adapter.gothCornersEnabled = root.gothCornersEnabled
        adapter.gothCornerRadius = root.gothCornerRadius
        adapter.soundsEnabled = root.soundsEnabled
        adapter.brightnessScale = root.brightnessScale
        adapter.batteryChargeLimit = root.batteryChargeLimit
        adapter.preferredBattery = root.preferredBattery
        adapter.networkAutoScan = root.networkAutoScan
        adapter.clipboardMaxItems = root.clipboardMaxItems
        adapter.notificationMaxVisible = root.notificationMaxVisible
        adapter.notificationMaxQueued = root.notificationMaxQueued
        adapter.hiddenOutputDeviceNames = root.hiddenOutputDeviceNames
        adapter.barWidgets = root.barWidgets
        fileView.writeAdapter()
    }
}
