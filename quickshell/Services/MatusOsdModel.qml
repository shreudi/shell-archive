pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Services

// Shared OSD detection model: the single reactive watcher for every OSD source
// (audio, brightness, battery, network, bluetooth, keyboard layout/locks, theme,
// config reload, external MatusOverlays requests). Both views — the standalone
// OSD window (Modules/Osd) and the DynamicIsland rest state — bind to the state
// below and render it their own way, so a new OSD source is added here once,
// never per view. See .agents/docs/architecture/system-services.md §3 for the OSD split.
Item {
    id: root

    // --- Public API ---
    // Progress OSD (volume / brightness / battery) — value is clamped 0-100,
    // zeroed while muted.
    property bool progressActive: false
    property string progressIcon: "volume_up"
    property real progressValue: 0
    property bool progressMuted: false
    // Text OSD (network / bluetooth / keyboard / theme / external requests).
    property bool textActive: false
    property string textIcon: ""
    property string textText: ""

    readonly property bool fullscreenActive: MatusHyprlandState.isMonitorFullscreen(Hyprland.focusedMonitor)
    readonly property bool fullscreenSuppressed: fullscreenActive && (!MatusConfig.appearance.osdFullscreenPopups || MatusState.disableShellOnFullscreen)

    // --- Local State ---
    // 2-second startup grace — Pipewire and backlight report initial values
    // which would trigger false OSD popups; services' own osdSuppressed flags
    // cover CC slider interactions on top of this.
    property bool suppressOsd: true
    property bool capslockOn: false
    property bool numlockOn: true

    // --- Functions ---
    function showProgressOsd(icon, value, muted) {
        if (root.suppressOsd || root.fullscreenSuppressed)
            return
        root.textActive = false
        root.progressIcon = icon
        root.progressValue = Math.max(0, Math.min(100, value))
        root.progressMuted = muted
        root.progressActive = true
        hideTimer.restart()
    }

    function showTextOsd(icon, text) {
        if (root.suppressOsd || root.fullscreenSuppressed)
            return
        root.progressActive = false
        root.textIcon = icon
        root.textText = text
        root.textActive = true
        hideTimer.restart()
    }

    function volumeIcon() {
        const vol = MatusAudioService.outputVolume
        return MatusAudioService.outputMuted ? "volume_off" : (vol === 0 ? "volume_mute" : vol < 50 ? "volume_down" : "volume_up")
    }

    Component.onCompleted: {
        if (MatusDaemonService.isConnected)
            MatusDaemonService.send("get_keyboard_locks")
    }

    // Entering a suppressed fullscreen dismisses an already-visible OSD
    onFullscreenSuppressedChanged: {
        if (root.fullscreenSuppressed) {
            root.progressActive = false
            root.textActive = false
            MatusLogger.log("OSD", "Fullscreen suppressed, dismissing OSD")
        }
    }

    // 2-second startup grace period (needed)
    Timer {
        interval: 2000
        running: true
        repeat: false
        onTriggered: root.suppressOsd = false
    }

    // Auto-hide countdown shared by both OSD kinds — showing one kind replaces
    // the other (single-OSD-at-a-time semantics).
    Timer {
        id: hideTimer

        interval: 1500
        onTriggered: {
            root.progressActive = false
            root.textActive = false
        }
    }

    // External modules (ColorPicker etc.) request text OSDs through MatusOverlays
    Connections {
        function onShowTextOsd(icon, text) {
            root.showTextOsd(icon, text)
        }

        target: MatusOverlays
    }

    // Reactive volume OSD — watches Pipewire-driven property changes in
    // MatusAudioService. This covers all external volume changes (wireplumber
    // handling laptop XF86Audio keys, wpctl, pavucontrol, etc.). For PC users
    // who bind volume to non-XF86 keys (Super+up/down), the GlobalShortcuts in
    // the OSD window host handle both volume change and OSD display — the
    // reactive show here is redundant but harmless (just restarts the hide timer).
    Connections {
        function onOutputVolumeChanged() {
            if (MatusAudioService.osdSuppressed)
                return
            root.showProgressOsd(root.volumeIcon(), MatusAudioService.outputMuted ? 0 : MatusAudioService.outputVolume, MatusAudioService.outputMuted)
            MatusLogger.log("OSD", "Volume changed: " + MatusAudioService.outputVolume)
        }

        function onOutputMutedChanged() {
            if (MatusAudioService.osdSuppressed)
                return
            root.showProgressOsd(root.volumeIcon(), MatusAudioService.outputMuted ? 0 : MatusAudioService.outputVolume, MatusAudioService.outputMuted)
            MatusLogger.log("OSD", "Mute changed: " + MatusAudioService.outputMuted)
        }

        target: MatusAudioService
    }

    // Reactive brightness OSD — watches daemon-driven property changes in
    // MatusDisplayService. Covers external changes (laptop ACPI Fn keys,
    // sysfs changes polled by the daemon, or logind). Dragging CC sliders
    // calls suppressOsd().
    Connections {
        function onBrightnessChanged() {
            if (MatusDisplayService.osdSuppressed || !MatusDisplayService.available)
                return
            const bri = MatusDisplayService.brightness
            root.showProgressOsd(bri > 60 ? "brightness_high" : bri > 25 ? "brightness_medium" : "brightness_low", bri, false)
            MatusLogger.log("OSD", "Brightness changed: " + bri)
        }

        target: MatusDisplayService
    }

    // Reactive battery OSD — charging state transitions show a progress OSD;
    // discharging threshold crossings show a text OSD, and the lowest threshold
    // also raises a persistent notification (survives in the history panel).
    Connections {
        id: batteryConn

        property bool prevCharging: false
        property int lastThresholdFired: -1

        function onIsChargingChanged() {
            if (root.suppressOsd || MatusBatteryService.testActive || !MatusBatteryService.isPresent)
                return
            const charging = MatusBatteryService.isCharging
            if (charging) {
                root.showProgressOsd("battery_charging_full", MatusBatteryService.percentage, false)
                batteryConn.lastThresholdFired = -1
                // reset so thresholds re-fire next discharge
            } else if (batteryConn.prevCharging) {
                root.showProgressOsd("battery_full", MatusBatteryService.percentage, false)
            }
            batteryConn.prevCharging = charging
            MatusLogger.log("OSD", "Charging state: " + (charging ? "plugged" : "unplugged") + " (" + MatusBatteryService.percentage + "%)")
        }

        function onPercentageChanged() {
            if (root.suppressOsd || MatusBatteryService.testActive || !MatusBatteryService.isPresent || MatusBatteryService.isCharging)
                return
            const pct = MatusBatteryService.percentage
            // ponytail: thresholds hardcoded; add MatusConfig.lowBatteryThreshold if users ask.
            const thresholds = [20, 15, 10]
            let fired = -1
            for (let i = thresholds.length - 1; i >= 0; i--) {
                if (pct <= thresholds[i]) {
                    fired = thresholds[i]
                    break
                }
            }
            // Only fire when crossing into a new (lower) threshold — avoids repeat OSD
            // on every 1% drop within the same band. Resets when charging starts.
            if (fired !== -1 && fired !== batteryConn.lastThresholdFired) {
                batteryConn.lastThresholdFired = fired
                const icon = fired <= 10 ? "battery_alert" : "battery_1_bar"
                root.showTextOsd(icon, "Low Battery: " + pct + "%")
                MatusLogger.log("OSD", "Low battery threshold " + fired + " crossed (" + pct + "%)")

                // Persistent notification at the lowest threshold — survives in
                // the notification history panel. Routes through Matushell's own
                // NotificationServer via D-Bus (fire-and-forget).
                if (fired <= 10) {
                    MatusNotificationService.sendNotification("battery_alert", "Critical Battery", "Battery at " + pct + "% — connect charger", true, "Matushell")
                }
            }
        }

        target: MatusBatteryService
        Component.onCompleted: batteryConn.prevCharging = MatusBatteryService.isCharging
    }

    // Reactive network OSD — status transitions and wifi connect failures.
    Connections {
        id: networkConn

        property string prevStatus: MatusNetworkService.networkStatus
        property string prevSSID: MatusNetworkService.currentWifiSSID

        function onNetworkStatusChanged() {
            const current = MatusNetworkService.networkStatus
            if (root.suppressOsd) {
                networkConn.prevStatus = current
                return
            }
            if (current === "wifi") {
                const ssid = MatusNetworkService.currentWifiSSID
                if (ssid !== "")
                    root.showTextOsd("network_wifi", "Connected: " + ssid)
            } else if (current === "ethernet") {
                root.showTextOsd("lan", "Connected: Ethernet")
            } else if (current === "disconnected") {
                if (networkConn.prevStatus === "wifi")
                    root.showTextOsd("signal_wifi_off", "Disconnected: " + networkConn.prevSSID)
                else if (networkConn.prevStatus === "ethernet")
                    root.showTextOsd("signal_wifi_off", "Disconnected: Ethernet")
            }
            networkConn.prevStatus = current
        }

        function onCurrentWifiSSIDChanged() {
            const ssid = MatusNetworkService.currentWifiSSID
            if (ssid !== "") {
                networkConn.prevSSID = ssid
                if (!root.suppressOsd && MatusNetworkService.networkStatus === "wifi")
                    root.showTextOsd("network_wifi", "Connected: " + ssid)
            }
        }

        function onConnectionResult(status) {
            if (root.suppressOsd)
                return
            if (status === "failed" || status === "timeout" || status === "invalid_password") {
                const ssid = MatusNetworkService.connectingSSID
                const msg = status === "invalid_password" ? "Wrong password" : "Failed to connect"
                root.showTextOsd("signal_wifi_off", msg + (ssid ? ": " + ssid : ""))
            }
        }

        target: MatusNetworkService
    }

    // Reactive bluetooth OSD — device connect/disconnect/failure transitions.
    Connections {
        id: bluetoothConn

        property string prevDevice: ""

        function onConnectionStatusChanged() {
            const status = MatusBluetoothService.connectionStatus
            const device = MatusBluetoothService.connectingDevice
            if (device !== "")
                bluetoothConn.prevDevice = device

            if (root.suppressOsd)
                return
            if (status === "connected")
                root.showTextOsd("bluetooth", "Connected: " + (device || bluetoothConn.prevDevice))
            else if (status === "disconnected")
                root.showTextOsd("bluetooth_disabled", "Disconnected: " + (device || bluetoothConn.prevDevice))
            else if (status === "failed")
                root.showTextOsd("bluetooth_disabled", "Connection failed: " + (device || bluetoothConn.prevDevice))
        }

        target: MatusBluetoothService
    }

    // Keyboard layout OSD — Hyprland emits activelayout on every layout switch.
    Connections {
        function onRawEvent(event) {
            if (event.name === "activelayout") {
                const parts = event.data.split(",")
                if (parts.length >= 2) {
                    const layout = parts[1].trim()
                    root.showTextOsd("keyboard", layout)
                    MatusLogger.log("OSD", "Layout changed: " + layout)
                }
            }
        }

        target: Hyprland
    }

    // Caps/Num lock OSD — the Go daemon pushes keyboard lock state; the
    // first received payload only seeds state (no OSD on boot).
    Connections {
        property bool initialized: false

        function onKeyboardLocksReceived(data) {
            if (!data)
                return
            const newCaps = data.capsLock ?? false
            const newNum = data.numLock ?? false

            if (initialized) {
                if (root.capslockOn !== newCaps) {
                    root.showTextOsd(newCaps ? "shift_lock" : "shift_lock_off", "Caps Lock: " + (newCaps ? "On" : "Off"))
                    MatusLogger.log("OSD", "Caps lock: " + (newCaps ? "on" : "off"))
                }
                if (root.numlockOn !== newNum) {
                    root.showTextOsd("keyboard_lock", "Num Lock: " + (newNum ? "On" : "Off"))
                    MatusLogger.log("OSD", "Num lock: " + (newNum ? "on" : "off"))
                }
            } else {
                initialized = true
            }

            root.capslockOn = newCaps
            root.numlockOn = newNum
        }

        function onIsConnectedChanged() {
            if (MatusDaemonService.isConnected)
                MatusDaemonService.send("get_keyboard_locks")
        }

        target: MatusDaemonService
    }

    // Theme switch OSD.
    Connections {
        function onThemeModeChanged() {
            if (root.suppressOsd)
                return
            const icon = Theming.currentTheme === "dark" ? "dark_mode" : "light_mode"
            const label = Theming.currentTheme === "dark" ? "Dark Theme" : "Light Theme"
            root.showTextOsd(icon, label)
        }

        target: Theming
    }

    // Theme change rejected (OLED dark-lock) — shared feedback for every
    // caller: launcher commands, Hub theme tiles, shortcuts, widget, IPC.
    Connections {
        function onThemeChangeBlocked(reason) {
            root.showTextOsd("block", reason)
        }

        target: Theming
    }

    // External config reload OSD.
    Connections {
        function onConfigReloadedExternally() {
            if (!root.suppressOsd)
                root.showTextOsd("sync", "Config Reloaded")
        }

        target: MatusConfig
    }
}
