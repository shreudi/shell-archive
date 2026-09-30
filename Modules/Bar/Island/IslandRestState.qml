pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Mpris
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Sliders
import qs.Components.Visual

// Compact rest state for the Dynamic Island:
// Dynamically cycles across:
// 1. Progress OSD (Volume / Brightness / Battery) matching exact OsdProgress styling
// 2. Text OSD (Network / Bluetooth / Caps Lock / Layout / Theme / Overlays) matching OsdText styling
// 3. Media Player (when audio is playing)
// 4. Clock / Date / Weather (default idle home state)
Item {
    id: root

    // --- Public API ---
    property bool isHovered: false
    property bool expanded: false

    // --- Local State ---
    // Progress OSD State
    property bool progressOsdActive: false
    property string osdIcon: "volume_up"
    property real osdValue: 0
    property string osdLabel: "0%"

    // Text OSD State
    property bool textOsdActive: false
    property string textOsdIcon: ""
    property string textOsdText: ""

    // Startup grace state
    property bool suppressOsd: true
    property bool capslockOn: false
    property bool numlockOn: true

    // Media state
    readonly property var activePlayer: MatusMprisService.activePlayer
    readonly property bool hasMedia: activePlayer !== null && activePlayer.isPlaying
    readonly property string mediaTitle: activePlayer ? (activePlayer.trackTitle || "Playing") : ""
    readonly property string mediaArtist: activePlayer ? (activePlayer.trackArtist || "") : ""
    readonly property string mediaText: mediaArtist !== "" ? (mediaTitle + " • " + mediaArtist) : mediaTitle

    // Clock state
    readonly property string timeString: Qt.formatTime(systemClock.date, MatusConfig.bar.widgets.clock.format)
    readonly property string dateString: Qt.formatDate(systemClock.date, "ddd, MMM d")

    // Active mode: 0 = Progress OSD, 1 = Text OSD, 2 = Media, 3 = Clock/Home
    readonly property int activeMode: progressOsdActive ? 0 : (textOsdActive ? 1 : (hasMedia ? 2 : 3))

    // --- Functions ---
    function showProgressOsd(icon, value, label) {
        if (root.suppressOsd)
            return;
        root.textOsdActive = false;
        root.osdIcon = icon;
        root.osdValue = Math.max(0, Math.min(100, value));
        root.osdLabel = label;
        root.progressOsdActive = true;
        osdHideTimer.restart();
    }

    function showTextOsd(icon, text) {
        if (root.suppressOsd)
            return;
        root.progressOsdActive = false;
        root.textOsdIcon = icon;
        root.textOsdText = text;
        root.textOsdActive = true;
        osdHideTimer.restart();
    }

    // --- Layout & Geometry ---
    implicitWidth: {
        if (activeMode === 0)
            return Math.round(360 * Theming.paddingMultiplier);
        if (activeMode === 1)
            return textOsdRow.implicitWidth + Math.round(32 * Theming.paddingMultiplier);
        if (activeMode === 2)
            return mediaRow.implicitWidth + Math.round(32 * Theming.paddingMultiplier);
        return clockRow.implicitWidth + Math.round(32 * Theming.paddingMultiplier);
    }
    implicitHeight: Theming.barHeight

    Component.onCompleted: {
        if (MatusDaemonService.isConnected)
            MatusDaemonService.send("get_keyboard_locks");
    }

    // System clock for time/date updates
    SystemClock {
        id: systemClock

        precision: SystemClock.Minutes
    }

    Timer {
        interval: 2000
        running: true
        repeat: false
        onTriggered: root.suppressOsd = false
    }

    Timer {
        id: osdHideTimer

        interval: 2000
        repeat: false
        onTriggered: {
            root.progressOsdActive = false;
            root.textOsdActive = false;
        }
    }

    // 1. Audio Volume / Mute
    Connections {
        function onOutputVolumeChanged() {
            if (root.suppressOsd || MatusAudioService.osdSuppressed)
                return;
            const vol = MatusAudioService.outputVolume;
            const muted = MatusAudioService.outputMuted;
            const icon = muted ? "volume_off" : (vol === 0 ? "volume_mute" : vol < 50 ? "volume_down" : "volume_up");
            const label = muted ? "Mute" : vol + "%";
            root.showProgressOsd(icon, muted ? 0 : vol, label);
        }

        function onOutputMutedChanged() {
            if (root.suppressOsd || MatusAudioService.osdSuppressed)
                return;
            const vol = MatusAudioService.outputVolume;
            const muted = MatusAudioService.outputMuted;
            const icon = muted ? "volume_off" : (vol === 0 ? "volume_mute" : vol < 50 ? "volume_down" : "volume_up");
            const label = muted ? "Mute" : vol + "%";
            root.showProgressOsd(icon, muted ? 0 : vol, label);
        }

        target: MatusAudioService
    }

    // 2. Display Brightness
    Connections {
        function onBrightnessChanged() {
            if (root.suppressOsd || MatusDisplayService.osdSuppressed || !MatusDisplayService.available)
                return;
            const bri = MatusDisplayService.brightness;
            const icon = bri > 60 ? "brightness_high" : bri > 25 ? "brightness_medium" : "brightness_low";
            root.showProgressOsd(icon, bri, bri + "%");
        }

        target: MatusDisplayService
    }

    // 3. Battery Events
    Connections {
        id: batteryConn

        property bool prevCharging: false
        property int lastThresholdFired: -1

        function onIsChargingChanged() {
            if (root.suppressOsd || MatusBatteryService.testActive || !MatusBatteryService.isPresent)
                return;
            const charging = MatusBatteryService.isCharging;
            if (charging) {
                root.showProgressOsd("battery_charging_full", MatusBatteryService.percentage, MatusBatteryService.percentage + "%");
                batteryConn.lastThresholdFired = -1;
            } else if (batteryConn.prevCharging) {
                root.showProgressOsd("battery_full", MatusBatteryService.percentage, MatusBatteryService.percentage + "%");
            }
            batteryConn.prevCharging = charging;
        }

        function onPercentageChanged() {
            if (root.suppressOsd || MatusBatteryService.testActive || !MatusBatteryService.isPresent || MatusBatteryService.isCharging)
                return;
            const pct = MatusBatteryService.percentage;
            const thresholds = [20, 15, 10];
            let fired = -1;
            for (let i = thresholds.length - 1; i >= 0; i--) {
                if (pct <= thresholds[i]) {
                    fired = thresholds[i];
                    break;
                }
            }
            if (fired !== -1 && fired !== batteryConn.lastThresholdFired) {
                batteryConn.lastThresholdFired = fired;
                const icon = fired <= 10 ? "battery_alert" : "battery_1_bar";
                root.showTextOsd(icon, "Low Battery: " + pct + "%");
            }
        }

        target: MatusBatteryService
        Component.onCompleted: batteryConn.prevCharging = MatusBatteryService.isCharging
    }

    // 4. Network Status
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

    // 5. Bluetooth Status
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

    // 6. Keyboard Layout & Locks
    Connections {
        function onRawEvent(event) {
            if (event.name === "activelayout") {
                const parts = event.data.split(",");
                if (parts.length >= 2) {
                    const layout = parts[1].trim();
                    root.showTextOsd("keyboard", layout);
                }
            }
        }

        target: Hyprland
    }

    Connections {
        property bool initialized: false

        function onKeyboardLocksReceived(data) {
            if (!data)
                return;
            const newCaps = data.capsLock ?? false;
            const newNum = data.numLock ?? false;
            if (initialized) {
                if (root.capslockOn !== newCaps)
                    root.showTextOsd(newCaps ? "shift_lock" : "shift_lock_off", "Caps Lock: " + (newCaps ? "On" : "Off"));
                if (root.numlockOn !== newNum)
                    root.showTextOsd("keyboard_lock", "Num Lock: " + (newNum ? "On" : "Off"));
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

    // 7. Text OSD requests from MatusOverlays (e.g. ColorPicker, theme mode)
    Connections {
        function onShowTextOsd(icon, text) {
            root.showTextOsd(icon, text);
        }

        target: MatusOverlays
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
        function onConfigReloadedExternally() {
            if (!root.suppressOsd)
                root.showTextOsd("sync", "Config Reloaded");
        }

        target: MatusConfig
    }

    // Centered content container hosting all modes
    Item {
        id: contentStack

        anchors.fill: parent

        // Mode 0: Progress OSD (Volume, Brightness, Battery) — exact OsdProgress styling
        RowLayout {
            id: progressOsdRow

            anchors.fill: parent
            anchors.leftMargin: Theming.spacingLg
            anchors.rightMargin: Theming.spacingLg
            spacing: Theming.spacingSm
            opacity: root.activeMode === 0 ? 1 : 0
            visible: opacity > 0.01

            MatusIcon {
                text: root.osdIcon
                color: Theming.surfaceOn
                font.pixelSize: Theming.fontSizeTitle
                Layout.alignment: Qt.AlignVCenter
                Layout.rightMargin: Theming.spacingXs
            }

            MatusSlider {
                value: root.osdValue / 100
                variant: MatusSlider.Variant.XXS
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                leftPadding: 0
                rightPadding: 0
                topPadding: 0
                bottomPadding: 0
            }

            MatusText {
                text: root.osdLabel
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.DemiBold
                color: Theming.surfaceOn
                Layout.alignment: Qt.AlignVCenter
                Layout.minimumWidth: Math.round(38 * Theming.paddingMultiplier)
                horizontalAlignment: Text.AlignRight
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Mode 1: Text OSD (Network, Bluetooth, Caps Lock, Layout) — exact OsdText styling
        RowLayout {
            id: textOsdRow

            anchors.centerIn: parent
            anchors.verticalCenterOffset: Math.round(1.2 * Theming.fontMultiplier)
            spacing: Theming.spacing
            opacity: root.activeMode === 1 ? 1 : 0
            visible: opacity > 0.01

            MatusIcon {
                text: root.textOsdIcon
                color: Theming.primary
                font.pixelSize: Theming.fontSizeTitle
                Layout.alignment: Qt.AlignVCenter
            }

            MatusText {
                text: root.textOsdText
                color: Theming.surfaceOn
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.DemiBold
                Layout.alignment: Qt.AlignVCenter
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Mode 2: Media Player Pill
        RowLayout {
            id: mediaRow

            anchors.centerIn: parent
            anchors.verticalCenterOffset: Math.round(1.2 * Theming.fontMultiplier)
            spacing: Theming.spacingSm
            opacity: root.activeMode === 2 ? 1 : 0
            visible: opacity > 0.01

            MatusIcon {
                text: (root.activePlayer && root.activePlayer.isPlaying) ? "graphic_eq" : "music_note"
                color: Theming.primary
                font.pixelSize: Theming.iconSizeSm
                Layout.alignment: Qt.AlignVCenter
            }

            MatusText {
                text: root.mediaText
                color: Theming.primary
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.Medium
                elide: Text.ElideRight
                Layout.alignment: Qt.AlignVCenter
                Layout.maximumWidth: Math.round(220 * Theming.paddingMultiplier)
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Mode 3: Clock & Date / Weather Home Pill
        RowLayout {
            id: clockRow

            anchors.centerIn: parent
            anchors.verticalCenterOffset: Math.round(1.2 * Theming.fontMultiplier)
            spacing: Theming.spacingSm
            opacity: root.activeMode === 3 ? 1 : 0
            visible: opacity > 0.01

            MatusIcon {
                text: "schedule"
                color: Theming.primary
                font.pixelSize: Theming.iconSizeSm
                Layout.alignment: Qt.AlignVCenter
            }

            MatusText {
                text: root.timeString
                color: Theming.primary
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.DemiBold
                Layout.alignment: Qt.AlignVCenter
            }

            MatusText {
                text: "•"
                color: Theming.primary
                opacity: 0.5
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.Medium
                Layout.alignment: Qt.AlignVCenter
            }

            MatusText {
                text: root.dateString
                color: Theming.primary
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.Medium
                Layout.alignment: Qt.AlignVCenter
            }

            // Weather chip if available
            RowLayout {
                visible: MatusWeatherService.temperature !== ""
                spacing: Math.round(3 * Theming.fontMultiplier)
                Layout.alignment: Qt.AlignVCenter

                MatusText {
                    text: "•"
                    color: Theming.primary
                    opacity: 0.5
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Medium
                }

                MatusIcon {
                    text: MatusWeatherService.iconName
                    color: Theming.primary
                    font.pixelSize: Theming.iconSizeSm
                }

                MatusText {
                    text: MatusWeatherService.temperature
                    color: Theming.primary
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Medium
                }
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }
    }
}
