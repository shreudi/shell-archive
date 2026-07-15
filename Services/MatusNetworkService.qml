pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import Quickshell.Networking
import qs.Core

// Network service backed by the Quickshell.Networking API (reactive DBus bindings).
// The only Process spawn is getEthernetIP — the native API exposes no IP addresses.
Item {
    id: root

    // ── Derived status ────────────────────────────────────────────────────────

    readonly property string networkStatus: {
        if (ethernetConnected)
            return "ethernet";
        if (wifiConnected)
            return "wifi";
        return "disconnected";
    }

    readonly property string primaryConnection: {
        if (ethernetConnected)
            return ethernetName;
        if (wifiConnected)
            return currentWifiSSID;
        return "";
    }

    // ── Internal device handles ───────────────────────────────────────────────

    // Flat JS arrays from the reactive ObjectModel.
    readonly property var _allDevices: Networking.devices?.values ?? []

    // First wifi / wired device (covers the typical single-device case).
    readonly property var _wifiDev: _allDevices.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property var _wiredDev: _allDevices.find(d => d.type === DeviceType.Wired) ?? null

    // Connected wifi network (the one network object with connected === true).
    readonly property var _connectedNet: {
        const dev = _wifiDev;
        if (!dev)
            return null;
        const nets = dev.networks?.values ?? [];
        for (const n of nets) {
            if (n.connected)
                return n;
        }
        return null;
    }

    // ── Ethernet properties ───────────────────────────────────────────────────

    property string ethernetIP: ""
    readonly property string ethernetInterface: _wiredDev?.name ?? ""
    readonly property bool ethernetConnected: _wiredDev?.connected ?? false
    readonly property string ethernetName: _wiredDev?.network?.name ?? ""

    // ── WiFi properties ───────────────────────────────────────────────────────

    readonly property string wifiInterface: _wifiDev?.name ?? ""
    readonly property bool wifiConnected: _wifiDev?.connected ?? false
    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool wifiAvailable: _wifiDev !== null
    readonly property string currentWifiSSID: _connectedNet?.name ?? ""
    readonly property int wifiSignalStrength: Math.round((_connectedNet?.signalStrength ?? 0) * 100)

    // ── WiFi networks list ────────────────────────────────────────────────────

    // Sorted view-model array: connected network first, then by signal strength.
    // Rebuilds when the ObjectModel changes (small dataset — acceptable).
    readonly property var wifiNetworks: {
        const dev = _wifiDev;
        if (!dev)
            return [];
        const list = dev.networks?.values ?? [];
        const result = [];
        const seen = new Set();
        for (const net of list) {
            if (!net?.name || seen.has(net.name))
                continue;
            seen.add(net.name);
            result.push({
                "ssid": net.name,
                "signal": Math.round(net.signalStrength * 100),
                "secured": net.security !== WifiSecurityType.Open,
                // ponytail: bssid not exposed by the native API; kept as "" for compat
                "bssid": "",
                "connected": net.connected,
                "saved": net.known
            });
        }
        result.sort((a, b) => {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            return b.signal - a.signal;
        });
        return result;
    }

    // ssidToConnectionName: derived from known networks for consumer compat.
    // With the native API "known" is the saved state, so name maps to itself.
    readonly property var ssidToConnectionName: {
        const map = {};
        for (const n of wifiNetworks) {
            if (n.saved)
                map[n.ssid] = n.ssid;
        }
        return map;
    }

    // Scanning state — reactive; set scannerEnabled on the device to control.
    readonly property bool isScanning: _wifiDev?.scannerEnabled ?? false

    // ── Connection state ──────────────────────────────────────────────────────

    property bool isConnecting: false
    property string connectingSSID: ""
    property string connectionError: ""
    property string connectionStatus: ""

    // Internal connect-flow state.
    // _pendingNetwork is re-resolved from the live model so we always track the
    // current WifiNetwork instance. Object identity captured at connect time can
    // go stale when the ObjectModel replaces instances during scan churn.
    property string _pendingSSID: ""
    readonly property var _pendingNetwork: {
        if (!_pendingSSID || !_wifiDev)
            return null;
        return _wifiDev.networks?.values?.find(n => n.name === _pendingSSID) ?? null;
    }

    // ── Signals ───────────────────────────────────────────────────────────────

    signal networksUpdated
    signal connectionChanged
    signal passwordRequired(string ssid)
    signal connectionResult(string status)

    // ── WiFi operations ───────────────────────────────────────────────────────

    function scanWifi() {
        if (!_wifiDev || !wifiEnabled)
            return;
        MatusLogger.log("Net", "Starting WiFi scan");
        _wifiDev.scannerEnabled = true;
    }

    function stopScan() {
        if (!_wifiDev)
            return;
        _wifiDev.scannerEnabled = false;
    }

    function toggleWifi() {
        MatusLogger.log("Net", "Toggling WiFi " + (wifiEnabled ? "off" : "on"));
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    function connectToWifi(ssid, password, bssid) {
        if (isConnecting) {
            MatusLogger.warn("Net", "Already connecting, ignoring request");
            return;
        }

        // Find the native WifiNetwork object by SSID.
        const network = _wifiDev?.networks?.values?.find(n => n.name === ssid) ?? null;
        if (!network) {
            MatusLogger.warn("Net", "SSID not found in scan results: " + ssid);
            return;
        }

        const secured = network.security !== WifiSecurityType.Open;
        const known = network.known;

        // Proactive password prompt: if secured + not saved + no password supplied → ask first.
        if (secured && !known && !password) {
            MatusLogger.log("Net", "Password required for " + ssid);
            connectionStatus = "password_required";
            passwordRequired(ssid);
            return;
        }

        MatusLogger.log("Net", "Connecting to " + ssid + (password ? " (with password)" : ""));
        isConnecting = true;
        connectingSSID = ssid;
        connectionError = "";
        connectionStatus = "connecting";
        _pendingSSID = ssid;
        connectionTimeoutTimer.restart();

        if (password) {
            network.connectWithPsk(password);
        } else {
            network.connect();
        }
    }

    function disconnectWifi() {
        if (!_wifiDev) {
            MatusLogger.warn("Net", "No WiFi device to disconnect");
            return;
        }
        MatusLogger.log("Net", "Disconnecting WiFi");
        if (isConnecting) {
            isConnecting = false;
            connectingSSID = "";
            _pendingSSID = "";
            connectionTimeoutTimer.stop();
        }
        _wifiDev.disconnect();
        connectionStatus = "";
        connectionChanged();
    }

    function forgetWifiNetwork(ssid) {
        const network = _wifiDev?.networks?.values?.find(n => n.name === ssid) ?? null;
        if (!network) {
            MatusLogger.warn("Net", "Cannot forget — SSID not found: " + ssid);
            return;
        }
        MatusLogger.log("Net", "Forgetting network: " + ssid);
        if (isConnecting && connectingSSID === ssid) {
            isConnecting = false;
            connectingSSID = "";
            _pendingSSID = "";
            connectionStatus = "";
            connectionTimeoutTimer.stop();
        }
        network.forget();
    }

    // ── Reactive side-effects ─────────────────────────────────────────────────

    // Forward model changes to the signal for consumers that listen to it.
    onWifiNetworksChanged: networksUpdated()

    onEthernetConnectedChanged: {
        if (ethernetConnected) {
            MatusLogger.log("Net", "Ethernet connected on " + ethernetInterface);
            getEthernetIP.running = true;
        } else {
            ethernetIP = "";
            MatusLogger.log("Net", "Ethernet disconnected");
        }
        connectionChanged();
    }

    onWifiConnectedChanged: {
        MatusLogger.log("Net", "WiFi connected: " + wifiConnected + " (" + currentWifiSSID + ")");
        connectionChanged();
    }

    onCurrentWifiSSIDChanged: connectionChanged()

    onConnectionStatusChanged: {
        const done = connectionStatus === "connected" || connectionStatus === "failed" || connectionStatus === "timeout" || connectionStatus === "invalid_password";
        if (done)
            statusClearTimer.restart();
    }

    // ── Connections: pending network result tracking ──────────────────────────

    // Watches the in-flight connect target for success / failure signals.
    Connections {
        // Functions must appear before bindings per Qt convention.
        function onConnectionFailed(reason) {
            MatusLogger.warn("Net", "Connection failed: " + ConnectionFailReason.toString(reason) + " for " + root._pendingSSID);
            switch (reason) {
            case ConnectionFailReason.NoSecrets:
                // Secrets still missing after our proactive check — prompt again.
                root.connectionStatus = "password_required";
                root.passwordRequired(root._pendingSSID);
                break;
            case ConnectionFailReason.WifiAuthTimeout:
                root.connectionStatus = "invalid_password";
                break;
            default:
                root.connectionStatus = "failed";
            }
            root.connectionError = ConnectionFailReason.toString(reason);
            root.isConnecting = false;
            root.connectingSSID = "";
            root._pendingSSID = "";
        }

        function onConnectedChanged() {
            if (!root._pendingNetwork?.connected)
                return;
            MatusLogger.log("Net", "Connected to " + root._pendingSSID);
            root.connectionStatus = "connected";
            root.connectionError = "";
            root.isConnecting = false;
            root.connectingSSID = "";
            root.connectionResult("connected");
            root.connectionChanged();
            root._pendingSSID = "";
        }

        enabled: root._pendingNetwork !== null
        target: root._pendingNetwork
    }

    // ── Timers ────────────────────────────────────────────────────────────────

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

    // Safety timeout: NM usually fires connectionFailed, but this is a backstop.
    Timer {
        id: connectionTimeoutTimer

        interval: 30000
        repeat: false
        onTriggered: {
            if (!root.isConnecting)
                return;
            MatusLogger.warn("Net", "Connection timeout for " + root.connectingSSID);
            root.connectionStatus = "timeout";
            root.isConnecting = false;
            root.connectingSSID = "";
            root.connectionResult("timeout");
            root._pendingSSID = "";
        }
    }

    // ── IP address (single unavoidable Process — native API exposes no IPs) ───

    Process {
        id: getEthernetIP

        command: root.ethernetInterface ? ["ip", "-4", "addr", "show", root.ethernetInterface] : []
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const match = text.match(/inet (\d+\.\d+\.\d+\.\d+)/);
                root.ethernetIP = match ? match[1] : "";
                MatusLogger.log("Net", "Ethernet IP: " + root.ethernetIP);
            }
        }
    }
}
