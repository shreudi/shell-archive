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

---

### 4. Consolidated Window Click-Through Input Masking (`Region`)

**Problem/Context**
Spawning a separate `PanelWindow` for each popup (e.g. notification popups) is highly expensive and causes compositor layout/margins lag. However, consolidating multiple popups into a single large `PanelWindow` covering a large portion of the screen height means the transparent, empty spaces in the window's bounding box block mouse clicks to windows below them.

**Solution/Pattern**
Use Quickshell's native input `mask: Region` property. Rather than masking the entire `ListView` bounding box (which spans the full swipe/overshoot buffer width of 792px), configure a bounded `Region { x, y, width, height }` that only covers the vertical column where the cards actually sit, and bind its height dynamically to the `ListView`'s `contentHeight`.

```qml
// Modules/Notifications/NotificationPopups.qml
PanelWindow {
    id: root

    readonly property int popupWidth: 380
    readonly property int _leftSwipeBuffer: 380

    // Only allow clicks to land inside the active card boundary
    mask: Region {
        x: root._leftSwipeBuffer
        y: 0
        width: root.popupWidth
        height: popupListView.contentHeight
    }

    ListView {
        id: popupListView
        width: parent.width
        height: contentHeight
        // ...
    }
}
```

**Gotchas:**
*   **Swipe/Overshoot Buffers**: The left-swipe and right-overshoot buffer margins ($0\text{px}$ to $380\text{px}$ and $760\text{px}$ to $792\text{px}$) are excluded from the `mask`, allowing mouse events to pass straight through them even during active animations.

---

### 5. Efficient List Updates with `ScriptModel`

**Problem/Context**
When binding a dynamic JavaScript array (such as notifications or active popups) to a standard QML model, updating the array causes QML to fully recreate the list. This destroys and rebuilds all delegates from scratch, breaking add/remove entry animations and causing visual stutter.

**Solution/Pattern**
Use Quickshell's built-in `ScriptModel` type. It wraps a JavaScript list and uses a specified property to track object identity. When the list is mutated, `ScriptModel` calculates the minimal list edits (insertions, removals, moves) rather than rebuilding the list, allowing native QML `ListView` transitions to run smoothly.

```qml
ListView {
    id: popupListView
    // ...
    model: ScriptModel {
        // Evaluate equality based on the unique notification ID
        objectProp: "notifId"
        values: MatusNotificationService.popups
    }

    delegate: NotificationPopup {
        notifData: modelData
        onDismissRequested: {
            if (notifData)
                MatusNotificationService.dismissPopup(notifData);
        }
    }

    displaced: Transition {
        NumberAnimation {
            property: "y"
            duration: Theming.motionDurationFastSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: Theming.motionCurveFastSpatial
        }
    }
}
```

**Gotchas:**
*   **Delegate Destruction Timing**: If the delegate manages its own swipe or close exit animation, do not remove it from the backend list until the animation completes. Call a callback/signal (like `onDismissRequested` above) on the animation's `onStopped` handler. This allows the animation to play fully before `ScriptModel` removes the delegate and destroys it.
```
```

**Gotchas:**
*   **Slider Debouncing:** While the `blockReloadTimer` safely handles rapid `writeAdapter()` spam, allowing live visual feedback for UI properties (like fonts and padding), you **must** use `updateOnRelease: true` for settings that trigger external system changes (like `IdleMonitor` timeouts or `hyprsunset`). Spamming Wayland APIs or process spawns during a drag will DDOS the compositor or crash the listener. See `docs/performance.md` Section 10 for the full breakdown of when to use live vs. release-only updates.
