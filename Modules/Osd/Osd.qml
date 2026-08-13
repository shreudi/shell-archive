import QtQuick
import Quickshell.Hyprland
import Quickshell.Io
import qs.Core
import qs.Services
import qs.Components.Osd
import qs.Components.Overlays

Item {
    id: root

    property var barWindowRef: null
    property bool shouldShow: false
    property string osdIcon: "volume_up"
    property real osdValue: 0
    property bool osdMuted: false
    property bool shouldShowText: false
    property string textOsdIcon: ""
    property string textOsdText: ""
    property bool _capslockOn: false
    property bool _numlockOn: true
    // Suppresses reactive OSD during startup while services read initial values.
    // Prevents OSD from firing when Pipewire/backlight report initial state.
    property bool _suppressOsd: true

    function showOsd(icon, value, muted) {
        root.osdIcon = icon;
        root.osdValue = value;
        root.osdMuted = muted;
        root.shouldShow = true;
        if (!osdProgressLoader.active)
            osdProgressLoader.active = true;

        hideTimer.restart();
    }

    function showTextOsd(icon, text) {
        root.textOsdIcon = icon;
        root.textOsdText = text;
        root.shouldShowText = true;
        if (!osdTextLoader.active)
            osdTextLoader.active = true;

        textHideTimer.restart();
    }

    Connections {
        function onShowTextOsd(icon, text) {
            root.showTextOsd(icon, text);
        }

        target: MatusOverlays
    }

    // 2-second grace period after shell startup — Pipewire and FileView report
    // initial values which would trigger false OSD popups. After this timer fires,
    // the reactive Connections below are enabled and show OSD for real changes.
    Timer {
        interval: 2000
        running: true
        onTriggered: root._suppressOsd = false
    }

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

            showOsd("volume_up", MatusAudioService.outputVolume, MatusAudioService.outputMuted);
            MatusLogger.log("OSD", "Volume changed: " + MatusAudioService.outputVolume);
        }

        function onOutputMutedChanged() {
            if (MatusAudioService._osdSuppressed)
                return;

            showOsd("volume_up", MatusAudioService.outputVolume, MatusAudioService.outputMuted);
            MatusLogger.log("OSD", "Mute changed: " + MatusAudioService.outputMuted);
        }

        enabled: !root._suppressOsd
        target: MatusAudioService
    }

    Connections {
        function onConfigReloadedExternally() {
            if (!root._suppressOsd)
                root.showTextOsd("sync", "Config Reloaded");
        }

        target: MatusConfig
    }

    Connections {
        function onThemeModeChanged() {
            if (root._suppressOsd)
                return;

            var icon = Theming.currentTheme === "dark" ? "dark_mode" : "light_mode";
            var label = Theming.currentTheme === "dark" ? "Dark Theme" : "Light Theme";
            root.showTextOsd(icon, label);
        }

        target: Theming
    }

    // Volume GlobalShortcuts — used by PC fallback binds (Super+up/down/m).
    // XF86Audio binds are intentionally NOT registered in Hyprland config
    // to avoid double-stepping on laptops where wireplumber also handles
    // those keys. See binds-matus.conf and docs/system-integration.md 5.8.
    GlobalShortcut {
        appid: "matushell"
        name: "volumeUp"
        description: "Volume up"
        onPressed: {
            const newVol = Math.max(0, Math.min(100, MatusAudioService.outputVolume + 5));
            MatusAudioService.setOutputVolume(newVol);
            showOsd("volume_up", MatusAudioService.outputVolume, MatusAudioService.outputMuted);
            MatusLogger.log("OSD", "Volume up: " + MatusAudioService.outputVolume);
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "volumeDown"
        description: "Volume down"
        onPressed: {
            const newVol = Math.max(0, Math.min(100, MatusAudioService.outputVolume - 5));
            MatusAudioService.setOutputVolume(newVol);
            showOsd("volume_up", MatusAudioService.outputVolume, MatusAudioService.outputMuted);
            MatusLogger.log("OSD", "Volume down: " + MatusAudioService.outputVolume);
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "volumeMute"
        description: "Toggle mute"
        onPressed: {
            MatusAudioService.toggleOutputMute();
            showOsd("volume_up", MatusAudioService.outputVolume, MatusAudioService.outputMuted);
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
            showOsd("brightness_high", MatusDisplayService.brightness, false);
            MatusLogger.log("OSD", "Brightness up: " + MatusDisplayService.brightness);
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "brightnessDown"
        description: "Brightness down"
        onPressed: {
            const newBri = Math.max(1, Math.min(100, MatusDisplayService.brightness - 5));
            MatusDisplayService.setBrightness(newBri);
            showOsd("brightness_high", MatusDisplayService.brightness, false);
            MatusLogger.log("OSD", "Brightness down: " + MatusDisplayService.brightness);
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "capslock"
        description: "Caps lock state"
        onPressed: {
            root._capslockOn = !root._capslockOn;
            showTextOsd(root._capslockOn ? "shift_lock" : "shift_lock_off", "Caps Lock: " + (root._capslockOn ? "On" : "Off"));
            MatusLogger.log("OSD", "Caps lock: " + (root._capslockOn ? "on" : "off"));
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "numlock"
        description: "Num lock state"
        onPressed: {
            root._numlockOn = !root._numlockOn;
            showTextOsd("keyboard_lock", "Num Lock: " + (root._numlockOn ? "On" : "Off"));
            MatusLogger.log("OSD", "Num lock: " + (root._numlockOn ? "on" : "off"));
        }
    }

    Process {
        id: initLockStateProc

        command: ["sh", "-c", "c=$(cat /sys/class/leds/*::capslock/brightness 2>/dev/null | head -1); n=$(cat /sys/class/leds/*::numlock/brightness 2>/dev/null | head -1); echo \"$c $n\""]
        running: true

        stdout: StdioCollector {
            onStreamFinished: {
                var parts = this.text.trim().split(" ");
                if (parts.length >= 1)
                    root._capslockOn = parts[0] === "1";

                if (parts.length >= 2)
                    root._numlockOn = parts[1] === "1";
            }
        }
    }

    Connections {
        function onRawEvent(event) {
            if (event.name === "activelayout") {
                var parts = event.data.split(",");
                if (parts.length >= 2) {
                    var layout = parts[1].trim();
                    showTextOsd("keyboard", layout);
                    MatusLogger.log("OSD", "Layout changed: " + layout);
                }
            }
        }

        target: Hyprland
    }

    Connections {
        property string _prevStatus: MatusNetworkService.networkStatus
        property string _prevSSID: MatusNetworkService.currentWifiSSID

        function onNetworkStatusChanged() {
            const current = MatusNetworkService.networkStatus;
            if (root._suppressOsd) {
                _prevStatus = current;
                return;
            }
            if (current === "wifi") {
                const ssid = MatusNetworkService.currentWifiSSID;
                if (ssid !== "")
                    root.showTextOsd("network_wifi", "Connected: " + ssid);
            } else if (current === "ethernet") {
                root.showTextOsd("lan", "Connected: Ethernet");
            } else if (current === "disconnected") {
                if (_prevStatus === "wifi")
                    root.showTextOsd("signal_wifi_off", "Disconnected: " + _prevSSID);
                else if (_prevStatus === "ethernet")
                    root.showTextOsd("signal_wifi_off", "Disconnected: Ethernet");
            }
            _prevStatus = current;
        }

        function onCurrentWifiSSIDChanged() {
            const ssid = MatusNetworkService.currentWifiSSID;
            if (ssid !== "") {
                _prevSSID = ssid;
                if (!root._suppressOsd && MatusNetworkService.networkStatus === "wifi")
                    root.showTextOsd("network_wifi", "Connected: " + ssid);
            }
        }

        function onConnectionResult(status) {
            if (root._suppressOsd)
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
        property string _prevDevice: ""

        function onConnectionStatusChanged() {
            const status = MatusBluetoothService.connectionStatus;
            const device = MatusBluetoothService.connectingDevice;
            if (device !== "")
                _prevDevice = device;

            if (root._suppressOsd)
                return;

            if (status === "connected")
                root.showTextOsd("bluetooth", "Connected: " + (device || _prevDevice));
            else if (status === "disconnected")
                root.showTextOsd("bluetooth_disabled", "Disconnected: " + (device || _prevDevice));
            else if (status === "failed")
                root.showTextOsd("bluetooth_disabled", "Connection failed: " + (device || _prevDevice));
        }

        target: MatusBluetoothService
    }

    Connections {
        property bool _prevCharging: false
        property int _lastThresholdFired: -1

        Component.onCompleted: _prevCharging = MatusBatteryService.isCharging

        function onIsChargingChanged() {
            if (root._suppressOsd || !MatusBatteryService.isPresent)
                return;

            const charging = MatusBatteryService.isCharging;
            if (charging) {
                root.showOsd("battery_charging_full", MatusBatteryService.percentage, false);
                _lastThresholdFired = -1; // reset so thresholds re-fire next discharge
            } else if (_prevCharging) {
                root.showOsd("battery_full", MatusBatteryService.percentage, false);
            }
            _prevCharging = charging;
            MatusLogger.log("OSD", "Charging state: " + (charging ? "plugged" : "unplugged") + " (" + MatusBatteryService.percentage + "%)");
        }

        function onPercentageChanged() {
            if (root._suppressOsd || !MatusBatteryService.isPresent || MatusBatteryService.isCharging)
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
            if (fired !== -1 && fired !== _lastThresholdFired) {
                _lastThresholdFired = fired;
                const icon = fired <= 10 ? "battery_alert" : "battery_1_bar";
                root.showTextOsd(icon, "Low Battery: " + pct + "%");
                MatusLogger.log("OSD", "Low battery threshold " + fired + " crossed (" + pct + "%)");

                // Persistent notification at the lowest threshold — survives in
                // the notification history panel. Routes through Matushell's own
                // NotificationServer via D-Bus (fire-and-forget).
                if (fired <= 10) {
                    Quickshell.execDetached(["notify-send", "--urgency=critical", "--icon=battery_alert", "Critical Battery", "Battery at " + pct + "% — connect charger"]);
                }
            }
        }

        target: MatusBatteryService
    }

    MatusDestroyableLoader {
        id: osdProgressLoader

        active: false
        visible: active
        initInterval: 0

        sourceComponent: OsdPanelWindow {
            barWindowRef: root.barWindowRef
            implicitWidth: osdBar.implicitWidth
            implicitHeight: osdBar.implicitHeight + Theming.spacingMd
            visible: root.shouldShow || osdBar._showProgress > 0

            onVisibleChanged: {
                if (!visible)
                    osdProgressLoader.active = false;
            }

            MatusOsdProgress {
                id: osdBar

                property bool _ready: false
                property real _showProgress: (_ready && root.shouldShow) ? 1 : 0

                iconName: root.osdMuted ? "volume_off" : root.osdIcon
                value: root.osdMuted ? 0 : root.osdValue / 100
                label: root.osdMuted ? "Mute" : Math.round(root.osdValue) + "%"
                opacity: root.shouldShow ? 1 : _showProgress
                transformOrigin: Item.Top
                scale: _showProgress * 0.08 + 0.92
                y: Theming.spacingMd + (1 - _showProgress) * -Theming.spacingMd
                layer.enabled: _showProgress > 0 && _showProgress < 1
                layer.smooth: true
                Component.onCompleted: _ready = true

                Behavior on _showProgress {
                    NumberAnimation {
                        duration: Theming.plainDurationShort4
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastEffects
                    }
                }
            }
        }
    }

    MatusDestroyableLoader {
        id: osdTextLoader

        active: false
        visible: active
        initInterval: 0

        sourceComponent: OsdPanelWindow {
            barWindowRef: root.barWindowRef
            implicitWidth: textOsdInner.implicitWidth
            implicitHeight: textOsdInner.implicitHeight + Theming.spacingMd
            visible: root.shouldShowText || textOsdInner._showProgress > 0

            onVisibleChanged: {
                if (!visible)
                    osdTextLoader.active = false;
            }

            MatusOsdText {
                id: textOsdInner

                property bool _ready: false
                property real _showProgress: (_ready && root.shouldShowText) ? 1 : 0

                iconName: root.textOsdIcon
                text: root.textOsdText
                opacity: root.shouldShowText ? 1 : _showProgress
                transformOrigin: Item.Top
                scale: _showProgress * 0.08 + 0.92
                y: Theming.spacingMd + (1 - _showProgress) * -Theming.spacingMd
                layer.enabled: _showProgress > 0 && _showProgress < 1
                layer.smooth: true
                Component.onCompleted: _ready = true

                Behavior on _showProgress {
                    NumberAnimation {
                        duration: Theming.plainDurationShort4
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastEffects
                    }
                }
            }
        }
    }
}
