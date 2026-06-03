## Quickshell API Gotchas

Significant architectural quirks, race conditions, and silent failures within Quickshell's native APIs and how to safely work around them.

### When to read / When to use

- Using `IdleMonitor` or `ext-idle-notify-v1`
- Reading configs with `FileView` and `watchChanges: true`
- Experiencing silent failures when dynamically updating QS API properties
- Designing hot-reload systems for JSON files

---

### 1. IdleMonitor Runtime Update Bug (Wayland Corruption)

**Problem/Context**
Changing the `timeout` property on an active `IdleMonitor` (e.g., via a UI slider or a property binding evaluating during startup) forces Quickshell to instantly destroy and recreate the Wayland `ext_idle_notification_v1` listener. If this happens rapidly, it DDOS-es the Wayland compositor, corrupting the listener and silently breaking idle detection permanently.

**Solution/Pattern**
Never dynamically update the timeout of a live `IdleMonitor`. Instead, wrap the monitors in a QML `Loader` and perform a "soft reboot" by destroying and recreating the entire component when settings change.

```qml
// Services/MatusIdleService.qml
Timer {
    id: reloadMonitorsTimer
    interval: 50
    onTriggered: monitorLoader.active = true
}

function restartMonitors() {
    if (monitorLoader.active) {
        monitorLoader.active = false; // Destroys corrupted Wayland objects
        reloadMonitorsTimer.start();  // Recreates them fresh 50ms later
    } else if (MatusConfig.configLoaded) {
        reloadMonitorsTimer.start();
    }
}

// Trigger restartMonitors() whenever timeouts change
on_LockTimeoutChanged: restartMonitors()

Loader {
    id: monitorLoader
    active: MatusConfig.configLoaded
    sourceComponent: Item {
        IdleMonitor {
            timeout: root._lockTimeout
            // ...
        }
    }
}
```

---

### 2. IdleMonitor & Session Locks (The Seat Grab Reset)

**Problem/Context**
In Wayland, creating a `WlSessionLock` surface (to lock the screen) grabs the input seat to ensure security. Compositors like Hyprland treat this seat grab as "user activity." This instantly resets the global idle timer to `0` and emits `isIdle: false` to all active `IdleMonitor`s. If you have a screen-off monitor alongside a lock monitor, this fake wake event will fire the `!isIdle` branch, accidentally calling `dpms on` or cancelling a suspend countdown while the lock surface is still being established.

**Failed Approach — The Debounce Timer (Do Not Use)**
The intuitive fix is to start a debounce timer when the lock is requested, and in the `screenOffMonitor`'s `!isIdle` branch, swallow the event with `return;` if the timer is still running:

```qml
// BROKEN — do not copy this pattern
if (!isIdle) {
    if (lockWakeDebounceTimer.running) {
        return; // "ignore the fake wake"
    }
    Hyprland.dispatch("dpms on");
}
```

This causes the **"Black Screen Trap"**: swallowing the `isIdle: false` event without changing the underlying QML property leaves the `IdleMonitor` state permanently stuck at `false`. Because `onIsIdleChanged` only fires when the boolean *flips*, subsequent real user input is silently ignored — the screen stays black until the monitor times out again from scratch.

**Solution/Pattern**
Separate the turn-off monitor from the wake monitor. Use a dedicated short-timeout `wakeMonitor` that is only `enabled` when the screen is actually off. This guarantees that real activity is always caught regardless of whatever lock surface events are in flight.

```qml
// Services/MatusIdleService.qml
// Tracks dpms state so wakeMonitor only runs when needed
property bool screenIsOff: false

IdleMonitor {
    id: screenOffMonitor
    timeout: root._screenOffTimeout
    respectInhibitors: true
    enabled: root._screenOffEnabled && root._screenOffTimeout > 0 && !root.idleInhibited
    onIsIdleChanged: {
        if (isIdle) {
            if (MatusConfig.idleLockBeforeSleep) {
                root.lockRequested();
                dpmsOffTimer.start(); // 200ms delay for WlSessionLock to establish
            } else {
                Hyprland.dispatch("dpms off");
                root.screenIsOff = true;
            }
        }
        // No !isIdle branch here — wakeMonitor handles waking
    }
}

// Only active when screen is off; short timeout catches any real input
IdleMonitor {
    id: wakeMonitor
    timeout: 100
    respectInhibitors: false
    enabled: root.screenIsOff
    onIsIdleChanged: {
        if (!isIdle) {
            MatusLogger.log("Idle", "User activity detected, dpms on");
            Hyprland.dispatch("dpms on");
            root.screenIsOff = false; // Disables this monitor until next screen-off
        }
    }
}
```

The `dpmsOffTimer` sets `root.screenIsOff = true` in its `onTriggered`, activating the `wakeMonitor` only after the screen has actually turned off.

**Gotchas:**
*   **`respectInhibitors: false` on `wakeMonitor`:** The wake monitor must not respect idle inhibitors, otherwise a running inhibitor would also suppress the wake detection and leave the screen stuck off.
*   **State is reset on monitor reload:** `screenIsOff` is a property on the service root, not inside the `Loader`. It survives monitor reloads correctly. If it were inside the `sourceComponent`, a settings change triggering `restartMonitors()` would reset it to `false` while the screen is off, preventing wake detection.

---

### 3. FileView + JsonAdapter Hot-Reload Crashes

**Problem/Context**
When `watchChanges: true` is enabled on a `FileView` containing a `JsonAdapter`, Quickshell attempts to read the file the exact millisecond it is modified. Because terminal editors (`nano`, `vim`) save by creating and renaming temp files, Quickshell often catches the file while it is halfway written to the disk. This results in a fatal `JSON Parse Error` that silently wipes the entire config back to defaults in memory.

**Solution/Pattern**
Disable instant reloads. Use a dual-timer QML intercept pattern: a blocking timer to ignore internal UI saves, and a delayed timer to give external editors time to finish writing before parsing the JSON.

```qml
// Core/MatusConfig.qml
Timer {
    id: blockReloadTimer
    interval: 500
}

Timer {
    id: manualReloadTimer
    interval: 100
    onTriggered: {
        configFile.reload(); // Safe to parse now
        root.configReloadedExternally(); // Trigger OSD
    }
}

FileView {
    id: configFile
    watchChanges: true
    blockLoading: true
    
    onFileChanged: {
        if (!blockReloadTimer.running) {
            // External save detected! Wait 100ms for OS to finish writing.
            manualReloadTimer.restart();
        }
    }
    
    onAdapterUpdated: {
        if (_fileLoaded) {
            // Internal UI save detected! Shield FileView from reacting to our own write.
            blockReloadTimer.restart();
            writeAdapter();
        }
    }
}
```

**Gotchas:**
*   **Slider Debouncing:** While the `blockReloadTimer` safely handles rapid `writeAdapter()` spam, allowing live visual feedback for UI properties (like fonts and padding), you **must** use `updateOnRelease: true` for settings that trigger external system changes (like `IdleMonitor` timeouts or `hyprsunset`). Spamming Wayland APIs or process spawns during a drag will DDOS the compositor or crash the listener. See `docs/performance.md` Section 10 for the full breakdown of when to use live vs. release-only updates.
