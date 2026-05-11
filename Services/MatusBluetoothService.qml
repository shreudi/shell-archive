pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Bluetooth
import qs.Core

Item {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool btEnabled: (adapter && adapter.enabled) ?? false
    readonly property bool discovering: (adapter && adapter.discovering) ?? false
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

    readonly property var devices: adapter ? adapter.devices : null

    readonly property var pairedDevices: {
        if (!adapter || !adapter.devices)
            return [];
        return adapter.devices.values.filter(dev => dev && dev.paired);
    }

    readonly property var availableDevices: {
        if (!adapter || !adapter.devices || !discovering)
            return [];
        return adapter.devices.values.filter(dev => {
            return dev && !dev.paired && !dev.blocked;
        });
    }

    function toggle() {
        if (!adapter)
            return;
        MatusLogger.log("BT", "Toggling enabled");
        adapter.enabled = !adapter.enabled;
    }

    function toggleDiscovery() {
        if (!adapter)
            return;
        MatusLogger.log("BT", "Toggling discovery");
        adapter.discovering = !adapter.discovering;
    }

    function connectDevice(device) {
        if (!device)
            return;
        MatusLogger.log("BT", "Connecting to " + (device.name || device.address));
        device.connected = true;
    }

    function disconnectDevice(device) {
        if (!device)
            return;
        MatusLogger.log("BT", "Disconnecting from " + (device.name || device.address));
        device.connected = false;
    }

    function pairDevice(device) {
        if (!device)
            return;
        MatusLogger.log("BT", "Pairing with " + (device.name || device.address));
        device.pair();
        pairTimer.device = device;
        pairTimer.restart();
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
                MatusLogger.log("BT", "Auto-connecting after pair: " + (device.name || device.address));
                device.connected = true;
            }
            device = null;
        }
    }

    function getDeviceIcon(device) {
        if (!device)
            return "bluetooth";
        const iconStr = device.icon || "";
        if (iconStr.includes("audio-headset") || iconStr.includes("headphone"))
            return "headset";
        if (iconStr.includes("audio") || iconStr.includes("speaker"))
            return "speaker";
        if (iconStr.includes("keyboard"))
            return "keyboard";
        if (iconStr.includes("mouse"))
            return "mouse";
        if (iconStr.includes("phone"))
            return "smartphone";
        return "bluetooth";
    }

    function getSignalStrength(device) {
        if (!device)
            return "";
        const strength = device.signalStrength;
        if (strength === undefined || strength === null)
            return "";
        if (strength >= 80)
            return "Excellent";
        if (strength >= 60)
            return "Good";
        if (strength >= 40)
            return "Fair";
        return "Weak";
    }
}
