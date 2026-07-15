pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Bluetooth
import Quickshell.Io
import qs.Core

Item {
    id: root

    // Adapter properties (Quickshell API - works fine)
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool btEnabled: (adapter && adapter.enabled) ?? false
    readonly property bool discovering: (adapter && adapter.discovering) ?? false

    // bluetoothctl-backed state
    property var connectedAddresses: ({})
    property var pairedAddresses: ({})

    // Derived from Quickshell API device list + bluetoothctl state
    readonly property bool connected: {
        return Object.keys(root.connectedAddresses).length > 0;
    }

    readonly property var devices: adapter ? adapter.devices : null

    readonly property var pairedDevices: {
        if (!adapter || !adapter.devices)
            return [];

        return adapter.devices.values.filter(dev => {
            if (!dev)
                return false;

            return dev.address in root.pairedAddresses;
        }).sort(sortDevices);
    }

    readonly property var availableDevices: {
        if (!adapter || !adapter.devices || !discovering)
            return [];

        return adapter.devices.values.filter(dev => {
            if (!dev)
                return false;

            return !(dev.address in root.pairedAddresses);
        }).sort(sortDevices);
    }

    readonly property var connectedDevices: {
        if (!adapter || !adapter.devices)
            return [];

        return adapter.devices.values.filter(dev => {
            if (!dev)
                return false;

            return dev.address in root.connectedAddresses;
        }).sort(sortDevices);
    }

    // Device state tracking
    property string connectingDevice: ""
    property string connectingDeviceAddress: ""
    property bool isPairing: false
    property string connectionStatus: ""
    property string lastConnectingDevice: ""

    signal stateRefreshed

    // Helper functions
    function sortDevices(a, b) {
        const aConnected = a.address in root.connectedAddresses;
        const bConnected = b.address in root.connectedAddresses;
        if (aConnected !== bConnected)
            return aConnected ? -1 : 1;

        const aName = a.name || a.deviceName || "";
        const bName = b.name || b.deviceName || "";
        const aAddr = a.address || "";
        const bAddr = b.address || "";

        const aHasRealName = aName.includes(" ") && aName.length > 3;
        const bHasRealName = bName.includes(" ") && bName.length > 3;

        if (aHasRealName && !bHasRealName)
            return -1;
        if (!aHasRealName && bHasRealName)
            return 1;

        if (aHasRealName && bHasRealName)
            return aName.localeCompare(bName);

        return aAddr.localeCompare(bAddr);
    }

    function isDeviceConnected(address) {
        return address in root.connectedAddresses;
    }

    function isDevicePaired(address) {
        return address in root.pairedAddresses;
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

    function getSignalStrength(device) {
        if (!device || device.signalStrength === undefined || device.signalStrength <= 0)
            return "Unknown";

        const signal = device.signalStrength;
        if (signal >= 80)
            return "Excellent";

        if (signal >= 60)
            return "Good";

        if (signal >= 40)
            return "Fair";

        if (signal >= 20)
            return "Poor";

        return "Very Poor";
    }

    function getDeviceDisplayName(device) {
        if (!device)
            return "Unknown Device";

        const name = device.name || device.deviceName || "";
        const address = device.address || "";

        if (name && name !== address)
            return name;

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

        const addr = device.address || "";
        if (!addr)
            return;

        if (connectingDevice !== "") {
            MatusLogger.warn("BT", "Already connecting to " + connectingDevice);
            return;
        }

        connectingDevice = getDeviceDisplayName(device);
        connectingDeviceAddress = addr;
        isPairing = false;
        connectionStatus = "connecting";
        MatusLogger.log("BT", "Connecting to " + connectingDevice);

        // using bluetoothctl for better compatibility instead of QS API
        btConnect.command = ["bluetoothctl", "connect", addr];
        btConnect.running = true;
    }

    function disconnectDevice(device) {
        if (!device) {
            MatusLogger.warn("BT", "Cannot disconnect from null device");
            return;
        }

        const addr = device.address || "";
        if (!addr)
            return;

        MatusLogger.log("BT", "Disconnecting from " + getDeviceDisplayName(device));
        connectionStatus = "disconnecting";

        // using bluetoothctl for better compatibility instead of QS API
        btDisconnect.command = ["bluetoothctl", "disconnect", addr];
        btDisconnect.running = true;
    }

    function pairDevice(device) {
        if (!device) {
            MatusLogger.warn("BT", "Cannot pair with null device");
            return;
        }

        const addr = device.address || "";
        if (!addr)
            return;

        if (addr in pairedAddresses) {
            MatusLogger.log("BT", "Device already paired: " + getDeviceDisplayName(device));
            connectDevice(device);
            return;
        }

        if (connectingDevice !== "") {
            MatusLogger.warn("BT", "Already connecting to " + connectingDevice);
            return;
        }

        connectingDevice = getDeviceDisplayName(device);
        connectingDeviceAddress = addr;
        isPairing = true;
        connectionStatus = "pairing";
        MatusLogger.log("BT", "Pairing with " + connectingDevice);

        // using bluetoothctl for better compatibility instead of QS API
        btPair.command = ["bluetoothctl", "pair", addr];
        btPair.running = true;
    }

    function unpairDevice(device) {
        if (!device) {
            MatusLogger.warn("BT", "Cannot unpair null device");
            return;
        }

        const addr = device.address || "";
        if (!addr)
            return;

        MatusLogger.log("BT", "Unpairing " + getDeviceDisplayName(device));

        btRemove.command = ["bluetoothctl", "remove", addr];
        btRemove.running = true;
    }

    // State refresh
    function refreshDeviceState() {
        btStateConnected.running = true;
        btStatePaired.running = true;
    }

    function refreshSingleDevice(addr) {
        btDeviceInfo.command = ["bluetoothctl", "info", addr];
        btDeviceInfo.running = true;
    }

    onConnectionStatusChanged: {
        if (connectionStatus === "connected" || connectionStatus === "disconnected" || connectionStatus === "failed") {
            statusClearTimer.restart();
        }
        if (connectionStatus === "connecting" || connectionStatus === "pairing" || connectionStatus === "trusting") {
            lastConnectingDevice = connectingDevice;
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
        refreshDeviceState();
    }

    // --- bluetoothctl processes ---

    Process {
        id: btConnect

        running: false

        onExited: function (exitCode) {
            if (exitCode === 0) {
                MatusLogger.log("BT", "Connected " + root.connectingDevice);
                root.connectionStatus = "connected";
            } else {
                MatusLogger.warn("BT", "Connect failed for " + root.connectingDevice + " (exit=" + exitCode + ")");
                root.connectionStatus = "failed";
            }
            const addr = root.connectingDeviceAddress;
            root.connectingDevice = "";
            root.connectingDeviceAddress = "";
            root.isPairing = false;
            if (addr)
                refreshSingleDevice(addr);
        }
    }

    Process {
        id: btDisconnect

        running: false

        onExited: function (exitCode) {
            if (exitCode === 0) {
                MatusLogger.log("BT", "Disconnected successfully");
                root.connectionStatus = "disconnected";
            } else {
                MatusLogger.warn("BT", "Disconnect failed (exit=" + exitCode + ")");
                root.connectionStatus = "failed";
            }
            root.connectingDevice = "";
            root.connectingDeviceAddress = "";
            refreshDeviceState();
        }
    }

    Process {
        id: btPair

        running: false

        onExited: function (exitCode) {
            if (exitCode === 0) {
                MatusLogger.log("BT", "Pairing succeeded, trusting " + root.connectingDevice);
                root.connectionStatus = "trusting";
                btTrust.command = ["bluetoothctl", "trust", root.connectingDeviceAddress];
                btTrust.running = true;
            } else {
                MatusLogger.warn("BT", "Pairing failed for " + root.connectingDevice + " (exit=" + exitCode + ")");
                root.connectionStatus = "failed";
                root.connectingDevice = "";
                root.connectingDeviceAddress = "";
                root.isPairing = false;
            }
        }
    }

    Process {
        id: btTrust

        running: false

        onExited: function (exitCode) {
            if (exitCode === 0) {
                MatusLogger.log("BT", "Trusted, connecting " + root.connectingDevice);
                root.connectionStatus = "connecting";
                btConnectAfterPair.command = ["bluetoothctl", "connect", root.connectingDeviceAddress];
                btConnectAfterPair.running = true;
            } else {
                MatusLogger.warn("BT", "Trust failed for " + root.connectingDevice + " (exit=" + exitCode + ")");
                root.connectionStatus = "failed";
                root.connectingDevice = "";
                root.connectingDeviceAddress = "";
                root.isPairing = false;
            }
        }
    }

    Process {
        id: btConnectAfterPair

        running: false

        onExited: function (exitCode) {
            if (exitCode === 0) {
                MatusLogger.log("BT", "Connected after pair: " + root.connectingDevice);
                root.connectionStatus = "connected";
            } else {
                MatusLogger.warn("BT", "Connect after pair failed for " + root.connectingDevice + " (exit=" + exitCode + ")");
                root.connectionStatus = "failed";
            }
            const addr = root.connectingDeviceAddress;
            root.connectingDevice = "";
            root.connectingDeviceAddress = "";
            root.isPairing = false;
            refreshDeviceState();
        }
    }

    Process {
        id: btRemove

        running: false

        onExited: function (exitCode) {
            if (exitCode === 0) {
                MatusLogger.log("BT", "Device removed successfully");
            } else {
                MatusLogger.warn("BT", "Failed to remove device (exit=" + exitCode + ")");
            }
            refreshDeviceState();
        }
    }

    // Parse single device info for immediate state update
    Process {
        id: btDeviceInfo

        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split('\n');
                let addr = "";
                let isConnected = false;
                let isPaired = false;

                for (const line of lines) {
                    const trimmed = line.trim();
                    if (trimmed.startsWith("Device "))
                        addr = trimmed.split(" ")[1] || "";
                    else if (trimmed.startsWith("Connected:"))
                        isConnected = trimmed.split(":")[1].trim() === "yes";
                    else if (trimmed.startsWith("Paired:"))
                        isPaired = trimmed.split(":")[1].trim() === "yes";
                }

                if (addr) {
                    const newConnected = Object.assign({}, root.connectedAddresses);
                    if (isConnected)
                        newConnected[addr] = true;
                    else
                        delete newConnected[addr];
                    root.connectedAddresses = newConnected;

                    const newPaired = Object.assign({}, root.pairedAddresses);
                    if (isPaired)
                        newPaired[addr] = true;
                    else
                        delete newPaired[addr];
                    root.pairedAddresses = newPaired;

                    root.stateRefreshed();
                }
            }
        }
    }

    // Poll connected devices
    Process {
        id: btStateConnected

        // using direct bluetoothctl command instead of adapter API since its unreliable atm
        command: ["bluetoothctl", "devices", "Connected"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const newConnected = {};
                const lines = text.trim().split('\n');
                for (const line of lines) {
                    const match = line.match(/^Device\s+([0-9A-F:]+)/i);
                    if (match)
                        newConnected[match[1]] = true;
                }
                root.connectedAddresses = newConnected;
                root.stateRefreshed();
            }
        }
    }

    // Poll paired devices
    Process {
        id: btStatePaired

        // using direct bluetoothctl command instead of adapter API since its unreliable atm
        command: ["bluetoothctl", "devices", "Paired"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const newPaired = {};
                const lines = text.trim().split('\n');
                for (const line of lines) {
                    const match = line.match(/^Device\s+([0-9A-F:]+)/i);
                    if (match)
                        newPaired[match[1]] = true;
                }
                root.pairedAddresses = newPaired;
                root.stateRefreshed();
            }
        }
    }

    // Periodic state poll (detects external changes like device turned off)
    Timer {
        id: statePollTimer

        interval: 10000
        repeat: true
        running: root.btEnabled

        onTriggered: root.refreshDeviceState()
    }

    // Auto-clear transient status
    Timer {
        id: statusClearTimer

        interval: 3000
        repeat: false
        onTriggered: {
            if (root.connectionStatus === "connected" || root.connectionStatus === "disconnected" || root.connectionStatus === "failed") {
                root.connectionStatus = "";
                root.lastConnectingDevice = "";
            }
        }
    }

    // Monitor adapter changes (Quickshell API - works fine)
    Connections {
        function onEnabledChanged() {
            MatusLogger.log("BT", "Adapter enabled: " + root.adapter.enabled);
            if (root.adapter.enabled)
                refreshDeviceState();
        }

        function onDiscoveringChanged() {
            MatusLogger.log("BT", "Adapter discovering: " + root.adapter.discovering);
        }

        target: root.adapter
        ignoreUnknownSignals: true
    }
}
