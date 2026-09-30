pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import Quickshell.Io
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Overlays
import qs.Modules.Osd.Components

Item {
    id: root

    property var barRef: null
    property bool shouldShow: false
    property string osdIcon: "volume_up"
    property real osdValue: 0
    property bool osdMuted: false
    property bool shouldShowText: false
    property string textOsdIcon: ""
    property string textOsdText: ""
    property bool capslockOn: false
    property bool numlockOn: true
    readonly property bool isIslandMode: MatusConfig.bar.mode === "island" || MatusConfig.bar.mode === "dynamic_island"
    // Suppresses reactive OSD during startup while services read initial values.
    // Prevents OSD from firing when Pipewire/backlight report initial state.
    property bool suppressOsd: true

    function showOsd(icon, value, muted) {
        if (root.isIslandMode)
            return;

        root.osdIcon = icon;
        root.osdValue = value;
        root.osdMuted = muted;
        root.shouldShow = true;
        if (!osdProgressLoader.active)
            osdProgressLoader.active = true;

        hideTimer.restart();
    }

    function showTextOsd(icon, text) {
        if (root.isIslandMode)
            return;

        root.textOsdIcon = icon;
        root.textOsdText = text;
        root.shouldShowText = true;
        if (!osdTextLoader.active)
            osdTextLoader.active = true;

        textHideTimer.restart();
    }

    Component.onCompleted: {
        if (MatusDaemonService.isConnected)
            MatusDaemonService.send("get_keyboard_locks");
    }

    // 2-second grace period after shell startup — Pipewire and FileView report
    // initial values which would trigger false OSD popups. After this timer fires,
    // the reactive Connections below are enabled and show OSD for real changes.
    Timer {
        interval: 2000
        running: true
        onTriggered: root.suppressOsd = false
    }

    // Auto-hide countdowns for each OSD kind
    Timer {
        id: hideTimer

        interval: 1500
        onTriggered: root.shouldShow = false
    }

    Timer {
        id: textHideTimer

        interval: 1500
        onTriggered: root.shouldShowText = false
    }

    // External modules (ColorPicker etc.) request text OSDs through MatusOverlays
    Connections {
        function onShowTextOsd(icon, text) {
            root.showTextOsd(icon, text);
        }

        target: MatusOverlays
    }

    // Reactive volume OSD — watches Pipewire-driven property changes in
    // MatusAudioService. This covers all external volume changes (wireplumber
    // handling laptop XF86Audio keys, wpctl, pavucontrol, etc.). For PC users
    // who bind volume to non-XF86 keys (Super+up/down), the GlobalShortcuts
    // below handle both volume change and OSD display — the reactive show
    // here is redundant but harmless (just restarts the hide timer).
    // See docs/system-integration.md section 5.8 for the full OSD architecture.
    Connections {
        function onOutputVolumeChanged() {
            if (MatusAudioService._osdSuppressed)
                return;

            root.showOsd("volume_up", MatusAudioService.outputVolume, MatusAudioService.outputMuted);
            MatusLogger.log("OSD", "Volume changed: " + MatusAudioService.outputVolume);
        }

        function onOutputMutedChanged() {
            if (MatusAudioService._osdSuppressed)
                return;

            root.showOsd("volume_up", MatusAudioService.outputVolume, MatusAudioService.outputMuted);
            MatusLogger.log("OSD", "Mute changed: " + MatusAudioService.outputMuted);
        }

        enabled: !root.suppressOsd
        target: MatusAudioService
    }

    // Reactive brightness OSD — watches daemon-driven property changes in
    // MatusDisplayService. Covers external changes (laptop ACPI Fn keys,
    // sysfs changes polled by the daemon, or logind). Dragging CC sliders
    // calls suppressOsd().
    Connections {
        function onBrightnessChanged() {
            if (MatusDisplayService._osdSuppressed)
                return;

            root.showOsd("brightness_high", MatusDisplayService.brightness, false);
            MatusLogger.log("OSD", "Brightness changed: " + MatusDisplayService.brightness);
        }

        enabled: !root.suppressOsd
        target: MatusDisplayService
    }

    Connections {
        function onConfigReloadedExternally() {
            if (!root.suppressOsd)
                root.showTextOsd("sync", "Config Reloaded");
        }

        target: MatusConfig
    }

    Connections {
        function onThemeModeChanged() {
            if (root.suppressOsd)
                return;

            const icon = Theming.currentTheme === "dark" ? "dark_mode" : "light_mode";
            const label = Theming.currentTheme === "dark" ? "Dark Theme" : "Light Theme";
            root.showTextOsd(icon, label);
        }

        target: Theming
    }

    Connections {
        function onRawEvent(event) {
            if (event.name === "activelayout") {
                const parts = event.data.split(",");
                if (parts.length >= 2) {
                    const layout = parts[1].trim();
                    root.showTextOsd("keyboard", layout);
                    MatusLogger.log("OSD", "Layout changed: " + layout);
                }
            }
        }

        target: Hyprland
    }

    Connections {
        id: networkConn

        property string prevStatus: MatusNetworkService.networkStatus
        property string prevSSID: MatusNetworkService.currentWifiSSID

        function onNetworkStatusChanged() {
            const current = MatusNetworkService.networkStatus;
            if (root.suppressOsd) {
                networkConn.prevStatus = current;
                return;
            }
            if (current === "wifi") {
                const ssid = MatusNetworkService.currentWifiSSID;
                if (ssid !== "")
                    root.showTextOsd("network_wifi", "Connected: " + ssid);
            } else if (current === "ethernet") {
                root.showTextOsd("lan", "Connected: Ethernet");
            } else if (current === "disconnected") {
                if (networkConn.prevStatus === "wifi")
                    root.showTextOsd("signal_wifi_off", "Disconnected: " + networkConn.prevSSID);
                else if (networkConn.prevStatus === "ethernet")
                    root.showTextOsd("signal_wifi_off", "Disconnected: Ethernet");
            }
            networkConn.prevStatus = current;
        }

        function onCurrentWifiSSIDChanged() {
            const ssid = MatusNetworkService.currentWifiSSID;
            if (ssid !== "") {
                networkConn.prevSSID = ssid;
                if (!root.suppressOsd && MatusNetworkService.networkStatus === "wifi")
                    root.showTextOsd("network_wifi", "Connected: " + ssid);
            }
        }

        function onConnectionResult(status) {
            if (root.suppressOsd)
                return;

            if (status === "failed" || status === "timeout" || status === "invalid_password") {
                const ssid = MatusNetworkService.connectingSSID;
                const msg = status === "invalid_password" ? "Wrong password" : "Failed to connect";
                root.showTextOsd("signal_wifi_off", msg + (ssid ? ": " + ssid : ""));
            }
        }

        target: MatusNetworkService
    }

    Connections {
        id: bluetoothConn

        property string prevDevice: ""

        function onConnectionStatusChanged() {
            const status = MatusBluetoothService.connectionStatus;
            const device = MatusBluetoothService.connectingDevice;
            if (device !== "")
                bluetoothConn.prevDevice = device;

            if (root.suppressOsd)
                return;

            if (status === "connected")
                root.showTextOsd("bluetooth", "Connected: " + (device || bluetoothConn.prevDevice));
            else if (status === "disconnected")
                root.showTextOsd("bluetooth_disabled", "Disconnected: " + (device || bluetoothConn.prevDevice));
            else if (status === "failed")
                root.showTextOsd("bluetooth_disabled", "Connection failed: " + (device || bluetoothConn.prevDevice));
        }

        target: MatusBluetoothService
    }

    Connections {
        id: batteryConn

        property bool prevCharging: false
        property int lastThresholdFired: -1

        function onIsChargingChanged() {
            if (root.suppressOsd || MatusBatteryService.testActive || !MatusBatteryService.isPresent)
                return;

            const charging = MatusBatteryService.isCharging;
            if (charging) {
                root.showOsd("battery_charging_full", MatusBatteryService.percentage, false);
                batteryConn.lastThresholdFired = -1; // reset so thresholds re-fire next discharge
            } else if (batteryConn.prevCharging) {
                root.showOsd("battery_full", MatusBatteryService.percentage, false);
            }
            batteryConn.prevCharging = charging;
            MatusLogger.log("OSD", "Charging state: " + (charging ? "plugged" : "unplugged") + " (" + MatusBatteryService.percentage + "%)");
        }

        function onPercentageChanged() {
            if (root.suppressOsd || MatusBatteryService.testActive || !MatusBatteryService.isPresent || MatusBatteryService.isCharging)
                return;

            const pct = MatusBatteryService.percentage;
            // ponytail: thresholds hardcoded; add MatusConfig.lowBatteryThreshold if users ask.
            const thresholds = [20, 15, 10];
            let fired = -1;
            for (let i = thresholds.length - 1; i >= 0; i--) {
                if (pct <= thresholds[i]) {
                    fired = thresholds[i];
                    break;
                }
            }
            // Only fire when crossing into a new (lower) threshold — avoids repeat OSD
            // on every 1% drop within the same band. Resets when charging starts.
            if (fired !== -1 && fired !== batteryConn.lastThresholdFired) {
                batteryConn.lastThresholdFired = fired;
                const icon = fired <= 10 ? "battery_alert" : "battery_1_bar";
                root.showTextOsd(icon, "Low Battery: " + pct + "%");
                MatusLogger.log("OSD", "Low battery threshold " + fired + " crossed (" + pct + "%)");

                // Persistent notification at the lowest threshold — survives in
                // the notification history panel. Routes through Matushell's own
                // NotificationServer via D-Bus (fire-and-forget).
                if (fired <= 10) {
                    MatusNotificationService.sendNotification("battery_alert", "Critical Battery", "Battery at " + pct + "% — connect charger", true, "Matushell");
                }
            }
        }

        target: MatusBatteryService
        Component.onCompleted: batteryConn.prevCharging = MatusBatteryService.isCharging
    }

    Connections {
        property bool initialized: false

        function onKeyboardLocksReceived(data) {
            if (!data)
                return;

            const newCaps = data.capsLock ?? false;
            const newNum = data.numLock ?? false;

            if (initialized) {
                if (root.capslockOn !== newCaps) {
                    root.showTextOsd(newCaps ? "shift_lock" : "shift_lock_off", "Caps Lock: " + (newCaps ? "On" : "Off"));
                    MatusLogger.log("OSD", "Caps lock: " + (newCaps ? "on" : "off"));
                }
                if (root.numlockOn !== newNum) {
                    root.showTextOsd("keyboard_lock", "Num Lock: " + (newNum ? "On" : "Off"));
                    MatusLogger.log("OSD", "Num lock: " + (newNum ? "on" : "off"));
                }
            } else {
                initialized = true;
            }

            root.capslockOn = newCaps;
            root.numlockOn = newNum;
        }

        function onIsConnectedChanged() {
            if (MatusDaemonService.isConnected)
                MatusDaemonService.send("get_keyboard_locks");
        }

        target: MatusDaemonService
    }

    // Volume/brightness GlobalShortcuts — volume binds are the PC fallback
    // (Super+up/down/m). XF86Audio binds are intentionally NOT registered in
    // Hyprland config to avoid double-stepping on laptops where wireplumber
    // also handles those keys. See binds-matus.conf and docs/system-integration.md 5.8.
    GlobalShortcut {
        appid: "matushell"
        name: "volumeUp"
        description: "Volume up"
        onPressed: {
            const newVol = Math.max(0, Math.min(100, MatusAudioService.outputVolume + 5));
            MatusAudioService.setOutputVolume(newVol);
            MatusLogger.log("OSD", "Volume up: " + newVol);
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "volumeDown"
        description: "Volume down"
        onPressed: {
            const newVol = Math.max(0, Math.min(100, MatusAudioService.outputVolume - 5));
            MatusAudioService.setOutputVolume(newVol);
            MatusLogger.log("OSD", "Volume down: " + newVol);
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "volumeMute"
        description: "Toggle mute"
        onPressed: {
            MatusAudioService.toggleOutputMute();
            MatusLogger.log("OSD", "Mute toggled: " + MatusAudioService.outputMuted);
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "brightnessUp"
        description: "Brightness up"
        onPressed: {
            const newBri = Math.max(1, Math.min(100, MatusDisplayService.brightness + 5));
            MatusDisplayService.setBrightness(newBri);
            MatusLogger.log("OSD", "Brightness up: " + newBri);
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "brightnessDown"
        description: "Brightness down"
        onPressed: {
            const newBri = Math.max(1, Math.min(100, MatusDisplayService.brightness - 5));
            MatusDisplayService.setBrightness(newBri);
            MatusLogger.log("OSD", "Brightness down: " + newBri);
        }
    }

    // Progress OSD window (volume, brightness, battery)
    // Destroyable loader, destroyed on closeFinished
    MatusDestroyableLoader {
        id: osdProgressLoader

        active: false
        visible: active
        initInterval: 0

        sourceComponent: OsdPanelWindow {
            barRef: root.barRef
            implicitWidth: osdBar.implicitWidth
            implicitHeight: osdBar.implicitHeight + Theming.spacingMd
            visible: root.shouldShow || osdBar.showProgress > 0

            OsdProgress {
                id: osdBar

                property bool ready: false
                property real showProgress: (ready && root.shouldShow) ? 1 : 0

                iconName: root.osdMuted ? "volume_off" : root.osdIcon
                value: root.osdMuted ? 0 : root.osdValue / 100
                label: root.osdMuted ? "Mute" : Math.round(root.osdValue) + "%"
                opacity: root.shouldShow ? 1 : showProgress
                transformOrigin: Item.Top
                scale: showProgress * 0.08 + 0.92
                y: Theming.spacingMd + (1 - showProgress) * -Theming.spacingMd
                layer.enabled: showProgress > 0 && showProgress < 1
                layer.smooth: true
                Component.onCompleted: ready = true

                Behavior on showProgress {
                    MatusAnim {
                        type: MatusAnim.StandardSmall
                    }
                }
            }
        }
    }

    // Text OSD window (network, bluetooth, keyboard, low battery)
    // Destroyable loader, destroyed on closeFinished
    MatusDestroyableLoader {
        id: osdTextLoader

        active: false
        visible: active
        initInterval: 0

        sourceComponent: OsdPanelWindow {
            barRef: root.barRef
            implicitWidth: textOsdInner.implicitWidth
            implicitHeight: textOsdInner.implicitHeight + Theming.spacingMd
            visible: root.shouldShowText || textOsdInner.showProgress > 0

            OsdText {
                id: textOsdInner

                property bool ready: false
                property real showProgress: (ready && root.shouldShowText) ? 1 : 0

                iconName: root.textOsdIcon
                text: root.textOsdText
                opacity: root.shouldShowText ? 1 : showProgress
                transformOrigin: Item.Top
                scale: showProgress * 0.08 + 0.92
                y: Theming.spacingMd + (1 - showProgress) * -Theming.spacingMd
                layer.enabled: showProgress > 0 && showProgress < 1
                layer.smooth: true
                Component.onCompleted: ready = true

                Behavior on showProgress {
                    MatusAnim {
                        type: MatusAnim.StandardSmall
                    }
                }
            }
        }
    }
}
