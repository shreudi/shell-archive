# Quickshell & Wayland Gotchas: Services, Persistence, Timers & Go Backend

<!--
Agent Navigation Card:
- Domain: FileView & JsonAdapter Races, Networking, Matugen/Wallpaper Handoff, Monotonic Timers, Service Retain/Release & Go Daemon
- Index: .agents/docs/constraints/gotchas.md
- Key Symbols: `FileView`, `JsonAdapter`, `Networking.wifiEnabled`, `matugen`, `Timer`, `retain()`, `image://qsimage`, `dbus.SystemBus()`
- Related Docs: .agents/docs/constraints/performance.md, .agents/docs/architecture/system-services.md, .agents/docs/backend/architecture.md
- Relevant Skills: code-review, backend-dev
-->

## 3. `FileView` + `JsonAdapter` Hot-Reload Corruption
*   **Problem:** Editors (like VS Code or vim) save files using temp-swap files. If a `FileView` watches the config file with `watchChanges: true`, it attempts to parse the JSON the exact millisecond it is modified—often catching it half-written. This causes a `JSON Parse Error`, which silently wipes the `JsonAdapter` in memory, resetting all configurations back to defaults.
*   **Rule:** Never reload file adapters instantly on file change.
*   **Pattern:** Implement a dual-timer buffer (100ms delay for external saves, 500ms reload block for internal UI saves) to isolate write/read events.


---

