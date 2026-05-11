pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Bluetooth
import qs.Core

Item {
    id: root

    // Adapter properties
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool btEnabled: (adapter && adapter.enabled) ?? false
    readonly property bool discovering: (adapter && adapter.discovering) ?? false

    // Connection state
    readonly property bool connected: {
        if (!adapter || !adapter.devices)
            return false;
        let isConnected = false;
        adapter.devices.values.forEach(dev => {
            if (dev.connected)
                isConnected = true;
        });
        return isConnected;
    }

    // Devices
    readonly property var devices: adapter ? adapter.devices : null

    // Filtered device lists
    readonly property var pairedDevices: {
        if (!adapter || !adapter.devices)
            return [];
        return adapter.devices.values.filter(dev => dev && dev.paired).sort(sortDevices);
    }

    readonly property var availableDevices: {
        if (!adapter || !adapter.devices || !discovering)
            return [];
        return adapter.devices.values
            .filter(dev => dev && !dev.paired && !dev.blocked)
            .sort(sortDevices);
    }

    readonly property var connectedDevices: {
        if (!adapter || !adapter.devices)
            return [];
        return adapter.devices.values.filter(dev => dev && dev.connected).sort(sortDevices);
    }

    // Device state tracking
    property string connectingDevice: ""
    property string connectingDeviceAddress: ""

    // Helper functions
    function sortDevices(devices) {
        return devices.sort((a, b) => {
            const aName = a.name || a.deviceName || "";
            const bName = b.name || b.deviceName || "";
            const aAddr = a.address || "";
            const bAddr = b.address || "";

            // Prioritize devices with real names (not just addresses)
            const aHasRealName = aName.includes(" ") && aName.length > 3;
            const bHasRealName = bName.includes(" ") && bName.length > 3;

            if (aHasRealName && !bHasRealName)
                return -1;
            if (!aHasRealName && bHasRealName)
                return 1;

            // If both have real names, sort alphabetically
            if (aHasRealName && bHasRealName) {
                return aName.localeCompare(bName);
            }

            // Otherwise sort by address
            return aAddr.localeCompare(bAddr);
        });
    }

    function getDeviceIcon(device) {
        if (!device)
            return "bluetooth";

        const name = (device.name || device.deviceName || "").toLowerCase();
        const icon = (device.icon || "").toLowerCase();

        const audioKeywords = ["headset", "audio", "headphone", "airpod", "arctis", "buds", "earbuds"];
        if (audioKeywords.some(keyword => icon.includes(keyword) || name.includes(keyword))) {
            return "headset";
        }

        if (icon.includes("mouse") || name.includes("mouse")) {
            return "mouse";
        }

        if (icon.includes("keyboard") || name.includes("keyboard")) {
            return "keyboard";
        }

        const phoneKeywords = ["phone", "iphone", "android", "samsung", "pixel"];
        if (phoneKeywords.some(keyword => icon.includes(keyword) || name.includes(keyword))) {
            return "smartphone";
        }

        if (icon.includes("watch") || name.includes("watch")) {
            return "watch";
        }

        if (icon.includes("speaker") || name.includes("speaker")) {
            return "speaker";
        }

        if (icon.includes("display") || name.includes("tv") || name.includes("monitor")) {
            return "tv";
        }

        if (icon.includes("printer") || name.includes("printer")) {
            return "printer";
        }

        if (icon.includes("camera") || name.includes("camera")) {
            return "video_camera";
        }

        if (icon.includes("joystick") || name.includes("controller") || name.includes("gamepad")) {
            return "gamepad";
        }

        return "bluetooth";
    }

    function getSignalStrength(device) {
        if (!device || device.signalStrength === undefined || device.signalStrength <= 0) {
            return "Unknown";
        }

        const signal = device.signalStrength;
        if (signal >= 80) {
            return "Excellent";
        }
        if (signal >= 60) {
            return "Good";
        }
        if (signal >= 40) {
            return "Fair";
        }
        if (signal >= 20) {
            return "Poor";
        }

        return "Very Poor";
    }

    function getSignalIcon(device) {
        if (!device || device.signalStrength === undefined || device.signalStrength <= 0) {
            return "signal_cellular_null";
        }

        const signal = device.signalStrength;
        if (signal >= 80) {
            return "signal_cellular_4_bar";
        }
        if (signal >= 60) {
            return "signal_cellular_3_bar";
        }
        if (signal >= 40) {
            return "signal_cellular_2_bar";
        }
        if (signal >= 20) {
            return "signal_cellular_1_bar";
        }

        return "signal_cellular_0_bar";
    }

    function isDeviceBusy(device) {
        if (!device) {
            return false;
        }
        return device.pairing || device.state === BluetoothDeviceState.Disconnecting || device.state === BluetoothDeviceState.Connecting;
    }

    function canConnect(device) {
        if (!device) {
            return false;
        }
        return !device.paired && !device.pairing && !device.blocked;
    }

    function getDeviceDisplayName(device) {
        if (!device) {
            return "Unknown Device";
        }

        const name = device.name || device.deviceName || "";
        const address = device.address || "";

        if (name && name !== address) {
            return name;
        }

        return address || "Unknown Device";
    }

    // Control functions
    function toggle() {
        if (!adapter) {
            MatusLogger.warn("BT", "No adapter available");
            return;
        }
        MatusLogger.log("BT", "Toggling bluetooth " + (!adapter.enabled ? "on" : "off"));
        adapter.enabled = !adapter.enabled;
    }

    function toggleDiscovery() {
        if (!adapter) {
            MatusLogger.warn("BT", "No adapter available");
            return;
        }
        MatusLogger.log("BT", "Toggling discovery " + (!adapter.discovering ? "on" : "off"));
        adapter.discovering = !adapter.discovering;
    }

    function startDiscovery() {
        if (!adapter) {
            MatusLogger.warn("BT", "No adapter available");
            return;
        }
        if (!adapter.discovering) {
            MatusLogger.log("BT", "Starting discovery");
            adapter.discovering = true;
        }
    }

    function stopDiscovery() {
        if (!adapter) {
            MatusLogger.warn("BT", "No adapter available");
            return;
        }
        if (adapter.discovering) {
            MatusLogger.log("BT", "Stopping discovery");
            adapter.discovering = false;
        }
    }

    function connectDevice(device) {
        if (!device) {
            MatusLogger.warn("BT", "Cannot connect to null device");
            return;
        }

        if (isDeviceBusy(device)) {
            MatusLogger.warn("BT", "Device is busy, cannot connect: " + getDeviceDisplayName(device));
            return;
        }

        connectingDevice = getDeviceDisplayName(device);
        connectingDeviceAddress = device.address || "";
        MatusLogger.log("BT", "Connecting to " + connectingDevice);

        device.connected = true;
    }

    function disconnectDevice(device) {
        if (!device) {
            MatusLogger.warn("BT", "Cannot disconnect from null device");
            return;
        }

        MatusLogger.log("BT", "Disconnecting from " + getDeviceDisplayName(device));
        device.connected = false;
    }

    function pairDevice(device) {
        if (!device) {
            MatusLogger.warn("BT", "Cannot pair with null device");
            return;
        }

        if (device.paired) {
            MatusLogger.log("BT", "Device already paired: " + getDeviceDisplayName(device));
            return;
        }

        if (isDeviceBusy(device)) {
            MatusLogger.warn("BT", "Device is busy, cannot pair: " + getDeviceDisplayName(device));
            return;
        }

        connectingDevice = getDeviceDisplayName(device);
        connectingDeviceAddress = device.address || "";
        MatusLogger.log("BT", "Pairing with " + connectingDevice);

        device.pair();
        pairTimer.device = device;
        pairTimer.restart();
    }

    function unpairDevice(device) {
        if (!device) {
            MatusLogger.warn("BT", "Cannot unpair null device");
            return;
        }

        if (!device.paired) {
            MatusLogger.log("BT", "Device not paired: " + getDeviceDisplayName(device));
            return;
        }

        MatusLogger.log("BT", "Unpairing " + getDeviceDisplayName(device));

        if (device.connected) {
            device.connected = false;
        }

        // After disconnecting, unpair
        unpairTimer.device = device;
        unpairTimer.interval = 500;
        unpairTimer.restart();
    }

    function connectDeviceWithTrust(device) {
        if (!device) {
            return;
        }

        MatusLogger.log("BT", "Connecting with trust to " + getDeviceDisplayName(device));
        device.trusted = true;
        device.connect();
    }

    // Auto-connect after pairing completes
    Timer {
        id: pairTimer

        property var device: null

        interval: 2000
        repeat: false
        onTriggered: {
            if (!device)
                return;
            if (device.paired && !device.connected) {
                MatusLogger.log("BT", "Auto-connecting after pair: " + getDeviceDisplayName(device));
                device.connected = true;
            }
            // Reset connecting state
            root.connectingDevice = "";
            root.connectingDeviceAddress = "";
            device = null;
        }
    }

    // Timer for unpairing after disconnect
    Timer {
        id: unpairTimer

        property var device: null

        interval: 500
        repeat: false
        onTriggered: {
            if (!device)
                return;

            if (!device.connected) {
                // Remove pairing
                MatusLogger.log("BT", "Removing pairing for " + getDeviceDisplayName(device));
                device.paired = false;
                device.trusted = false;
            }

            device = null;
        }
    }

    // Monitor adapter changes
    Connections {
        target: root.adapter

        function onEnabledChanged() {
            MatusLogger.log("BT", "Adapter enabled: " + root.adapter.enabled);
        }

        function onDiscoveringChanged() {
            MatusLogger.log("BT", "Adapter discovering: " + root.adapter.discovering);
        }
    }

    // Component initialization
    Component.onCompleted: {
        MatusLogger.log("BT", "Bluetooth service initialized");
        if (!adapter) {
            MatusLogger.warn("BT", "No bluetooth adapter available");
        } else {
            MatusLogger.log("BT", "Adapter available: " + (adapter.name || adapter.address || "Unknown"));
        }
    }
}
