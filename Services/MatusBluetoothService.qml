pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import qs.Core

// Bluetooth service backed by the Quickshell.Bluetooth API (reactive BlueZ
// DBus bindings). Device lists are exposed as identity-diffed ScriptModels so
// delegates are reused instead of rebuilt on every state change. bluetoothctl
// is only used for pair/trust — Quickshell's Bluetooth API has no pairing
// agent yet, so interactive PIN pairing must go through bluetoothctl.
Item {
    id: root

    // --- Adapter State ---
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool btEnabled: (adapter && adapter.enabled) ?? false
    readonly property bool discovering: (adapter && adapter.discovering) ?? false
    readonly property bool connected: devices?.values.some(dev => dev && dev.connected) ?? false

    // All device objects known to BlueZ. Paired devices persist here with
    // their real names while disconnected and even while the adapter is
    // powered off — they leave only when forgotten or culled by BlueZ.
    readonly property var devices: adapter ? adapter.devices : null

    // --- Device Lists ---
    // Identity-diffed ScriptModels: the values bindings re-evaluate
    // reactively on device add/remove and paired/connected/name flips, and
    // the identity diff reuses, moves, or updates delegates in place — never
    // mass-recreates them (unlike assigning a fresh JS array to a Repeater).
    property ScriptModel pairedDevicesModel: ScriptModel {
        comparisonMode: ObjectComparison.Identity
        values: {
            if (!root.devices)
                return [];
            return root.devices.values.filter(dev => dev && dev.paired).sort(root.sortDevices);
        }
    }

    property ScriptModel availableDevicesModel: ScriptModel {
        comparisonMode: ObjectComparison.Identity
        values: {
            if (!root.devices || !root.discovering)
                return [];
            return root.devices.values.filter(dev => dev && !dev.paired).sort(root.sortDevices);
        }
    }

    // --- Connection State ---
    // Single-operation state machine: one connect/pair/disconnect at a time,
    // tracked via activeDevice. Native connect()/disconnect() report no
    // errors to QML — success arrives as a connected flip, failure as a
    // state revert without one, both watched in activeDeviceConnections.
    property var activeDevice: null
    property string connectingDevice: ""
    property string connectingDeviceAddress: ""
    property bool isPairing: false
    property string connectionStatus: ""
    // Terminal statuses show transient feedback (detail status bar, OSD) and are
    // auto-cleared by statusClearTimer. Mirrors MatusNetworkService.hasTerminalStatus.
    readonly property bool hasTerminalStatus: connectionStatus === "connected" || connectionStatus === "disconnected" || connectionStatus === "failed"

    function sortDevices(a, b) {
        const aConnected = a.connected;
        const bConnected = b.connected;
        if (aConnected !== bConnected)
            return aConnected ? -1 : 1;

        const aName = a.name || a.deviceName || "";
        const bName = b.name || b.deviceName || "";
        const aHasRealName = aName.includes(" ") && aName.length > 3;
        const bHasRealName = bName.includes(" ") && bName.length > 3;

        if (aHasRealName && !bHasRealName)
            return -1;
        if (!aHasRealName && bHasRealName)
            return 1;

        if (aHasRealName && bHasRealName)
            return aName.localeCompare(bName);

        return (a.address || "").localeCompare(b.address || "");
    }

    function getDisplayName(device) {
        return device.name || device.deviceName || device.address || "Unknown Device";
    }

    function getDeviceIcon(device) {
        if (!device)
            return "bluetooth";

        const name = (device.name || device.deviceName || "").toLowerCase();
        const icon = (device.icon || "").toLowerCase();

        const audioKeywords = ["headset", "audio", "headphone", "airpod", "arctis", "buds", "earbuds"];
        if (audioKeywords.some(keyword => icon.includes(keyword) || name.includes(keyword)))
            return "headset";

        if (icon.includes("mouse") || name.includes("mouse"))
            return "mouse";

        if (icon.includes("keyboard") || name.includes("keyboard"))
            return "keyboard";

        const phoneKeywords = ["phone", "iphone", "android", "samsung", "pixel"];
        if (phoneKeywords.some(keyword => icon.includes(keyword) || name.includes(keyword)))
            return "smartphone";

        if (icon.includes("watch") || name.includes("watch"))
            return "watch";

        if (icon.includes("speaker") || name.includes("speaker"))
            return "speaker";

        if (icon.includes("display") || name.includes("tv") || name.includes("monitor"))
            return "tv";

        if (icon.includes("printer") || name.includes("printer"))
            return "printer";

        if (icon.includes("camera") || name.includes("camera"))
            return "video_camera";

        if (icon.includes("joystick") || name.includes("controller") || name.includes("gamepad"))
            return "gamepad";

        return "bluetooth";
    }

    function findDevice(address) {
        const list = devices?.values ?? [];
        for (const dev of list) {
            if (dev && dev.address === address)
                return dev;
        }
        return null;
    }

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

        const addr = device.address || "";
        if (!addr)
            return;

        if (device.connected) {
            MatusLogger.warn("BT", "Device already connected: " + getDisplayName(device));
            return;
        }
        if (device.state === BluetoothDeviceState.Connecting || device.state === BluetoothDeviceState.Disconnecting) {
            MatusLogger.warn("BT", "Device busy: " + getDisplayName(device));
            return;
        }
        if (connectingDevice !== "") {
            MatusLogger.warn("BT", "Already connecting to " + connectingDevice);
            return;
        }

        connectingDevice = getDisplayName(device);
        connectingDeviceAddress = addr;
        activeDevice = device;
        isPairing = false;
        connectionStatus = "connecting";
        operationTimeout.restart();
        MatusLogger.log("BT", "Connecting to " + connectingDevice);
        device.connect();
    }

    function disconnectDevice(device) {
        if (!device) {
            MatusLogger.warn("BT", "Cannot disconnect from null device");
            return;
        }

        const addr = device.address || "";
        if (!addr)
            return;

        if (!device.connected) {
            MatusLogger.warn("BT", "Device not connected: " + getDisplayName(device));
            return;
        }
        if (connectingDevice !== "") {
            MatusLogger.warn("BT", "Already connecting to " + connectingDevice);
            return;
        }

        connectingDevice = getDisplayName(device);
        connectingDeviceAddress = addr;
        activeDevice = device;
        isPairing = false;
        connectionStatus = "disconnecting";
        operationTimeout.restart();
        MatusLogger.log("BT", "Disconnecting from " + connectingDevice);
        device.disconnect();
    }

    function pairDevice(device) {
        if (!device) {
            MatusLogger.warn("BT", "Cannot pair with null device");
            return;
        }

        const addr = device.address || "";
        if (!addr)
            return;

        if (device.paired) {
            MatusLogger.log("BT", "Device already paired: " + getDisplayName(device));
            connectDevice(device);
            return;
        }
        if (connectingDevice !== "") {
            MatusLogger.warn("BT", "Already connecting to " + connectingDevice);
            return;
        }

        connectingDevice = getDisplayName(device);
        connectingDeviceAddress = addr;
        activeDevice = device;
        isPairing = true;
        connectionStatus = "pairing";
        operationTimeout.restart();
        MatusLogger.log("BT", "Pairing with " + connectingDevice);

        // bluetoothctl owns the pairing agent, so interactive PIN flows work
        btPair.command = ["bluetoothctl", "pair", addr];
        btPair.running = true;
    }

    function unpairDevice(address) {
        const dev = findDevice(address);
        if (!dev) {
            MatusLogger.warn("BT", "Cannot unpair unknown device: " + address);
            return;
        }

        MatusLogger.log("BT", "Unpairing " + getDisplayName(dev));
        dev.forget();
    }

    function finishOperation(status) {
        MatusLogger.log("BT", "Operation finished: " + status);
        operationTimeout.stop();
        // Status first — Osd reads connectingDevice while handling the change
        connectionStatus = status;
        clearOperation();
    }

    function clearOperation() {
        connectingDevice = "";
        connectingDeviceAddress = "";
        activeDevice = null;
        isPairing = false;
    }

    onConnectionStatusChanged: {
        if (hasTerminalStatus)
            statusClearTimer.restart();
    }

    Component.onCompleted: {
        MatusLogger.log("BT", "Bluetooth service initialized");
        if (!adapter) {
            MatusLogger.warn("BT", "No bluetooth adapter available");
        } else {
            MatusLogger.log("BT", "Adapter available: " + (adapter.name || adapter.adapterId || "Unknown"));
        }
    }

    // Native connect/disconnect completion tracking on the active device.
    // connectedChanged covers success; stateChanged reverting to a settled
    // state without a connected flip covers DBus failure (the API reports no
    // errors to QML, only the optimistic state rollback).
    Connections {
        function onConnectedChanged() {
            if (root.connectionStatus === "connecting" && root.activeDevice.connected) {
                root.finishOperation("connected");
            } else if (root.connectionStatus === "disconnecting" && !root.activeDevice.connected) {
                root.finishOperation("disconnected");
            }
        }

        function onStateChanged() {
            if (root.connectionStatus === "connecting" && root.activeDevice.state === BluetoothDeviceState.Disconnected)
                root.finishOperation("failed");
            else if (root.connectionStatus === "disconnecting" && root.activeDevice.state === BluetoothDeviceState.Connected)
                root.finishOperation("failed");
        }

        target: root.activeDevice
    }

    // --- bluetoothctl processes (pair/trust only) ---

    Process {
        id: btPair

        running: false

        onExited: function (exitCode) {
            // Stale if the operation was already finished (timeout)
            if (root.connectingDeviceAddress === "")
                return;

            if (exitCode === 0) {
                MatusLogger.log("BT", "Pairing succeeded, trusting " + root.connectingDevice);
                root.connectionStatus = "trusting";
                operationTimeout.restart();
                btTrust.command = ["bluetoothctl", "trust", root.connectingDeviceAddress];
                btTrust.running = true;
            } else {
                MatusLogger.warn("BT", "Pairing failed for " + root.connectingDevice + " (exit=" + exitCode + ")");
                root.finishOperation("failed");
            }
        }
    }

    Process {
        id: btTrust

        running: false

        onExited: function (exitCode) {
            if (root.connectingDeviceAddress === "")
                return;

            if (exitCode === 0) {
                MatusLogger.log("BT", "Trusted, connecting " + root.connectingDevice);
                if (root.activeDevice) {
                    root.connectionStatus = "connecting";
                    operationTimeout.restart();
                    root.activeDevice.connect();
                } else {
                    root.finishOperation("failed");
                }
            } else {
                MatusLogger.warn("BT", "Trust failed for " + root.connectingDevice + " (exit=" + exitCode + ")");
                root.finishOperation("failed");
            }
        }
    }

    // Client-side cap on each connect/pair/disconnect stage — the native
    // API has no timeout of its own and bluetoothctl pair can hang on
    // unavailable devices. Pair/trust get a longer cap because interactive
    // PIN/passkey confirmation routinely outlasts BlueZ's ~30s agent window.
    Timer {
        id: operationTimeout

        interval: root.connectionStatus === "pairing" || root.connectionStatus === "trusting" ? 60000 : 20000
        repeat: false
        onTriggered: {
            if (root.connectionStatus === "connecting" || root.connectionStatus === "pairing" || root.connectionStatus === "trusting" || root.connectionStatus === "disconnecting") {
                MatusLogger.warn("BT", "Operation timed out: " + root.connectionStatus);
                root.finishOperation("failed");
            }
        }
    }

    // Auto-clear transient status
    Timer {
        id: statusClearTimer

        interval: 3000
        repeat: false
        onTriggered: {
            if (root.hasTerminalStatus)
                root.connectionStatus = "";
        }
    }

    // Adapter change logging (state itself is consumed via bindings)
    Connections {
        function onEnabledChanged() {
            MatusLogger.log("BT", "Adapter enabled: " + root.adapter.enabled);
        }

        function onDiscoveringChanged() {
            MatusLogger.log("BT", "Adapter discovering: " + root.adapter.discovering);
        }

        target: root.adapter
        ignoreUnknownSignals: true
    }
}
