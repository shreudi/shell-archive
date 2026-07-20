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

    readonly property alias wifiNetworks: wifiListModel

    // Debounced trigger to sync target networks model
    readonly property int _networksTrigger: {
        const dev = root._wifiDev;
        if (!dev)
            return 0;
        const list = dev.networks?.values ?? [];
        let sum = 0;
        for (const n of list) {
            sum += Math.round(n.signalStrength * 100) + (n.connected ? 1 : 0) + (n.known ? 1 : 0);
        }
        return sum;
    }

    // ssidToConnectionName: derived from known networks for consumer compat.
    // With the native API "known" is the saved state, so name maps to itself.
    readonly property var ssidToConnectionName: {
        const map = {};
        const dev = _wifiDev;
        if (!dev)
            return map;
        const list = dev.networks?.values ?? [];
        for (const n of list) {
            if (n.known && n.name)
                map[n.name] = n.name;
        }
        return map;
    }

    // Scanning state — reactive; set scannerEnabled on the device to control.
    readonly property bool isScanning: _wifiDev?.scannerEnabled ?? false

    // ── Connection state ──────────────────────────────────────────────────────

    // Derived from _pendingSSID so external code cannot desync the connect-flow
    // state machine. All transitions happen via _pendingSSID assignment.
    readonly property bool isConnecting: _pendingSSID !== ""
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
    signal enterpriseCredentialsRequired(string ssid)
    signal connectionResult(string status)

    // ── WiFi operations ───────────────────────────────────────────────────────

    // Enterprise (WPA-EAP / 802.1X) security types share the nmcli EAP flow in
    // connectToEnterpriseWifi — the native WifiNetwork API only handles PSK/SAE.
    // One helper drives model tagging, proactive prompting, and failure classification.
    function isEnterpriseSecurity(security) {
        return security === WifiSecurityType.Wpa2Eap || security === WifiSecurityType.WpaEap || security === WifiSecurityType.Leap || security === WifiSecurityType.DynamicWep;
    }

    // Clears all in-flight connect-flow state. Called by the enterprise
    // credentials popup's cancel path so a stale timeout can never overwrite a
    // user-initiated cancel.
    function cancelPendingConnect() {
        connectingSSID = "";
        _pendingSSID = "";
        connectionTimeoutTimer.stop();
        connectionStatus = "";
    }

    function syncWifiModel() {
        const dev = root._wifiDev;
        if (!dev) {
            wifiListModel.clear();
            root.networksUpdated();
            return;
        }
        const list = dev.networks?.values ?? [];
        const target = [];
        const seen = new Set();
        for (const net of list) {
            if (!net?.name || seen.has(net.name))
                continue;
            seen.add(net.name);
            target.push({
                "ssid": net.name,
                "signal": Math.round(net.signalStrength * 100),
                "secured": net.security !== WifiSecurityType.Open,
                // Enterprise (WPA-EAP / 802.1X) networks need identity+password and
                // are connected via nmcli (see connectToEnterpriseWifi). DynamicWep
                // is also 802.1X-based and routed through the same EAP flow.
                "enterprise": isEnterpriseSecurity(net.security),
                "connected": net.connected,
                "saved": net.known
            });
        }
        target.sort((a, b) => {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            return b.signal - a.signal;
        });

        // Sync target array to wifiListModel incrementally
        for (let i = 0; i < target.length; i++) {
            const item = target[i];
            if (i < wifiListModel.count) {
                const current = wifiListModel.get(i);
                if (current.ssid === item.ssid) {
                    if (current.signal !== item.signal) wifiListModel.setProperty(i, "signal", item.signal);
                    if (current.secured !== item.secured) wifiListModel.setProperty(i, "secured", item.secured);
                    if (current.enterprise !== item.enterprise) wifiListModel.setProperty(i, "enterprise", item.enterprise);
                    if (current.connected !== item.connected) wifiListModel.setProperty(i, "connected", item.connected);
                    if (current.saved !== item.saved) wifiListModel.setProperty(i, "saved", item.saved);
                } else {
                    let foundIdx = -1;
                    for (let j = i + 1; j < wifiListModel.count; j++) {
                        if (wifiListModel.get(j).ssid === item.ssid) {
                            foundIdx = j;
                            break;
                        }
                    }
                    if (foundIdx !== -1) {
                        wifiListModel.move(foundIdx, i, 1);
                        const moved = wifiListModel.get(i);
                        if (moved.signal !== item.signal) wifiListModel.setProperty(i, "signal", item.signal);
                        if (moved.secured !== item.secured) wifiListModel.setProperty(i, "secured", item.secured);
                        if (moved.enterprise !== item.enterprise) wifiListModel.setProperty(i, "enterprise", item.enterprise);
                        if (moved.connected !== item.connected) wifiListModel.setProperty(i, "connected", item.connected);
                        if (moved.saved !== item.saved) wifiListModel.setProperty(i, "saved", item.saved);
                    } else {
                        wifiListModel.insert(i, item);
                    }
                }
            } else {
                wifiListModel.append(item);
            }
        }
        while (wifiListModel.count > target.length) {
            wifiListModel.remove(wifiListModel.count - 1);
        }
        root.networksUpdated();
    }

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
        const isEnterprise = isEnterpriseSecurity(network.security);

        // Proactive enterprise prompt: EAP networks need identity + password,
        // not just a PSK. Hand off to the dedicated enterprise connect flow.
        if (isEnterprise && !known) {
            MatusLogger.log("Net", "Enterprise credentials required for " + ssid);
            connectionStatus = "enterprise_required";
            enterpriseCredentialsRequired(ssid);
            return;
        }

        // Proactive password prompt: if secured + not saved + no password supplied → ask first.
        if (secured && !known && !password) {
            MatusLogger.log("Net", "Password required for " + ssid);
            connectionStatus = "password_required";
            passwordRequired(ssid);
            return;
        }

        MatusLogger.log("Net", "Connecting to " + ssid + (password ? " (with password)" : ""));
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

    // Enterprise (WPA-EAP / 802.1X) connection via nmcli. Quickshell's native
    // WifiNetwork API only exposes connect()/connectWithPsk() (both gated to
    // PSK/SAE); there is no QML path to configure 802.1X settings on a brand-
    // new connection profile. nmcli is a one-shot Process spawn (tier 3 of the
    // service priority ladder) — NetworkManager then reactively updates the
    // Quickshell Networking model, so the existing onConnectedChanged handler
    // completes the success path. The credentials popup offers PEAP/MSCHAPv2
    // (the standard eduroam set) and TTLS/PAP (common EU eduroam).
    // ponytail: TLS (needs a client-cert UX) and LEAP (Cisco legacy) are not
    // offered — add a method + cert picker if a real network requires them.
    function _eapMethodArgs(method) {
        switch (method) {
        case "ttls":
            return ["ttls", "pap"];
        case "peap":
        default:
            return ["peap", "mschapv2"];
        }
    }

    function connectToEnterpriseWifi(ssid, identity, password, method, caCertPath) {
        method = method || "peap";
        if (isConnecting) {
            MatusLogger.warn("Net", "Already connecting, ignoring enterprise request");
            return;
        }
        if (!identity || !password) {
            MatusLogger.warn("Net", "Enterprise connect needs identity + password");
            connectionStatus = "invalid_credentials";
            return;
        }
        if (!wifiInterface) {
            MatusLogger.warn("Net", "Cannot connect to enterprise WiFi - no interface");
            connectionStatus = "failed";
            connectionError = "No Wi-Fi interface";
            return;
        }

        MatusLogger.log("Net", "Connecting to enterprise WiFi (" + method + (caCertPath ? ", ca-cert" : "") + "): " + ssid);
        connectingSSID = ssid;
        connectionError = "";
        connectionStatus = "connecting";
        _pendingSSID = ssid;
        connectionTimeoutTimer.restart();

        // Stash args for the Process; set running=true to launch. bash receives
        // positional args so identity/password need no shell escaping.
        const [eap, phase2] = _eapMethodArgs(method);
        eapConnectProcess.ssidArg = ssid;
        eapConnectProcess.ifaceArg = wifiInterface;
        eapConnectProcess.identityArg = identity;
        eapConnectProcess.passwordArg = password;
        eapConnectProcess.eapArg = eap;
        eapConnectProcess.phase2Arg = phase2;
        eapConnectProcess.caCertArg = caCertPath || "";
        eapConnectProcess.running = true;
    }

    function disconnectWifi() {
        if (!_wifiDev) {
            MatusLogger.warn("Net", "No WiFi device to disconnect");
            return;
        }
        MatusLogger.log("Net", "Disconnecting WiFi");
        if (isConnecting) {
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
            connectingSSID = "";
            _pendingSSID = "";
            connectionStatus = "";
            connectionTimeoutTimer.stop();
        }
        network.forget();
    }

    // ── Reactive side-effects ─────────────────────────────────────────────────

    on_NetworksTriggerChanged: rebuildTimer.restart()
    on_WifiDevChanged: syncWifiModel()
    onWifiEnabledChanged: syncWifiModel()

    Component.onCompleted: syncWifiModel()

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
        const done = connectionStatus === "connected" || connectionStatus === "failed" || connectionStatus === "timeout" || connectionStatus === "invalid_password" || connectionStatus === "invalid_credentials";
        if (done)
            statusClearTimer.restart();
    }

    // ── Connections: pending network result tracking ──────────────────────────

    // Watches the in-flight connect target for success / failure signals.
    Connections {
        // Functions must appear before bindings per Qt convention.
        function onConnectionFailed(reason) {
            MatusLogger.warn("Net", "Connection failed: " + ConnectionFailReason.toString(reason) + " for " + root._pendingSSID);
            // Capture target SSID + security before clearing _pendingSSID below.
            // Enterprise networks need identity + password (Credentials popup),
            // PSK networks need just a password (Password popup).
            const pendingSsid = root._pendingSSID;
            const pendingSec = root._pendingNetwork?.security;
            const isEnterprise = isEnterpriseSecurity(pendingSec);
            switch (reason) {
            case ConnectionFailReason.NoSecrets:
                // Secrets still missing after our proactive check — prompt again.
                if (isEnterprise) {
                    root.connectionStatus = "invalid_credentials";
                    root.enterpriseCredentialsRequired(pendingSsid);
                } else {
                    root.connectionStatus = "password_required";
                    root.passwordRequired(pendingSsid);
                }
                break;
            case ConnectionFailReason.WifiAuthTimeout:
                // Enterprise auth timeouts are treated as credential failures
                // ("Wrong credentials"); PSK timeouts map to "Wrong password".
                root.connectionStatus = isEnterprise ? "invalid_credentials" : "invalid_password";
                break;
            default:
                root.connectionStatus = "failed";
            }
            root.connectionError = ConnectionFailReason.toString(reason);
            root.connectingSSID = "";
            root._pendingSSID = "";
        }

        function onConnectedChanged() {
            if (!root._pendingNetwork?.connected)
                return;
            MatusLogger.log("Net", "Connected to " + root._pendingSSID);
            root.connectionStatus = "connected";
            root.connectionError = "";
            root.connectingSSID = "";
            root.connectionResult("connected");
            root.connectionChanged();
            root._pendingSSID = "";
        }

        enabled: root._pendingNetwork !== null
        target: root._pendingNetwork
    }

    // ── Timers ────────────────────────────────────────────────────────────────

    ListModel {
        id: wifiListModel
    }

    Timer {
        id: rebuildTimer

        interval: 150
        repeat: false
        onTriggered: syncWifiModel()
    }

    Timer {
        id: statusClearTimer

        interval: 3000
        repeat: false
        onTriggered: {
            const done = root.connectionStatus === "connected" || root.connectionStatus === "failed" || root.connectionStatus === "timeout" || root.connectionStatus === "invalid_password" || root.connectionStatus === "invalid_credentials";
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

    // ── Enterprise Wi-Fi (nmcli one-shot — native API can't add EAP profiles) ─

    Process {
        id: eapConnectProcess

        // Arg slots populated by connectToEnterpriseWifi before running=true.
        property string ssidArg: ""
        property string ifaceArg: ""
        property string identityArg: ""
        property string passwordArg: ""
        property string eapArg: "peap"
        property string phase2Arg: "mschapv2"
        property string caCertArg: ""
        // Stash stderr text from the collector; classification happens in
        // onExited where the exit code is available. nmcli can emit GLib/DBus
        // warnings to stderr on successful connections, so non-empty stderr
        // alone is not a reliable failure signal.
        property string stderrText: ""

        running: false

        // bash -c "script" name arg1 arg2 ... — $0 = "matushell", $1 = ssid,
        // $2 = iface, $3 = identity, $4 = password, $5 = eap method, $6 = phase2,
        // $7 = optional CA cert path. Positional args bypass shell-escaping
        // concerns entirely. `nmcli connection delete` is run best-effort
        // (|| true) so a first-time connect with no prior profile does not abort
        // the chain. The trailing `|| { ...; false; }` cleans up the profile if
        // `connection up` fails (e.g. wrong credentials) so the next attempt can
        // re-prompt instead of being gated by isSaved.
        //
        // CA cert handling: when $7 is empty (the common case for networks that
        // don't publish a CA cert), system-ca-certs is disabled so activation
        // succeeds — but the EAP server cert is NOT verified, exposing the
        // handshake to rogue-AP/evil-twin credential theft when roaming. When $7
        // is set, the cert is pinned and system-ca-certs is enabled.
        // ponytail: $4 (password) rides in argv for ~1s, readable via /proc or
        // ps by same-user/root. Upgrade to a secret-agent/stdin feed if local
        // process credential exposure becomes a concern.
        command: ["bash", "-c", "if [ -n \"$7\" ]; then cert=(\"802-1x.ca-cert\" \"$7\" \"802-1x.system-ca-certs\" \"yes\"); else cert=(\"802-1x.system-ca-certs\" \"no\"); fi; nmcli connection delete \"$1\" >/dev/null 2>&1 || true; nmcli connection add type wifi ifname \"$2\" con-name \"$1\" ssid \"$1\" -- wifi-sec.key-mgmt wpa-eap 802-1x.eap \"$5\" 802-1x.phase2-auth \"$6\" 802-1x.identity \"$3\" 802-1x.password \"$4\" \"${cert[@]}\" && nmcli connection up \"$1\" || { nmcli connection delete \"$1\" >/dev/null 2>&1; false; }", "matushell", ssidArg, ifaceArg, identityArg, passwordArg, eapArg, phase2Arg, caCertArg]

        stdout: StdioCollector {
            onStreamFinished: {
                // nmcli prints success ("Connection '...' (...) successfully added."
                // and "Connection successfully activated") to stdout. We rely on
                // the reactive onConnectedChanged handler to flip connectionStatus
                // to "connected" once NetworkManager completes activation.
                MatusLogger.log("Net", "EAP connect stdout: " + (text || "").trim());
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                eapConnectProcess.stderrText = text || "";
            }
        }

        // Fired after stdout/stderr streams are drained. exitCode is the
        // authoritative failure signal — non-zero means the chain failed (and
        // the profile was already cleaned up by the shell `|| { ... }` branch).
        onExited: function (exitCode) {
            if (exitCode === 0)
                return;

            // Race guard: the reactive onConnectionFailed handler may have
            // already resolved this attempt (e.g. NM fired WifiAuthTimeout
            // before the process exited). Both paths clean up the profile.
            if (root._pendingSSID === "")
                return;

            const err = (eapConnectProcess.stderrText || "").trim();
            MatusLogger.warn("Net", "EAP connection failed (exit " + exitCode + "): " + err);

            // Classify failure. Secrets/auth/eap keywords → credentials;
            // everything else → generic failure.
            const lower = err.toLowerCase();
            if (lower.includes("secret") || lower.includes("auth") || lower.includes("password") || lower.includes("credential") || lower.includes("eap"))
                root.connectionStatus = "invalid_credentials";
            else
                root.connectionStatus = "failed";
            root.connectionError = err;
            root.connectingSSID = "";
            root._pendingSSID = "";
            root.connectionTimeoutTimer.stop();
        }
    }
}
