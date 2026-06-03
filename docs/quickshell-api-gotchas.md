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
In Wayland, creating a `WlSessionLock` surface (to lock the screen) grabs the input seat to ensure security. Compositors like Hyprland treat this seat grab as "user activity." This instantly resets the global idle timer to `0` and emits `isIdle: false` to all active `IdleMonitor`s. If you have cascading timeouts (e.g., 300s Lock, 330s Screen Off), this fake wake event will accidentally trigger "wake up" actions (like `dpms on`), permanently stalling the sleep cycle.

**Solution/Pattern**
Use a debounce timer to mask the fake wake event immediately after requesting a screen lock.

```qml
// Services/MatusIdleService.qml
Timer {
    id: lockWakeDebounceTimer
    interval: 1500
}

IdleMonitor {
    id: lockMonitor
    timeout: root._lockTimeout
    onIsIdleChanged: {
        if (isIdle) {
            lockWakeDebounceTimer.start(); // Start the shield
            root.lockRequested();          // Creates the WlSessionLock surface
        }
    }
}

IdleMonitor {
    id: screenOffMonitor
    onIsIdleChanged: {
        if (!isIdle) {
            if (lockWakeDebounceTimer.running) {
                // Ignore the fake wake caused by the seat grab!
                return;
            }
            Hyprland.dispatch("dpms on");
        }
    }
}
```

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