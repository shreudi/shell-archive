# Fix Bluetooth pairing/connecting (capability flags + native pre-trust)

## Root causes (verified)

1. **Adapter capability flags**: BlueZ persisted `Pairable: no` / `Discoverable: no`. Headset-initiated connections are impossible both ways (host invisible + incoming pairing refused). matushell never touches these flags; `/etc/bluetooth/main.conf` is pure defaults, so the state came from BlueZ's own persistence.
2. **Post-trust unguarded connect**: `btTrust.onExited` called `activeDevice.connect()` on already-self-connected devices → quickshell `is already connected` criticals → false 20s timeout failure.
3. **One-shot `bluetoothctl pair` false success**: exits 0 without bonding → chain trusted unbonded devices (`Trusted: yes / Paired: no` zombie).
4. **Discovery double-start**: cold-open runs `openLifecycle()` twice (Component.onCompleted + MatusDetailHost hook); quickshell has no in-flight StartDiscovery de-dup → `Error.InProgress` warnings.

Reference patterns: DankMaterialShell uses native `device.connect()` + native pre-trust (`device.trusted = true`) before every connect; pairs via their agent daemon, falling back to trust+connect implicit pairing. Quickshell exposes writable `adapter.pairable`/`adapter.discoverable` (+ timeouts) at `src/bluetooth/adapter.hpp:69–82`.

Round-1 fixes already landed (bond gate `pairVerify` Timer, discovery latch `discoveryPending`, stale guards): KEEP unchanged except where noted below.

---

## File 1: `Services/MatusBluetoothService.qml`

### 1.1 Header comment (lines ~10–16) — replace last three lines

```
// delegates are reused instead of rebuilt on every state change. bluetoothctl
// is only used to initiate pairing — Quickshell's Bluetooth API has no pairing
// agent yet, so interactive PIN flows need bluetoothctl's agent. A pair exit
// code of 0 is verified against BlueZ's paired flag before continuing —
// one-shot bluetoothctl exits 0 even when bonding failed.
```

### 1.2 New local-state property after `discoveryPending`

```qml
    // True while WE turned discoverability on for the scan/pairing window and
    // must restore the previous (usually off) state afterwards
    property bool discoverabilityLent: false
```

### 1.3 Three new functions after `stopDiscovery()`

```qml
    // BlueZ persists adapter capability flags — Pairable:no survives restarts
    // and silently blocks pairing initiated from headsets. Pairable is
    // required for bonding from either direction; force it on.
    function normalizeAdapterCapabilities() {
        if (!adapter || !adapter.enabled)
            return;
        if (!adapter.pairable) {
            MatusLogger.log("BT", "Enabling pairability");
            adapter.pairable = true;
        }
    }

    // Headset-initiated pairing needs the host visible — lend discoverability
    // for the scan window only and restore afterwards (GNOME-style)
    function lendDiscoverability() {
        if (!adapter || !adapter.enabled || adapter.discoverable)
            return;
        discoverabilityLent = true;
        adapter.discoverable = true;
    }

    function retractDiscoverability() {
        if (!discoverabilityLent)
            return;
        discoverabilityLent = false;
        if (adapter && adapter.discoverable)
            adapter.discoverable = false;
    }
```

### 1.4 Wire lending into discovery lifecycle

- `startDiscovery()`: insert `lendDiscoverability();` immediately before `adapter.discovering = true;`
- `stopDiscovery()`: insert `retractDiscoverability();` between `discoveryPendingFallback.stop();` and `adapter.discovering = false;`

### 1.5 Pre-trust in `connectDevice()` — insert before `device.connect();`

```qml
        MatusLogger.log("BT", "Connecting to " + connectingDevice);
        // Native pre-trust (DMS pattern): trusted bonds auto-reconnect and
        // skip service authorization prompts
        device.trusted = true;
        device.connect();
```

### 1.6 New function after `unpairDevice()` — replaces the btTrust process stage

```qml
    // Post-bond continuation of the pair chain. Devices routinely self-connect
    // right after bonding — calling connect() then trips quickshell's "is
    // already connected" critical and the status machine would time out into
    // a false "failed". Trust is a native writable property — no process.
    function continuePairAfterBond(device) {
        if (device.connected || device.state === BluetoothDeviceState.Connected) {
            MatusLogger.log("BT", "Already connected after bonding: " + getDisplayName(device));
            finishOperation("connected");
            return;
        }
        MatusLogger.log("BT", "Bonded, trusting and connecting " + connectingDevice);
        connectionStatus = "connecting";
        operationTimeout.restart();
        device.trusted = true;
        device.connect();
    }
```