## 15. `Networking.wifiEnabled` Bounces on Enable (Optimistic Echo + rfkill Confirm)
*   **Problem:** Binding an edge-triggered animation or feedback effect to a rising edge of `Networking.wifiEnabled` (e.g. the CC network row icon's spring leap on `active`) fires **twice** on a single user toggle — a visible "double spin".
*   **Root Cause (quickshell source, `src/network/`):** The QML setter's chain is `NetworkingQml::setWifiEnabled` → `NetworkManager::setWifiEnabled` (`src/network/nm/backend.cpp:227`), which does an **optimistic local echo** — `bWifiEnabled = enabled` notifies QML *immediately*, before the async D-Bus `Set` even leaves. The property maps 1:1 to NetworkManager's `WirelessEnabled`, which is **rfkill soft-block coupled**: NM can legitimately emit an intermediate `PropertiesChanged(false)` (rfkill state restore race, hard-block interplay) before the final confirmation. The binding chain then sees `false → true → false → true` — two genuine rising edges, each a real value change with a NOTIFY. A failed D-Bus `Set` is never reverted/re-read (the reply only logs errors), adding more flip paths. Bluetooth does not bounce this way — its toggle path is not rfkill-echoed.
*   **Rule:** Never drive edge-triggered feedback directly from `wifiEnabled` rising edges without a coalescing guard.
*   **Pattern (settle-window coalesce in `MatusIconButton.triggerLeap`):** Guard the shared trigger so a re-engage while the previous animation is still playing is a no-op — the animation's own settle duration (~550ms spring) is the natural coalescing window, and if the shape is already mid-spin a second trigger adds nothing visually:
```qml
function triggerLeap() {
    if (!materialBg.springSettled)
        return; // mid-spin re-engage = backend echo, not new state
    ...
}
```
*   **Why not debounce the service property:** a debounce on `wifiEnabled` would delay the honest engage feedback (the leap should fire the instant the user toggles) and needs its own timer plumbing per property; the visual coalesce fixes every bouncy-property consumer at the one function they all route through.


---

## 16. Async `FileView` Load vs Early Event Writers (Empty-Base Overwrite)
*   **Problem:** `FileView` loads asynchronously (`blockLoading: false` default). During scene boot **and every hot reload**, event-driven writers (notification ingest, IPC handlers) can fire *before* `onLoaded` populates state. The first write then persists the empty initial value — silently wiping the file (hit in `MatusNotificationService`: a notification arriving mid-rebuild overwrote `notification_history.json` with a 1-entry list, losing all loaded history).
*   **Rule:** Gate writers on a `loaded` flag set in both `onLoaded` and `onLoadFailed`. Events arriving pre-load are buffered, then concatenated after load. Never save before the flag is set.
*   **Pattern (`MatusNotificationService.qml`):**
```qml
property bool historyLoaded: false
property var _pendingHistory: []

function _addToHistory(notifData) {
    var snap = snapshot(notifData);
    if (!historyLoaded) {
        _pendingHistory = [snap].concat(_pendingHistory);
        return;
    }
    historyList = [snap].concat(historyList).slice(0, max);
    save();
}

function _flushPendingHistory() {
    if (!historyLoaded || _pendingHistory.length === 0)
        return;
    historyList = _pendingHistory.concat(historyList).slice(0, max);
    _pendingHistory = [];
    save();
}

FileView {
    onLoaded: { list = adapter.value; loaded = true; flushPending(); }
    onLoadFailed: error => { if (error === FileViewError.FileNotFound) writeAdapter(); loaded = true; flushPending(); }
}
```
*   **Note:** `MatusConfig` is immune — it uses `blockLoading: true` (sync load) and no event-driven writes. For new service-owned files, prefer the buffer pattern over `blockLoading` to keep boot non-blocking.


---

## 17. matugen's Image Cache Ignores `--source-color-index`
*   **Problem:** With `caching = true` in the user's matugen config, matugen caches generated palettes per image at `~/.cache/matugen/images/<name>.<content-hash>.<SchemeType>.<x>.<x>.<x>.json`. On a cache hit it skips the extraction **and generation pipeline entirely** — and the cache key does **not** include the source color index. Every run with a different `--source-color-index` therefore silently returns the originally-cached palette (verified empirically: identical output for indices 0–3 on a cached image; distinct palettes once the cache entries are removed). This affects real runs and `--dry-run` runs alike — and a dry run re-caches its result, so it can also *poison* the next real run at a different index.
*   **Rule:** Every shell-driven matugen invocation goes through `MatusMatugenService.cachedMatugenCommand()` — a single `sh -c` chain that `rm -f`s the image's cache entries (`<dir>/<filename>.*.json`, glob left unquoted so the shell expands it; the path prefix is `shq`-quoted) before `exec`-ing the real command. One process, no clear/run race, exit codes propagate through `exec`.
*   **Cost:** shell-driven runs always regenerate (~1s) instead of hitting matugen's cache. Correctness beats the latency; if it ever matters, track the cached index per image and skip the clear only on a match.


---

## 20. Wallpaper Apply Flashes the Old Palette (Two-Phase Color Handoff)
*   **Problem:** Applying a wallpaper is a two-palette event. The live preview palette (a ~40ms dry-run) is already on the shell, but the real recolor is a full matugen run — the user's own templates, `post_hook`s, and the failure-fallback retry can all stretch it well past the preview handoff. If apply clears `previewPath` naively, the preview palette reverts to the OLD applied palette instantly and the shell visibly flashes `preview → old → new` as the recolor lands seconds later.
*   **Rule:** Never let a live override palette revert before its replacement is actually loaded. Order matters: `applyWallpaper` calls `MatusMatugenService.holdPreview()` FIRST (`previewHold` makes `updatePreviewRun` defer the empty-key revert), then clears `previewPath`/updates the path, then recolors.
*   **Pattern (hold → release-on-arrival → timeout backstop):**
    1.  **Release on arrival:** `Theming.appliedPaletteChanged` fires only when the new palette file has actually been reloaded — that is the one safe swap moment. Since preview and applied palettes are both thumb-derived (see gotcha §17 / system-services §2.11), the handoff is visually a no-op.
    2.  **Timeout backstop:** a 5s `previewHoldTimer` covers paths where the applied palette never changes (double recolor failure, palette write failure) so stale preview colors can't stick forever.
    3.  **Re-entrancy:** the release re-evaluates the current `previewKey` instead of blindly clearing, so re-entering the launcher mid-hold and previewing a different wallpaper is safe — a fresh preview run takes over.
*   **Reference:** caelestia guards the same race with `previewColourLock`/`pendingPreviewClear` (deferred preview-clear until the persisted scheme file reloads). Full mechanism: system-services.md §2.11 "Apply-time palette hold".


---

## 22. Qt Timers Are Monotonic — Long One-Shots Miss Wall-Clock Deadlines Across Suspend
*   **Problem:** Scheduling a QML `Timer` with `interval = target - Date.now()` (hours or days out) silently misfires after system suspend. Qt timers run on the monotonic clock, which freezes while suspended, while the target timestamp came from the wall clock — an alarm set for 07:00 on a laptop suspended overnight rings hours after resume (found in `MatusAlarmService`).
*   **Rule:** Never trust a long `Timer.interval` to hit a wall-clock deadline. Cap the interval (~60s) and re-check `Date.now()` on every expiry, re-arming until the deadline actually passes.
*   **Pattern:** `MatusAlarmService.scheduleNext()` + `fireTimer.onTriggered`. Countdown-style services (Timer/Stopwatch/Pomodoro) are immune: they recompute from `Date.now()` on every short tick, so they jump to the true remaining/elapsed time after resume.


---

## 24. Double Retain Leaks High-Frequency Service Timers Across Initial Tab Open
*   **Problem:** When a view component checks `isOpen` in both `onIsOpenChanged` and `Component.onCompleted`, opening directly to that tab triggers both handlers and calls `service.retain()` twice (`retainedCount = 2`). On close or tab switch, `onIsOpenChanged` decrements only once (`retainedCount = 1`), permanently leaking the background timer in its high-frequency (~30 FPS) active loop.
*   **Rule:** Always guard `retain()` / `release()` calls in consuming tab views with a local `retained` boolean.
*   **Pattern (`StopwatchTab.qml`, `TimerTab.qml`):**
```qml
property bool retained: false

function syncRetain() {
    if (isOpen && !retained) {
        retained = true;
        MatusStopwatchService.retain();
    } else if (!isOpen && retained) {
        retained = false;
        MatusStopwatchService.release();
    }
}

onIsOpenChanged: syncRetain()
Component.onCompleted: syncRetain()
Component.onDestruction: if (retained) MatusStopwatchService.release()
```


---

## 28. `image://qsimage` Notification URLs Die With the Notification Object
*   **Problem:** Quickshell serves notification images (the fdo `image-data` hint, e.g. Discord avatars) as `image://qsimage/<handle>/<index>` URLs, but the raw bytes live **on the `Notification` QObject itself** (quickshell source: `NotificationImage` handle in `src/services/notifications/dbusimage.cpp`, registered in the process-global `liveImages` map). Dismissing the notification — or reloading the shell (`keepOnReload: false`) — deregisters the handle and the provider then returns a null image ("Requested image from unknown handle"). There is **no API to fetch the raw bytes**: the only route is rendering the URL through an `Image` element. Storing the URL in `notification_history.json` therefore persists a reference to nothing (history previews silently blank; quickshell source `src/core/imageprovider.cpp`, `src/services/notifications/server.cpp`).
*   **Rule:** Materialize provider images to disk **during ingest**, while the notification object is alive. Never persist an `image://qsimage` URL to history/state JSON — swap it for the cached `file://` path once the PNG lands.
*   **Pattern (`MatusNotificationService.qml` + `NotifData.qml`)** — port of caelestia's dummy-image approach (`caelestia-dots/shell` `services/NotifData.qml` + `plugin/src/Caelestia/cutils.cpp saveItem`): one pixel-invisible grab window (mapped so `grabToImage` has a render context, `mask: Region {}` so it never intercepts input, `color: "transparent"`) hosts a reusable `Image` (`x: -9999`, `y: -9999`, `width: 128`, `height: 128`, `cache: false`, `asynchronous: false`). Off-screen coordinates keep the image outside the mapped window's visible viewport (preventing on-screen flashes during grabs) while `grabToImage` captures the full 128x128 buffer at full opacity. `asynchronous: false` is deliberate: the provider serves pre-decoded D-Bus bytes (`dbusimage.cpp` `createImage()` is a `reinterpret_cast` wrap, no decode), so sync load is a memcpy and removes the async-provider race where `grabToImage` fires against a not-yet-textured image. Jobs are queued: load URL → `grabToImage(cb)` → `result.saveToFile(notif-images/<hash>.png)` → patch the matching history entry by URL equality. Fail-fast on `Image.Error` and a 5s watchdog prevent wedged jobs. `cleanupOrphanImages()` must keep the in-flight target file or a concurrent prune deletes it mid-grab.
```qml
Image {
    // Positioned off-screen so the item never renders in the visible viewport, preventing on-screen flashes.
    // grabToImage captures the item's local coordinate frame at full opacity regardless of parent window viewport.
    x: -9999
    y: -9999
    width: 128
    height: 128
    cache: false
    // Sync by design: provider bytes are pre-decoded (reinterpret_cast wrap), so sync load is a
    // memcpy and avoids grabToImage racing the async provider's texture upload
    asynchronous: false
    onStatusChanged: {
        if (status === Image.Error)
            finishImageCache(false, jobId)
        else if (status === Image.Ready)
            grabImage.grabToImage(result => result.saveToFile(targetPath))
    }
}
```
*   **Gotcha within the gotcha:** `grabToImage` requires the item to be in a **mapped window** (returns null otherwise) — hence hosting it in a mapped `PanelWindow` rather than an offscreen `Item`. `visible: false` windows never render, so the window must stay mapped (pixel- and input-invisible) *while grabbing*; `MatusNotificationService` wraps `imageGrabWindow` in a `LazyLoader` active only while `_imageCacheBusy || _imageCacheQueue.length > 0` so no idle Wayland surface stays mapped when the queue is empty.


---

## 33. Go Daemon: Shared `dbus.SystemBus()` Singleton, Mutex-Held Broadcasts & Blocking `handleClient`
*   **Problem 1 (Shared D-Bus singleton):** `godbus/dbus`'s `dbus.SystemBus()` returns a process-global singleton shared across all daemon subsystems. Calling `.Close()` on it during one subsystem's shutdown (`display`, `power`) tears down the bus for every other subsystem.
    *   **Rule:** Always open a private connection via `dbus.ConnectSystemBus()` (or `dbus.ConnectSessionBus()` for `mpris`, kept persistent and reconnected on error) when a subsystem manages its own lifecycle and calls `.Close()`.
*   **Problem 2 (Mutex-held `broadcast()` deadlock):** Calling `s.broadcast()` while holding `s.mu.Lock()` deadlocks if `s.Data()` acquires `s.mu.RLock()` (hit in `nightlight`'s 5th-crash handler).
    *   **Rule:** Always release `s.mu.Unlock()` before calling `s.broadcast()`, `exec.Command`, or any blocking I/O.
*   **Problem 3 (Blocking `server.handleClient`):** Running slow RPCs (`record_stop`, `skwd` walld calls, `power` `pkexec`, `hypr_*` socket queries) synchronously on `server.handleClient`'s reader goroutine stalls all subsequent IPC commands from Quickshell.
    *   **Rule:** Dispatch any blocking or I/O-bound IPC handler asynchronously via `s.srv.Go(...)` (and note `server.handleClient` copies `scanner.Bytes()` before dispatch so async handlers never race with the next `scanner.Scan()`).
