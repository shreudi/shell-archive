pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

Item {
    id: root

    // Network status properties
    readonly property string networkStatus: {
        if (ethernetConnected) return "ethernet";
        if (wifiConnected) return "wifi";
        return "disconnected";
    }

    readonly property string primaryConnection: {
        if (ethernetConnected) return ethernetName;
        if (wifiConnected) return currentWifiSSID;
        return "";
    }

    // Ethernet properties
    property string ethernetIP: ""
    property string ethernetInterface: ""
    property bool ethernetConnected: false
    property string ethernetName: ""

    // WiFi properties
    property string wifiIP: ""
    property string wifiInterface: ""
    property bool wifiConnected: false
    property bool wifiEnabled: false
    property string currentWifiSSID: ""
    property int wifiSignalStrength: 0
    property string wifiDevicePath: ""
    property string activeAccessPointPath: ""

    // WiFi networks
    property var wifiNetworks: []
    property var savedConnections: []
    property var ssidToConnectionName: ({})

    // Connection state
    property bool isConnecting: false
    property string connectingSSID: ""
    property string connectionError: ""
    property string connectionStatus: ""
    property int connectionTimeout: 30000  // 30 seconds

    // Low priority command prefix for better system responsiveness
    readonly property var lowPriorityCmd: ["nice", "-n", "19", "ionice", "-c3"]

    // Scanning state
    property bool isScanning: false

    property bool wifiAvailable: true

    property bool wifiToggling: false

    // Reference counting for auto-refresh
    property int refCount: 0

    // Signals
    signal networksUpdated()

    signal connectionChanged()

    signal passwordRequired(string ssid)

    signal connectionResult(string status)

    // Helper function to parse nmcli field output
    function splitNmcliFields(line) {
        const parts = [];
        let cur = "";
        let escape = false;
        for (let i = 0; i < line.length; i++) {
            const ch = line[i];
            if (escape) {
                cur += ch;
                escape = false;
            } else if (ch === '\\') {
                escape = true;
            } else if (ch === ':') {
                parts.push(cur);
                cur = "";
            } else {
                cur += ch;
            }
        }
        parts.push(cur);
        return parts;
    }

    // Shell escape for command arguments
    function _shellEscape(value) {
        return "'" + String(value).replace(/'/g, "'\\''") + "'";
    }

    // Reference counting for managing refresh lifecycle
    function addRef() {
        refCount++;
        MatusLogger.log("Net", "addRef -> " + refCount);
        if (refCount === 1) {
            scanWifi();
        }
    }

    function removeRef() {
        refCount = Math.max(0, refCount - 1);
        MatusLogger.log("Net", "removeRef -> " + refCount);
    }

    // Refresh all network state
    function refresh() {
        updateDeviceStates();
        updateActiveConnections();
        updateWifiState();
    }

    function rebuildNetworkList() {
        const networks = root.wifiNetworks;
        for (let i = 0; i < networks.length; i++) {
            const net = networks[i];
            net.connected = net.ssid === root.currentWifiSSID;
            net.saved = root.ssidToConnectionName[net.ssid] !== undefined;
        }
        networks.sort((a, b) => {
            if (a.ssid === root.currentWifiSSID)
                return -1;
            if (b.ssid === root.currentWifiSSID)
                return 1;
            return b.signal - a.signal;
        });
        root.wifiNetworks = networks;
        root.networksUpdated();
    }

    // WiFi operations
    function scanWifi() {
        if (isScanning || !wifiEnabled) {
            return;
        }
        isScanning = true;
        MatusLogger.log("Net", "Scanning wifi networks");
        requestWifiScan.running = true;
    }

    function connectToWifi(ssid, password, bssid) {
        if (isConnecting) {
            MatusLogger.warn("Net", "Already connecting, ignoring request");
            return;
        }

        isConnecting = true;
        connectingSSID = ssid;
        connectionError = "";
        connectionStatus = "connecting";
        MatusLogger.log("Net", "Connecting to " + ssid + (bssid ? " via BSSID" : ""));

        connectionTimeoutTimer.restart();

        if (!password && ssidToConnectionName[ssid]) {
            wifiConnector.wasNewConnection = false;
            const connectionName = ssidToConnectionName[ssid];
            wifiConnector.command = lowPriorityCmd.concat(["nmcli", "connection", "up", connectionName]);
        } else if (password) {
            wifiConnector.wasNewConnection = true;
            const target = bssid || ssid;
            wifiConnector.command = lowPriorityCmd.concat(["nmcli", "dev", "wifi", "connect", target, "password", password]);
        } else {
            const network = wifiNetworks.find(n => n.ssid === ssid);
            if (network && network.secured) {
                MatusLogger.log("Net", "Password required for " + ssid);
                connectionTimeoutTimer.stop();
                root.connectionStatus = "password_required";
                root.passwordRequired(ssid);
                root.isConnecting = false;
                root.connectingSSID = "";
                return;
            }
            wifiConnector.wasNewConnection = true;
            const target = bssid || (network && network.bssid) || ssid;
            wifiConnector.command = lowPriorityCmd.concat(["nmcli", "dev", "wifi", "connect", target]);
        }
        wifiConnector.running = true;
    }

    function disconnectWifi() {
        if (!wifiInterface) {
            MatusLogger.warn("Net", "No wifi interface to disconnect");
            return;
        }
        MatusLogger.log("Net", "Disconnecting wifi");
        wifiDisconnector.command = lowPriorityCmd.concat(["nmcli", "dev", "disconnect", wifiInterface]);
        wifiDisconnector.running = true;
    }

    function forgetWifiNetwork(ssid) {
        const connectionName = ssidToConnectionName[ssid] || ssid;
        MatusLogger.log("Net", "Forgetting network: " + ssid);
        if (root.isConnecting && root.connectingSSID === ssid) {
            root.isConnecting = false;
            root.connectingSSID = "";
            root.connectionStatus = "";
            connectionTimeoutTimer.stop();
            wifiConnector.running = false;
        }
        networkForgetter.command = lowPriorityCmd.concat(["nmcli", "connection", "delete", connectionName]);
        networkForgetter.running = true;
    }

    function toggleWifi() {
        if (wifiToggling) {
            return;
        }

        wifiToggling = true;
        const targetState = wifiEnabled ? "off" : "on";
        MatusLogger.log("Net", "Toggling wifi " + targetState);
        wifiRadioToggler.command = lowPriorityCmd.concat(["nmcli", "radio", "wifi", targetState]);
        wifiRadioToggler.running = true;
    }

    function enableWifiDevice() {
        MatusLogger.log("Net", "Enabling wifi device");
        wifiDeviceEnabler.running = true;
    }

    // Device state updates
    function updateDeviceStates() {
        getEthernetDevice.running = true;
        getWifiDevice.running = true;
    }

    onConnectionStatusChanged: {
        const done = connectionStatus === "connected" || connectionStatus === "failed" || connectionStatus === "timeout" || connectionStatus === "invalid_password";
        if (done)
            statusClearTimer.restart();

    }

    // Auto-clear transient status
    Timer {
        id: statusClearTimer

        interval: 3000
        repeat: false
        onTriggered: {
            const done = root.connectionStatus === "connected" || root.connectionStatus === "failed" || root.connectionStatus === "timeout" || root.connectionStatus === "invalid_password";
            if (done)
                root.connectionStatus = "";

        }
    }

    // Connection timeout timer
    Timer {
        id: connectionTimeoutTimer

        interval: root.connectionTimeout
        onTriggered: {
            if (root.isConnecting) {
                MatusLogger.warn("Net", "Connection timeout for " + root.connectingSSID);
                root.isConnecting = false;
                root.connectingSSID = "";
                root.connectionStatus = "timeout";
                wifiConnector.running = false;
                root.connectionChanged();
                root.connectionResult("timeout");
            }
        }
    }

    Process {
        id: getEthernetDevice

        command: root.lowPriorityCmd.concat(["nmcli", "-t", "-f", "DEVICE,TYPE", "device"])
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split('\n');
                let ethernetInterface = "";

                for (const line of lines) {
                    const parts = line.split(':');
                    if (parts.length >= 2) {
                        const device = parts[0];
                        const type = parts[1];
                        if (type === "ethernet") {
                            ethernetInterface = device;
                            break;
                        }
                    }
                }

                if (ethernetInterface) {
                    root.ethernetInterface = ethernetInterface;
                    getEthernetDeviceState.running = true;
                } else {
                    root.ethernetInterface = "";
                    root.ethernetConnected = false;
                }
            }
        }
    }

    Process {
        id: getEthernetDeviceState

        command: root.ethernetInterface ? root.lowPriorityCmd.concat(["nmcli", "-t", "-f", "DEVICE,STATE", "device", "show", root.ethernetInterface]) : []
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split('\n');
                for (const line of lines) {
                    if (line.includes("GENERAL.STATE:")) {
                        const parts = line.split(':');
                        if (parts.length >= 2) {
                            const state = parts[1].trim();
                            root.ethernetConnected = state === "connected" || state.includes("(connected)");
                            if (root.ethernetConnected) {
                                getEthernetIP.running = true;
                            } else {
                                root.ethernetIP = "";
                            }
                        }
                        break;
                    }
                }
            }
        }
    }

    Process {
        id: getEthernetIP

        command: root.ethernetInterface ? root.lowPriorityCmd.concat(["ip", "-4", "addr", "show", root.ethernetInterface]) : []
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const match = text.match(/inet (\d+\.\d+\.\d+\.\d+)/);
                root.ethernetIP = match ? match[1] : "";
            }
        }
    }

    Process {
        id: getWifiDevice

        command: root.lowPriorityCmd.concat(["nmcli", "-t", "-f", "DEVICE,TYPE", "device"])
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split('\n');
                let wifiInterface = "";

                for (const line of lines) {
                    const parts = line.split(':');
                    if (parts.length >= 2) {
                        const device = parts[0];
                        const type = parts[1];
                        if (type === "wifi") {
                            wifiInterface = device;
                            break;
                        }
                    }
                }

                if (wifiInterface) {
                    root.wifiInterface = wifiInterface;
                    getWifiDeviceState.running = true;
                } else {
                    root.wifiInterface = "";
                    root.wifiConnected = false;
                }
            }
        }
    }

    Process {
        id: getWifiDeviceState

        command: root.wifiInterface ? root.lowPriorityCmd.concat(["nmcli", "-t", "-f", "DEVICE,STATE", "device", "show", root.wifiInterface]) : []
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split('\n');
                for (const line of lines) {
                    if (line.includes("GENERAL.STATE:")) {
                        const parts = line.split(':');
                        if (parts.length >= 2) {
                            const state = parts[1].trim();
                            const wasConnected = root.wifiConnected;
                            root.wifiConnected = state === "connected" || state.includes("(connected)");
                            MatusLogger.log("Net", "WiFi device state: " + state + ", connected: " + root.wifiConnected);
                            if (root.wifiConnected) {
                                getWifiIP.running = true;
                                getCurrentWifiInfo.running = true;
                            } else {
                                root.wifiIP = "";
                                root.currentWifiSSID = "";
                                root.wifiSignalStrength = 0;
                            }
                            // Emit signal if connection state changed
                            if (wasConnected !== root.wifiConnected) {
                                MatusLogger.log("Net", "WiFi connection state changed: " + wasConnected + " -> " + root.wifiConnected);
                                root.connectionChanged();
                            }
                        }
                        break;
                    }
                }
            }
        }
    }

    Process {
        id: getWifiIP

        command: root.wifiInterface ? root.lowPriorityCmd.concat(["ip", "-4", "addr", "show", root.wifiInterface]) : []
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const match = text.match(/inet (\d+\.\d+\.\d+\.\d+)/);
                root.wifiIP = match ? match[1] : "";
            }
        }
    }

    Process {
        id: getCurrentWifiInfo

        command: root.wifiInterface ? root.lowPriorityCmd.concat(["nmcli", "-t", "-f", "ACTIVE,SIGNAL,SSID", "dev", "wifi", "list", "ifname", root.wifiInterface, "--rescan", "no"]) : []
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split('\n');
                for (const line of lines) {
                    if (line.startsWith("yes:")) {
                        const rest = line.substring(4);
                        const parts = root.splitNmcliFields(rest);
                        if (parts.length >= 2) {
                            const signal = parseInt(parts[0]);
                            root.wifiSignalStrength = isNaN(signal) ? 0 : signal;
                            root.currentWifiSSID = parts[1];
                        }
                        break;
                    }
                }
            }
        }
    }

    // Active connections
    function updateActiveConnections() {
        getActiveConnections.running = true;
    }

    // WiFi state
    function updateWifiState() {
        checkWifiEnabled.running = true;
    }

    function scanWifiNetworks() {
        if (!root.wifiInterface) {
            root.isScanning = false;
            return;
        }

        getWifiNetworks.running = true;
    }

    Process {
        id: getActiveConnections

        command: root.lowPriorityCmd.concat(["nmcli", "-t", "-f", "UUID,TYPE,DEVICE,STATE", "connection", "show", "--active"])
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split('\n');
                for (const line of lines) {
                    const parts = line.split(':');
                    if (parts.length >= 4) {
                        const uuid = parts[0];
                        const type = parts[1];
                        const state = parts[3];

                        if (type === "802-3-ethernet" && state === "activated") {
                            getEthernetConnectionName.command = root.lowPriorityCmd.concat(["nmcli", "-g", "connection.id", "connection", "show", "uuid", uuid]);
                            getEthernetConnectionName.running = true;
                        } else if (type === "802-11-wireless" && state === "activated") {
                            getWifiConnectionName.command = root.lowPriorityCmd.concat(["nmcli", "-g", "connection.id", "connection", "show", "uuid", uuid]);
                            getWifiConnectionName.running = true;
                        }
                    }
                }
            }
        }
    }

    Process {
        id: getWifiConnectionName

        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const name = text.trim();
                if (name) {
                    root.ssidToConnectionName[root.currentWifiSSID] = name;
                }
            }
        }
    }

    Process {
        id: getEthernetConnectionName

        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                root.ethernetName = text.trim();
            }
        }
    }

    Process {
        id: checkWifiEnabled

        command: root.lowPriorityCmd.concat(["nmcli", "-t", "-f", "WIFI", "radio", "wifi"])
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                root.wifiEnabled = text.trim() === "enabled";
                root.wifiAvailable = true;
            }
        }
    }

    Process {
        id: getWifiNetworks

        command: root.lowPriorityCmd.concat(["nmcli", "-t", "-f", "SSID,SIGNAL,SECURITY,BSSID", "dev", "wifi", "list", "ifname", root.wifiInterface])
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const networks = [];
                const lines = text.trim().split('\n');
                const seen = new Set();

                for (const line of lines) {
                    const parts = root.splitNmcliFields(line);
                    if (parts.length >= 4 && parts[0]) {
                        const ssid = parts[0];
                        if (!seen.has(ssid)) {
                            seen.add(ssid);
                            const signal = parseInt(parts[1]) || 0;
                            const saved = root.ssidToConnectionName[ssid] !== undefined;

                            networks.push({
                                "ssid": ssid,
                                "signal": signal,
                                "secured": parts[2] !== "",
                                "bssid": parts[3],
                                "connected": ssid === root.currentWifiSSID,
                                "saved": saved
                            });
                        }
                    }
                }

                networks.sort((a, b) => {
                    if (a.ssid === root.currentWifiSSID)
                        return -1;
                    if (b.ssid === root.currentWifiSSID)
                        return 1;
                    return b.signal - a.signal;
                });
                root.wifiNetworks = networks;
                root.isScanning = false;

                // Load saved connections and update network saved status
                getSavedConnections.running = true;
            }
        }
    }

    // WiFi scanning
    Process {
        id: requestWifiScan

        command: root.wifiInterface ? root.lowPriorityCmd.concat(["nmcli", "dev", "wifi", "rescan", "ifname", root.wifiInterface]) : []
        running: false

        onExited: function (exitCode) {
            if (exitCode === 0) {
                scanWifiNetworks();
            } else {
                MatusLogger.warn("Net", "WiFi scan request failed");
                root.isScanning = false;
            }
        }
    }

    Process {
        id: getSavedConnections

        command: root.lowPriorityCmd.concat(["nmcli", "-t", "--escape", "yes", "-f", "NAME,TYPE,802-11-wireless.ssid", "connection", "show"])
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const saved = [];
                const mapping = {};
                const lines = text.trim().split('\n');

                for (const line of lines) {
                    const parts = root.splitNmcliFields(line.trim());
                    if (parts.length < 3)
                        continue;

                    const connectionName = parts[0];
                    const type = parts[1];
                    const ssid = parts[2];

                    if (type !== "802-11-wireless")
                        continue;

                    if (ssid && ssid.length > 0 && connectionName && connectionName.length > 0) {
                        saved.push({
                            "ssid": ssid,
                            "saved": true
                        });
                        mapping[ssid] = connectionName;
                    }
                }

                root.savedConnections = saved;

                // Merge ssidToConnectionName with mapping
                for (const ssid in mapping) {
                    root.ssidToConnectionName[ssid] = mapping[ssid];
                }

                // Update saved and connected status in networks
                for (let i = 0; i < root.wifiNetworks.length; i++) {
                    const network = root.wifiNetworks[i];
                    network.saved = saved.some(s => s.ssid === network.ssid);
                    network.connected = network.ssid === root.currentWifiSSID;
                }
                root.networksUpdated();
            }
        }
    }

    // WiFi connection
    Process {
        id: wifiConnector

        property bool connectionSucceeded: false
        property bool wasNewConnection: false

        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                if (text.includes("successfully") || text.includes("activated")) {
                    wifiConnector.connectionSucceeded = true;
                    root.connectionError = "";
                    root.connectionStatus = "connected";
                }
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                root.connectionError = text;
                if (!wifiConnector.connectionSucceeded && text.trim() !== "") {
                    MatusLogger.warn("Net", "Connection stderr: " + text.trim());
                    if (text.includes("password") || text.includes("authentication") || text.includes("Secrets were required")) {
                        MatusLogger.warn("Net", "Authentication failure for " + root.connectingSSID);
                        root.connectionStatus = "invalid_password";
                    } else {
                        MatusLogger.warn("Net", "Connection failed for " + root.connectingSSID);
                        root.connectionStatus = "failed";
                    }
                }
            }
        }

        onExited: function (exitCode) {
            connectionTimeoutTimer.stop();

            if (exitCode === 0 || wifiConnector.connectionSucceeded) {
                MatusLogger.log("Net", "Successfully connected to " + root.connectingSSID);
                if (!wifiConnector.connectionSucceeded) {
                    root.connectionStatus = "connected";
                }
                root.wifiConnected = true;
                root.currentWifiSSID = root.connectingSSID;
                root.connectionChanged();
                root.connectionResult("connected");
            } else if (root.connectingSSID === "") {
                MatusLogger.log("Net", "Stale connection result ignored");
            } else {
                MatusLogger.warn("Net", "Connection failed for " + root.connectingSSID + " (exit=" + exitCode + ", status=" + root.connectionStatus + ")");
                if (root.connectionStatus === "") {
                    root.connectionStatus = "failed";
                }
                if (wifiConnector.wasNewConnection) {
                    const failedSsid = root.connectingSSID;
                    const connName = root.ssidToConnectionName[failedSsid] || failedSsid;
                    MatusLogger.log("Net", "Cleaning up failed connection profile: " + connName);
                    cleanupFailedConnection.command = root.lowPriorityCmd.concat(["nmcli", "connection", "delete", connName]);
                    cleanupFailedConnection.running = true;
                }
                root.connectionChanged();
                root.connectionResult(root.connectionStatus);
            }

            wifiConnector.connectionSucceeded = false;
            root.isConnecting = false;
            root.connectingSSID = "";
            refresh();
            getSavedConnections.running = true;
        }
    }

    Process {
        id: cleanupFailedConnection

        running: false

        onExited: function (exitCode) {
            if (exitCode === 0) {
                MatusLogger.log("Net", "Cleaned up failed connection profile");
            }
            refresh();
            getSavedConnections.running = true;
        }
    }

    Process {
        id: wifiDisconnector

        running: false

        onExited: function (exitCode) {
            if (exitCode === 0) {
                MatusLogger.log("Net", "Disconnected from WiFi");
                root.wifiConnected = false;
                root.currentWifiSSID = "";
                root.wifiSignalStrength = 0;
                root.connectionStatus = "";
                root.connectionChanged();
            }
            refresh();
            rebuildNetworkList();
            getSavedConnections.running = true;
        }
    }

    Process {
        id: networkForgetter

        running: false

        onExited: function (exitCode) {
            if (exitCode === 0) {
                MatusLogger.log("Net", "Forgot network successfully");
                const ssid = Object.keys(root.ssidToConnectionName).find(
                    key => root.ssidToConnectionName[key] === networkForgetter.command[networkForgetter.command.length - 1]
                );

                if (ssid) {
                    root.savedConnections = root.savedConnections.filter(s => s.ssid !== ssid);
                    delete root.ssidToConnectionName[ssid];

                    if (ssid === root.currentWifiSSID) {
                        root.wifiConnected = false;
                        root.currentWifiSSID = "";
                        root.wifiSignalStrength = 0;
                        root.connectionChanged();
                    }
                }
            }
            refresh();
            scanWifi();
        }
    }

    Process {
        id: wifiRadioToggler

        running: false

        onExited: function (exitCode) {
            root.wifiToggling = false;
            if (exitCode === 0) {
                MatusLogger.log("Net", "WiFi toggled successfully");
            }
            refresh();
        }
    }

    Process {
        id: wifiDeviceEnabler

        command: root.lowPriorityCmd.concat(["sh", "-c", "WIFI_DEV=$(nmcli -t -f DEVICE,TYPE device | grep wifi | cut -d: -f1 | head -1); if [ -n \"$WIFI_DEV\" ]; then nmcli device connect \"$WIFI_DEV\"; else echo \"No WiFi device found\"; exit 1; fi"])
        running: false

        onExited: function (exitCode) {
            if (exitCode === 0) {
                MatusLogger.log("Net", "WiFi enabled");
            } else {
                MatusLogger.warn("Net", "Failed to enable WiFi");
            }
            refresh();
        }
    }

    // Single-command initial state detection for fast startup
    Process {
        id: getInitialState

        command: root.lowPriorityCmd.concat(["nmcli", "-t", "-f", "DEVICE,TYPE,STATE,CONNECTION", "device"])
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split('\n');
                let foundWifi = false;
                let foundEthernet = false;

                for (const line of lines) {
                    const c1 = line.indexOf(':');
                    const c2 = line.indexOf(':', c1 + 1);
                    const c3 = line.indexOf(':', c2 + 1);
                    if (c1 < 0 || c2 < 0 || c3 < 0)
                        continue;

                    const device = line.substring(0, c1);
                    const type = line.substring(c1 + 1, c2);
                    const state = line.substring(c2 + 1, c3);
                    const connection = line.substring(c3 + 1);

                    if (type === "wifi") {
                        foundWifi = true;
                        root.wifiInterface = device;
                        const wasConnected = root.wifiConnected;
                        root.wifiConnected = state === "connected";
                        MatusLogger.log("Net", "Initial state: wifi " + device + " = " + state + " (" + root.wifiConnected + ")");
                        if (root.wifiConnected) {
                            root.currentWifiSSID = connection;
                            getWifiIP.running = true;
                            getCurrentWifiInfo.running = true;
                        } else {
                            root.wifiIP = "";
                            root.currentWifiSSID = "";
                            root.wifiSignalStrength = 0;
                        }
                        if (wasConnected !== root.wifiConnected)
                            root.connectionChanged();

                    } else if (type === "ethernet") {
                        foundEthernet = true;
                        root.ethernetInterface = device;
                        root.ethernetConnected = state === "connected";
                        MatusLogger.log("Net", "Initial state: ethernet " + device + " = " + state + " (" + root.ethernetConnected + ")");
                        if (root.ethernetConnected) {
                            root.ethernetName = connection;
                            getEthernetIP.running = true;
                        } else {
                            root.ethernetIP = "";
                        }
                    }
                }

                if (!foundWifi) {
                    root.wifiInterface = "";
                    root.wifiConnected = false;
                }
                if (!foundEthernet) {
                    root.ethernetInterface = "";
                    root.ethernetConnected = false;
                }

                checkWifiEnabled.running = true;
                getSavedConnections.running = true;

                if (root.wifiConnected || root.ethernetConnected) {
                    MatusLogger.log("Net", "Startup state acquired: wifi=" + root.wifiConnected + " ethernet=" + root.ethernetConnected);
                }
            }
        }
    }

    // Auto-refresh timer
    Timer {
        id: refreshTimer

        interval: 5000
        running: root.refCount > 0
        repeat: true
        onTriggered: root.refresh()
    }

    // Initial refresh on startup
    Component.onCompleted: {
        MatusLogger.log("Net", "Initializing network service");
        getInitialState.running = true;
        startupRefreshTimer.start();
    }

    Timer {
        id: startupRefreshTimer

        property int ticks: 0

        interval: 2000
        repeat: true

        onTriggered: {
            ticks++;
            if (ticks >= 5) {
                startupRefreshTimer.stop();
                return;
            }
            if (!root.wifiConnected && !root.ethernetConnected) {
                MatusLogger.log("Net", "Startup retry " + ticks);
                getInitialState.running = true;
            } else {
                startupRefreshTimer.stop();
            }
        }
    }
}