### 1.7 Simplify `pairVerify.onTriggered` bonded branch

Replace the whole `if (dev && dev.paired) { ... }` body with:

```qml
            if (dev && dev.paired) {
                pairVerify.stop();
                root.continuePairAfterBond(dev);
            } else if (triesLeft <= 0) {
```

(the old body set `connectionStatus = "trusting"`, restarted timeout, launched `btTrust`)

### 1.8 Delete the entire `btTrust` Process block (id: btTrust, ~lines 423–457)

### 1.9 Revert/simplify `Connections.onConnectedChanged` — post-bond self-connect is now handled inside `continuePairAfterBond`, so phases narrow back to "connecting"

```qml
        function onConnectedChanged() {
            if (root.activeDevice.connected && root.connectionStatus === "connecting") {
                root.finishOperation("connected");
            } else if (!root.activeDevice.connected && root.connectionStatus === "disconnecting") {
                root.finishOperation("disconnected");
            }
        }
```

Restore original section comment (drop the "Success counts from any pre-link phase" sentences).

### 1.10 `operationTimeout` — remove "trusting" phase

- `interval:` → `root.connectionStatus === "pairing" ? 60000 : 20000`
- `onTriggered` condition: drop `|| root.connectionStatus === "trusting"`
- Comment stays valid (interactive PIN applies to the pair command itself)

### 1.11 Call sites for capability normalization

- `Component.onCompleted`: inside the existing `else` branch (adapter available), append `normalizeAdapterCapabilities();`
- Adapter `Connections.onEnabledChanged`: append

```qml
            if (root.adapter.enabled)
                normalizeAdapterCapabilities();
```

### 1.12 Comment touch-ups

- Section header `// --- bluetoothctl processes (pair/trust only) ---` → `// --- bluetoothctl process (pair initiation only) ---`
- Connection State block comment: still accurate (single-op machine), leave.

---

## File 2: `docs/architecture/system-services.md` (§2.5)

Rewrite bullets to:

- Backend bullet: QS API covers adapter state, enumeration, reactive tracking, **trust (`device.trusted = true`)**, connect/disconnect, forget. `bluetoothctl pair` Process **only initiates pairing** (no QS pairing agent).
- Keep ScriptModel rule as-is.
- **Rule (bond gate)**: keep round-1 text (poll `findDevice(addr).paired` ~3s cap; zombies explanation).
- **Rule (pre-trust)**: set `device.trusted = true` natively before every `connect()` (DMS pattern) — no `bluetoothctl trust` stage.
- **Rule (failure detection)**: keep, but replace the widened-phase sentence with: devices self-connect right after bonding — check `device.connected` before the post-bond connect or quickshell logs `is already connected` + false timeout failure.
- **Rule (adapter capabilities)**: BlueZ persists `Pairable`/`Discoverable`; stored `Pairable: no` blocks headset-initiated pairing in both directions. Force `pairable = true` on adapter appear/enable; lend `discoverable = true` only during scan windows (restore in stopDiscovery).
- Keep **Rule (discovery dedupe)** from round 1.
- Quick-reference decision table row `Pair/Trust Bluetooth Device` splits into:
  - `| Initiate Bluetooth Pairing | Process (One-shot) | ["bluetoothctl", "pair", addr] (QS API has no agent; verify bond via device.paired after) |`
  - `| Trust Bluetooth Device | Native API | device.trusted = true |`

---

## Verification matrix

1. `./scripts/check.sh` — clean (edited files must not appear even as hints).
2. Toggle BT on → `bluetoothctl show` reports `Pairable: yes`.
3. Open CC Bluetooth panel → `Discoverable: yes`; close panel (flushes warm content → stopDiscovery) → back to `no`.
4. Pair headset-in-pairing-mode from Available list → bond gate passes → row shows Connected, no `already connected` criticals, no false timeout.
5. With panel open, press headset's button (headset-initiated) → connects.
6. Regression: disconnect/reconnect bonded device; BT toggle cycles; rapid CC reopen (no InProgress warns); forget flow still works.
