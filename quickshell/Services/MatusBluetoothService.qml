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
// is only used to initiate pairing — Quickshell's Bluetooth API has no pairing
// agent yet, so interactive PIN flows need bluetoothctl's agent. A pair exit
// code of 0 is verified against BlueZ's paired flag before continuing —
// one-shot bluetoothctl exits 0 even when bonding failed.
Item {
    id: root

    // --- Adapter State ---
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool btEnabled: (adapter && adapter.enabled) ?? false
    readonly property bool discovering: (adapter && adapter.discovering) ?? false
    readonly property bool connected: devices?.values.some(dev => dev && dev.connected) ?? false

    // State glyph shared by the bar pill, CC section, and dashboard
    readonly property string statusIcon: connected ? "bluetooth_connected" : (btEnabled ? "bluetooth" : "bluetooth_disabled")

    // Latch between issuing discovering = true and BlueZ confirming it via
    // PropertiesChanged — quickshell has no in-flight de-dup, so a second
    // write in that window sends a duplicate StartDiscovery and gets
    // org.bluez.Error.InProgress back.
    property bool discoveryPending: false

    // True while WE turned discoverability on for the scan/pairing window and
    // must restore the previous (usually off) state afterwards
    property bool discoverabilityLent: false

    // All device objects known to BlueZ. Paired devices persist here with
    // their real names while disconnected and even while the adapter is
    // powered off — they leave only when forgotten or culled by BlueZ.
    readonly property var devices: adapter ? adapter.devices : null

    // --- Device Lists ---
    // Cached arrays recomputed imperatively by _refreshDeviceLists() —
    // filtering/sorting inside the ScriptModel values bindings re-ran on
    // every per-device property flip during scans (performance.md §6–§7).
    // Identity-diffed ScriptModels still reuse/move delegates in place.
    property var _pairedDevices: []
    property var _availableDevices: []

    property ScriptModel pairedDevicesModel: ScriptModel {
        comparisonMode: ObjectComparison.Identity
        values: root._pairedDevices
    }

    property ScriptModel availableDevicesModel: ScriptModel {
        comparisonMode: ObjectComparison.Identity
        values: root._availableDevices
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
    // Deferred reconnect attempts used on the current fresh-bond connect (max 3)
    property int connectRetriesUsed: 0

    // One imperative recompute: paired always listed, unpaired only while
    // discovering (capped at 20) — same sortDevices ordering as before.
    // Triggers: devices list changes, discovering flips, and per-device
    // paired/connected/name flips (Repeater at the bottom) — the old
    // binding tracked those per-device properties, so a devices-only
    // trigger would miss them.
    function _refreshDeviceLists() {
        if (!root.devices) {
            root._pairedDevices = []
            root._availableDevices = []
            return
        }
        const paired = []
        const available = []
        const all = root.devices.values
        for (let i = 0; i < all.length; i++) {
            const dev = all[i]
            if (!dev)
                continue
            if (dev.paired)
                paired.push(dev)
            else if (root.discovering)
                available.push(dev)
        }
        paired.sort(root.sortDevices)
        available.sort(root.sortDevices)
        root._pairedDevices = paired
        root._availableDevices = available.slice(0, 20)
    }

    function sortDevices(a, b) {
        const aConnected = a.connected
        const bConnected = b.connected
        if (aConnected !== bConnected)
            return aConnected ? -1 : 1

        const aName = a.name || a.deviceName || ""
        const bName = b.name || b.deviceName || ""
        const aHasRealName = aName.includes(" ") && aName.length > 3
        const bHasRealName = bName.includes(" ") && bName.length > 3

        if (aHasRealName && !bHasRealName)
            return -1
        if (!aHasRealName && bHasRealName)
            return 1

        if (aHasRealName && bHasRealName)
            return aName.localeCompare(bName)

        return (a.address || "").localeCompare(b.address || "")
    }

    function getDisplayName(device) {
        return device.name || device.deviceName || device.address || "Unknown Device"
    }

    function getDeviceIcon(device) {
        if (!device)
            return "bluetooth"

        const name = (device.name || device.deviceName || "").toLowerCase()
        const icon = (device.icon || "").toLowerCase()

        const audioKeywords = ["headset", "audio", "headphone", "airpod", "arctis", "buds", "earbuds"]
        if (audioKeywords.some(keyword => icon.includes(keyword) || name.includes(keyword)))
            return "headset"

        if (icon.includes("mouse") || name.includes("mouse"))
            return "mouse"

        if (icon.includes("keyboard") || name.includes("keyboard"))
            return "keyboard"

        const phoneKeywords = ["phone", "iphone", "android", "samsung", "pixel"]
        if (phoneKeywords.some(keyword => icon.includes(keyword) || name.includes(keyword)))
            return "smartphone"

        if (icon.includes("watch") || name.includes("watch"))
            return "watch"

        if (icon.includes("speaker") || name.includes("speaker"))
            return "speaker"

        if (icon.includes("display") || name.includes("tv") || name.includes("monitor"))
            return "tv"

        if (icon.includes("printer") || name.includes("printer"))
            return "printer"

        if (icon.includes("camera") || name.includes("camera"))
            return "video_camera"

        if (icon.includes("joystick") || name.includes("controller") || name.includes("gamepad"))
            return "gamepad"

        return "bluetooth"
    }

    function findDevice(address) {
        const list = devices?.values ?? []
        for (const dev of list) {
            if (dev && dev.address === address)
                return dev
        }
        return null
    }

    function toggle() {
        if (!adapter) {
            MatusLogger.warn("BT", "No adapter available")
            return
        }
        MatusLogger.log("BT", "Toggling bluetooth " + (!adapter.enabled ? "on" : "off"))
        adapter.enabled = !adapter.enabled
    }

    function toggleDiscovery() {
        if (!adapter) {
            MatusLogger.warn("BT", "No adapter available")
            return
        }
        // A pending start counts as discovering — a stop issued mid-start races BlueZ
        if (adapter.discovering || discoveryPending) {
            stopDiscovery()
        } else {
            startDiscovery()
        }
    }

    function startDiscovery() {
        if (!adapter) {
            MatusLogger.warn("BT", "No adapter available")
            return
        }
        if (adapter.discovering || discoveryPending)
            return
        MatusLogger.log("BT", "Starting discovery")
        discoveryPending = true
        discoveryPendingFallback.restart()
        lendDiscoverability()
        adapter.discovering = true
    }

    function stopDiscovery() {
        if (!adapter) {
            MatusLogger.warn("BT", "No adapter available")
            return
        }
        if (!adapter.discovering && !discoveryPending)
            return
        MatusLogger.log("BT", "Stopping discovery")
        discoveryPending = false
        discoveryPendingFallback.stop()
        retractDiscoverability()
        adapter.discovering = false
    }

    // BlueZ persists adapter capability flags — Pairable:no survives restarts
    // and silently blocks pairing initiated from headsets. Pairable is
    // required for bonding from either direction; force it on.
    function normalizeAdapterCapabilities() {
        if (!adapter || !adapter.enabled)
            return
        if (!adapter.pairable) {
            MatusLogger.log("BT", "Enabling pairability")
            adapter.pairable = true
        }
    }

    // Headset-initiated pairing needs the host visible — lend discoverability
    // for the scan window only and restore afterwards (GNOME-style)
    function lendDiscoverability() {
        if (!adapter || !adapter.enabled || adapter.discoverable)
            return
        discoverabilityLent = true
        adapter.discoverable = true
    }

    function retractDiscoverability() {
        if (!discoverabilityLent)
            return
        discoverabilityLent = false
        if (adapter && adapter.discoverable)
            adapter.discoverable = false
    }

    function connectDevice(device) {
        if (!device) {
            MatusLogger.warn("BT", "Cannot connect to null device")
            return
        }

        const addr = device.address || ""
        if (!addr)
            return
        if (device.connected) {
            MatusLogger.warn("BT", "Device already connected: " + getDisplayName(device))
            return
        }
        if (device.state === BluetoothDeviceState.Connecting || device.state === BluetoothDeviceState.Disconnecting) {
            MatusLogger.warn("BT", "Device busy: " + getDisplayName(device))
            return
        }
        if (connectingDevice !== "") {
            MatusLogger.warn("BT", "Already connecting to " + connectingDevice)
            return
        }

        connectingDevice = getDisplayName(device)
        connectingDeviceAddress = addr
        activeDevice = device
        isPairing = false
        connectionStatus = "connecting"
        operationTimeout.restart()
        MatusLogger.log("BT", "Connecting to " + connectingDevice)
        // Native pre-trust (Dux Shell pattern): trusted bonds auto-reconnect and skip service authorization prompts
        device.trusted = true
        device.connect()
    }

    function disconnectDevice(device) {
        if (!device) {
            MatusLogger.warn("BT", "Cannot disconnect from null device")
            return
        }

        const addr = device.address || ""
        if (!addr)
            return
        if (!device.connected) {
            MatusLogger.warn("BT", "Device not connected: " + getDisplayName(device))
            return
        }
        if (connectingDevice !== "") {
            MatusLogger.warn("BT", "Already connecting to " + connectingDevice)
            return
        }

        connectingDevice = getDisplayName(device)
        connectingDeviceAddress = addr
        activeDevice = device
        isPairing = false
        connectionStatus = "disconnecting"
        operationTimeout.restart()
        MatusLogger.log("BT", "Disconnecting from " + connectingDevice)
        device.disconnect()
    }

    function pairDevice(device) {
        if (!device) {
            MatusLogger.warn("BT", "Cannot pair with null device")
            return
        }

        const addr = device.address || ""
        if (!addr)
            return
        if (device.paired) {
            MatusLogger.log("BT", "Device already paired: " + getDisplayName(device))
            connectDevice(device)
            return
        }
        if (connectingDevice !== "") {
            MatusLogger.warn("BT", "Already connecting to " + connectingDevice)
            return
        }

        connectingDevice = getDisplayName(device)
        connectingDeviceAddress = addr
        activeDevice = device
        isPairing = true
        connectionStatus = "pairing"
        operationTimeout.restart()
        MatusLogger.log("BT", "Pairing with " + connectingDevice)

        // bluetoothctl owns the pairing agent, so interactive PIN flows work
        btPair.command = ["bluetoothctl", "pair", addr]
        btPair.running = true
    }

    function unpairDevice(address) {
        const dev = findDevice(address)
        if (!dev) {
            MatusLogger.warn("BT", "Cannot unpair unknown device: " + address)
            return
        }

        MatusLogger.log("BT", "Unpairing " + getDisplayName(dev))
        dev.forget()
    }

    // Post-bond continuation of the pair chain. Devices routinely self-connect
    // right after bonding — calling connect() then trips quickshell's "is
    // already connected" critical and the status machine would time out into
    // a false "failed". Trust is a native writable property — no process.
    function continuePairAfterBond(device) {
        // Many devices open a bare post-bond ACL link with no profiles
        // attached (audio sinks/sources never come up) and drop it moments
        // later — quickshell refuses connect() on a connected device, so the
        // link can't be upgraded in place. Hold the status open and confirm
        // the link survives before declaring success.
        if (device.connected || device.state === BluetoothDeviceState.Connected) {
            MatusLogger.log("BT", "Connected after bonding, verifying link holds: " + getDisplayName(device))
            bondHoldVerify.restart()
            return
        }
        beginPostBondConnect(device)
    }

    function beginPostBondConnect(device) {
        MatusLogger.log("BT", "Bonded, trusting and connecting " + connectingDevice)
        connectionStatus = "connecting"
        operationTimeout.restart()
        device.trusted = true
        connectRetriesUsed = 0
        // A device holding its own post-bond self-connect reports Connecting —
        // piling a second Connect() on top trips quickshell's "already
        // connecting" guard, so let the in-flight attempt resolve on its own
        if (device.state === BluetoothDeviceState.Connecting)
            return
        device.connect()
    }

    function finishOperation(status) {
        MatusLogger.log("BT", "Operation finished: " + status)
        operationTimeout.stop()
        // Status first — Osd reads connectingDevice while handling the change
        connectionStatus = status
        clearOperation()
    }

    function clearOperation() {
        connectingDevice = ""
        connectingDeviceAddress = ""
        activeDevice = null
        isPairing = false
        connectRetriesUsed = 0
    }

    onConnectionStatusChanged: {
        if (hasTerminalStatus)
            statusClearTimer.restart()
    }

    Component.onCompleted: {
        MatusLogger.log("BT", "Bluetooth service initialized")
        if (!adapter) {
            MatusLogger.warn("BT", "No bluetooth adapter available")
        } else {
            MatusLogger.log("BT", "Adapter available: " + (adapter.name || adapter.adapterId || "Unknown"))
            normalizeAdapterCapabilities()
        }
        _refreshDeviceLists()
    }

    // Hot-plugged adapters sync their persisted flags during construction —
    // enabled/pairable never emit changed signals for those initial values,
    // so normalize explicitly on every adapter swap
    onAdapterChanged: normalizeAdapterCapabilities()

    onDevicesChanged: _refreshDeviceLists()

    onDiscoveringChanged: _refreshDeviceLists()

    // Native connect/disconnect completion tracking on the active device.
    // connectedChanged covers success; stateChanged reverting to a settled
    // state without a connected flip covers DBus failure (the API reports no
    // errors to QML, only the optimistic state rollback). Fresh bonds get
    // deferred reconnect attempts with backoff before surfacing the failure —
    // see pairConnectRetry.
    Connections {
        function onConnectedChanged() {
            if (root.activeDevice.connected && root.connectionStatus === "connecting") {
                root.finishOperation("connected")
            } else if (!root.activeDevice.connected && root.connectionStatus === "disconnecting") {
                root.finishOperation("disconnected")
            }
        }

        function onStateChanged() {
            if (root.connectionStatus === "connecting" && root.activeDevice.state === BluetoothDeviceState.Disconnected) {
                // BlueZ needs a beat to register a fresh bond's profiles, so
                // early post-bond connects can fail transiently — retry with
                // backoff before reporting the failure to the user
                if (root.isPairing && root.connectRetriesUsed < 3) {
                    pairConnectRetry.interval = [1000, 3000, 5000][root.connectRetriesUsed]
                    root.connectRetriesUsed++
                    pairConnectRetry.restart()
                    return
                }
                root.finishOperation("failed")
            } else if (root.connectionStatus === "disconnecting" && root.activeDevice.state === BluetoothDeviceState.Connected) {
                root.finishOperation("failed")
            }
        }

        target: root.activeDevice
    }

    // adapter.devices is a CONSTANT ObjectModel: device add/remove emits
    // valuesChanged on it, never devicesChanged — refresh on both paths
    Connections {
        function onValuesChanged() {
            root._refreshDeviceLists()
        }

        target: root.devices
    }

    // Per-device flips that feed _refreshDeviceLists(); one inert
    // Connections per known device, torn down with the device
    Instantiator {
        model: root.devices ? root.devices.values : []

        delegate: Connections {
            required property var modelData

            function onPairedChanged() {
                root._refreshDeviceLists()
            }

            function onConnectedChanged() {
                root._refreshDeviceLists()
            }

            function onNameChanged() {
                root._refreshDeviceLists()
            }

            function onDeviceNameChanged() {
                root._refreshDeviceLists()
            }

            function onAddressChanged() {
                root._refreshDeviceLists()
            }

            target: modelData
        }
    }

    // --- bluetoothctl process (pair initiation only) ---

    Process {
        id: btPair

        running: false

        onExited: function (exitCode) {
            // Stale if the operation was already finished (timeout)
            if (root.connectingDeviceAddress === "")
                return

            // A bond can land even when bluetoothctl reports failure (agent
            // noise) — let the bond gate decide instead of failing instantly
            if (exitCode !== 0)
                MatusLogger.warn("BT", "Pair command exited " + exitCode + " for " + root.connectingDevice + ", verifying bond anyway")

            // Exit 0 does not imply a bond either — verify against BlueZ before trusting
            MatusLogger.log("BT", "Pair command finished, verifying bond for " + root.connectingDevice)
            pairVerify.triesLeft = 32
            // ~8s at the 250ms interval
            pairVerify.restart()
        }
    }

    // Confirms the pair command produced a real BlueZ bond before the chain
    // continues — polling findDevice().paired reads reactive state,
    // no bluetoothctl output parsing. The immediate first tick catches bonds
    // that landed before process exit; exhausting the ticks means the device
    // never bonded (typically: not in pairing mode).
    Timer {
        id: pairVerify

        property int triesLeft: 0

        interval: 250
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            // Operation may have been finished elsewhere while polling
            if (root.connectingDeviceAddress === "") {
                pairVerify.stop()
                return
            }

            triesLeft--
            const dev = root.findDevice(root.connectingDeviceAddress)
            if (dev && dev.paired) {
                pairVerify.stop()
                root.continuePairAfterBond(dev)
            } else if (triesLeft <= 0) {
                pairVerify.stop()
                MatusLogger.warn("BT", "No bond after pair command for " + root.connectingDevice + " — is the device in pairing mode?")
                root.finishOperation("failed")
            }
        }
    }

    // Deferred reconnects for the fresh-bond transient failure window —
    // Connect() issued immediately after bonding can fail while BlueZ is
    // still registering the bond's profiles; backoff retries cover it.
    // interval is set per attempt in onStateChanged before each restart
    Timer {
        id: pairConnectRetry

        repeat: false
        onTriggered: {
            // Operation may have been finished elsewhere while waiting
            if (root.connectingDeviceAddress === "" || root.connectionStatus !== "connecting")
                return
            const dev = root.findDevice(root.connectingDeviceAddress)
            if (!dev || !dev.paired || dev.connected || dev.state === BluetoothDeviceState.Connecting)
                return
            MatusLogger.log("BT", "Retrying post-bond connect: " + root.connectingDevice)
            root.operationTimeout.restart()
            dev.trusted = true
            dev.connect()
        }
    }

    // Confirms a device's own post-bond self-connect actually holds — bare
    // ACL links without profiles drop within seconds, and the drop must be
    // caught inside the pair operation (before the row ever shows "Saved")
    Timer {
        id: bondHoldVerify

        interval: 5000
        repeat: false
        onTriggered: {
            const dev = root.findDevice(root.connectingDeviceAddress)
            if (!dev || !dev.paired)
                return
            // operation finished or device vanished while holding
            if (dev.connected || dev.state === BluetoothDeviceState.Connected) {
                MatusLogger.log("BT", "Post-bond link held: " + root.connectingDevice)
                root.finishOperation("connected")
                return
            }
            MatusLogger.log("BT", "Post-bond link dropped, connecting properly: " + root.connectingDevice)
            root.beginPostBondConnect(dev)
        }
    }

    // Client-side cap on each connect/pair/disconnect stage — the native
    // API has no timeout of its own and bluetoothctl pair can hang on
    // unavailable devices. Pair gets a longer cap because interactive
    // PIN/passkey confirmation routinely outlasts BlueZ's ~30s agent window.
    Timer {
        id: operationTimeout

        interval: root.connectionStatus === "pairing" ? 60000 : 20000
        repeat: false
        onTriggered: {
            if (root.connectionStatus === "connecting" || root.connectionStatus === "pairing" || root.connectionStatus === "disconnecting") {
                MatusLogger.warn("BT", "Operation timed out: " + root.connectionStatus)
                root.finishOperation("failed")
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
                root.connectionStatus = ""
        }
    }

    // Safety valve for the discovery latch: if StartDiscovery errored,
    // Discovering never flips true and the latch must clear itself —
    // including releasing the discoverability it borrowed
    Timer {
        id: discoveryPendingFallback

        interval: 2000
        repeat: false
        onTriggered: {
            if (root.adapter && root.adapter.discovering)
                return
            // confirmation raced in late — latch already cleared
            root.discoveryPending = false
            root.retractDiscoverability()
        }
    }

    // Adapter change handling: clears the discovery latch once BlueZ confirms
    // the session (state itself is consumed via bindings)
    Connections {
        function onEnabledChanged() {
            MatusLogger.log("BT", "Adapter enabled: " + root.adapter.enabled)
            if (root.adapter.enabled)
                normalizeAdapterCapabilities()
        }

        function onDiscoveringChanged() {
            if (root.discoveryPending && root.adapter.discovering) {
                root.discoveryPending = false
                discoveryPendingFallback.stop()
            }
            MatusLogger.log("BT", "Adapter discovering: " + root.adapter.discovering)
        }

        target: root.adapter
        ignoreUnknownSignals: true
    }
}
