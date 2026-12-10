# Quickshell & Wayland Gotchas: Wayland, Hyprland & Input

<!--
Agent Navigation Card:
- Domain: Wayland Layer Shell, Hyprland Compositor Quirks, IdleMonitor, Seat Grabs, Input Masks & Pointer Events
- Index: .agents/docs/constraints/gotchas.md
- Key Symbols: `IdleMonitor`, `WlSessionLock`, `Region`, `ExclusionMode.Ignore`, `HoverHandler`, `j/clients`
- Related Docs: .agents/docs/constraints/performance.md, .agents/docs/architecture/unified-shell.md
- Relevant Skills: code-review, design-standard
-->

## 1. `IdleMonitor` Runtime Timeout Changes
*   **Problem:** Changing the `timeout` property on a live `IdleMonitor` (e.g., via a settings slider) forces Quickshell to instantly destroy and recreate the Wayland `ext_idle_notification_v1` listener. Rapid slider drags flood the Wayland compositor, corrupting the listener and breaking idle detection permanently.
*   **Rule:** Never dynamically update the `timeout` of an active `IdleMonitor`.
*   **Pattern (Soft Reboot):** Wrap monitors in a `Loader` and toggle `active` to safely destroy and recreate them:
```qml
Loader {
    id: monitorLoader
    active: MatusConfig.configLoaded
    sourceComponent: Item {
        IdleMonitor { timeout: MatusConfig.services.idle.lockTimeout }
    }
}
function restartMonitors() {
    monitorLoader.active = false;
    reloadTimer.restart(); // 50ms delay, then active = true
}
```


---

## 2. `IdleMonitor` Session Locks (The Seat Grab Reset)
*   **Problem:** Establishing a `WlSessionLock` (to lock the screen) grabs the input seat. Hyprland treats this seat grab as "user activity", resetting the compositor's idle timer to `0` and sending `isIdle: false` to all active monitors. If a screen-off monitor is active, this false wake event wakes the screen right after locking.
*   **Rule:** Do not ignore the false wake event using a simple debounce timer in the screen-off handler. This leaves the `IdleMonitor`'s QML state permanently stuck, ignoring subsequent real user input (known as the **Black Screen Trap**).
*   **Pattern (Separate Wake Monitor):** Split idle and wake monitoring:
    1.  `screenOffMonitor` turns the screen off and requests the lock screen, then starts a 200ms delay timer.
    2.  The delay timer sets `screenIsOff = true`, which enables a separate, short-duration `wakeMonitor` (100ms timeout).
    3.  `wakeMonitor` must set `respectInhibitors: false` (to capture activity even during media playback) and is disabled once it wakes the screen.


---

## 4. Input Click-Through Masking (`Region`)
*   **Problem:** Consolidating multiple floating overlays (like notification popups) into a single large `PanelWindow` prevents Wayland margin lag, but the empty transparent spaces in the large window's bounding box block mouse events to applications underneath.
*   **Rule:** Apply a dynamic input `mask: Region` to the window.
*   **Pattern:** Exclude margins and swipe buffers from the mask. Bind the Region height to the content height:
```qml
PanelWindow {
    id: root
    mask: Region {
        x: root._leftSwipeBuffer
        y: 0
        width: root.popupWidth
        height: popupListView.contentHeight
    }
}
```


---

## 8. Hyprland Reload Layer Rule Wiping
*   **Problem:** When `hyprctl reload` is executed (e.g., via `matugen` config generation), Hyprland completely drops all dynamic layer rules injected via `hyprctl eval` (like dynamic `ignore_alpha`). It falls back to the default `matus.lua` shell config. If that default config enables blur but omits `ignore_alpha`, Hyprland aggressively blurs the entire `PanelWindow` bounding box, turning fully transparent (`0.0` alpha) pixels into solid frosted glass.
*   **Rule:** Provide a zero-alpha fallback rule in the Lua config and auto-restore dynamic rules immediately via IPC.
*   **Pattern:**
    1. Add `ignore_alpha = 0.0` to the base Lua config (`matus.lua`) to act as a safety net during the split-second reload window.
    2. In `MatusConfig.qml`, import `Quickshell.Hyprland` and listen to the `configreloaded` raw event to instantly re-inject the dynamic user settings:
```qml
Connections {
    target: Hyprland
    function onRawEvent(event) {
        if (event.name === "configreloaded" && root.configLoaded) {
            root.updateHyprlandLayerRules();
        }
    }
}
```


---

## 9. Centered Overlays vs Exclusive Zones (`ExclusionMode.Ignore`)
*   **Problem:** Using `exclusiveZone: 0` on a full-screen `PanelWindow` (like a modal dialog or `MatusCenteredModal`) causes the window to respect the exclusive zones of *other* panels. If your top bar has `exclusiveZone: 36`, the compositor shrinks your modal's usable area by 36px from the top. Consequently, `anchors.centerIn: parent` places the modal in the center of the *remaining* space, resulting in it looking physically pushed down and off-center relative to the actual monitor boundaries.
*   **Rule:** Never use `exclusiveZone: 0` for overlays that need to span the absolute physical screen edges.
*   **Pattern:** Use `exclusionMode: ExclusionMode.Ignore` (maps to `-1` in the Wayland protocol). This completely detaches the panel from the compositor's usable-area logic, ensuring its bounding box matches the true physical monitor resolution.


---

## 10. HoverHandler Shadowing MouseArea Hover at High Z-Order
*   **Problem:** An `Item` with a `HoverHandler` placed at a high z-order (e.g. `z: 9999`) will shadow `MouseArea.containsMouse` on items below it in the overlapping region. In Qt 6's unified pointer delivery, the `HoverHandler` on the higher-z item receives the hover event first and the delivery agent does not continue down to lower `MouseArea` items — even though `HoverHandler` is theoretically "passive." The result: widget hover effects (ripple, background highlight, cursor shape) silently fail in the overlap zone, and the user must move the cursor outside the `HoverHandler`'s bounds (typically "slightly lower") to trigger the widget's `MouseArea`.
*   **Rule:** Never let a `HoverHandler`-equipped `Item` geometrically overlap with interactive `MouseArea` items at a lower z-order. Hover trigger zones must be **adjacent**, not overlapping.
*   **Pattern:** Size the `HoverHandler` item to cover only the gap between the screen edge and the content area. In `BarContent.qml`, `topHoverArea` (the edge-reveal trigger) has its height set to match `contentArea`'s `topMargin` — the two zones are seamlessly adjacent with zero overlap:
```qml
// topHoverArea: covers screen edge → contentArea.topMargin (edge trigger only)
height: (root._mergedWithFrame ? 0 : root._frameInset) + root._topPad + Math.floor(Theming.barPadding / 2)
// contentArea starts immediately below at the same topMargin
```


---

## 12. Special Workspace Reopens After Overlay Close (Hyprland Focus Restoration)
*   **Problem:** Open a special workspace (e.g. `Super+D` → `special:communication`), close it, then open and close a floating window (Settings Hub, Polkit). The special workspace **reopens on its own** if the active regular workspace is empty (no toplevels).
*   **Root Cause:** When an xdg toplevel `FloatingWindow` unmaps on close, Hyprland runs focus restoration. If the active regular workspace has no windows, Hyprland falls back to the most-recently-used workspace (the just-closed special workspace) and re-shows it.
*   **Solution (`MatusFloatingWindow` Workspace Anchoring):** Standalone floating windows (Hub, Polkit) anchor the active regular workspace before unmap (`quickshell/Components/Overlays/MatusFloatingWindow.qml`):
    *   **Workspace Anchoring (`ws.activate()`):** On `close()`, dispatch `ws.activate()` for the current regular workspace (`id > 0 && !name.startsWith("special:")`). This informs Hyprland to retain focus on the current workspace even though it is empty.
    *   **IPC-before-unmap ordering (`closeTimer`):** `close()` dispatches `ws.activate()` immediately, but delays `visible = false` and `closeFinished()` by 50ms via `closeTimer`. Because `ws.activate()` is asynchronous Hyprland IPC over a `QLocalSocket`, this 50ms head start guarantees the workspace anchor lands at Hyprland before the Wayland surface unmaps and before the parent loader destroys the window on `closeFinished`. Calling `ws.activate()` in the same turn as `visible = false` always loses the race against the Wayland unmap.
*   **Layer Surfaces (Unified Shell & Centered Modals):** Bar popouts are plain `Item`s hosted inside the single persistent `matushell:shell` window and never unmap. Centered modals (`MatusCenteredModal.qml`) use a fullscreen click-outside catcher `MouseArea` and let their ~150–250ms close animation naturally exceed any compositor refocus window.
*   **Layer Surfaces on Already-Empty Workspaces (`WlrKeyboardFocus.OnDemand` + `Top`/`Overlay` `None` Surfaces):**
    *   **Why `ws.activate()` is a no-op on an already-empty workspace:** When a special workspace closes onto an empty regular workspace while a layer surface (like `matushell:wallpaper` or `matushell:bgwidgets`) covers the screen, Hyprland's `CMonitor::setSpecialWorkspace(nullptr)` calls `refocus()` (`mouseMoveUnified(0, true, false)`), which sees `foundSurface != nullptr` and **never clears `Desktop::focusState()->m_focusWindow`** (it still points to the window on the closed special workspace). Calling `ws.activate()` (`dispatch workspace <curWs>`) when `curWs` is already active early-returns in `CMonitor::changeWorkspace()` (`if (pWorkspace == m_activeWorkspace) return;`) without resetting `m_focusWindow`.
    *   **Why `OnDemand -> None` or unmapping over `Top`/`Overlay` `None` surfaces reopens it:** Focusing an `OnDemand` layer surface (`rawSurfaceFocus`) never clears `m_focusWindow` either. When an `OnDemand` surface unmaps (`CLayerSurface::onUnmap`) or transitions `OnDemand -> None` (`CLayerSurface::onCommit`), Hyprland calls `CInputManager::refocusLastWindow()`. If **any** `WlrKeyboardFocus.None` surface on `WlrLayer.Top` or `WlrLayer.Overlay` sits under the cursor (such as `matushell:bgwidgets` raised to `Top` in edit mode, `ShellWindow`'s `shellMask`, or an `Overlay` window that dropped `OnDemand -> None` while still mapped), `refocusLastWindow` hits `if (foundSurface && !foundSurface->m_hlSurface->keyboardFocusable())` and unconditionally calls `fullWindowFocus(m_focusWindow)` without checking `isVisibleNotCovered()`, reopening the closed special workspace.
    *   **Pattern (`MatusEditMode.qml`):**
        1. Keep `OnDemand` active until unmap on transient menus (`DesktopMenuWindow.qml`) instead of dropping `OnDemand -> None` mid-fade while still mapped fullscreen on `Overlay`.
        2. Track stale special-workspace focus on empty monitors (`activespecial` close with 0 regular toplevels, or `ToplevelManager.activeToplevel?.activated`) and clear `m_focusWindow` on entry by bouncing `curWs -> tempEmptyWs -> curWs` (`MatusLockService.allocateEmptyWorkspaces`) while pinning `WallpaperParallaxState.wsId` to `targetWorkspaceId` during `_focusBounceActive`. Switching to a different empty workspace triggers `CMonitor::changeWorkspace()` → `fullWindowFocus(nullptr)`, resetting `m_focusWindow`.


---

## 14. Hover Synthesis Poisoning the Pointer Velocity Tracker (Epoch-Seconds Timestamp)
*   **Problem:** A hover-enabled `MouseArea` becoming visible under a **stationary** cursor (no mouse move in flight) permanently kills flick/decel momentum for every `Flickable` in the entire process — drag tracking stays 1:1, mouse-wheel scrolling stays normal, but every release decelerates instantly. Survives reloads; only a full shell restart fixes it.
*   **Root Cause (Qt 6.11.2, verified from source + log capture):** `QQuickMouseArea::itemChange(ItemVisibleHasChanged)` (`src/quick/items/qquickmousearea.cpp`) synthesizes a hover delivery for a just-appeared MouseArea under the last cursor position. When the delivery agent's `hoveredLeafItemFound` flag is `false`, it calls `deliverHoverEvent(..., QDateTime::currentSecsSinceEpoch())` — **epoch seconds** where every other input path uses the compositor's **monotonic milliseconds**. That rogue timestamp flows through `QHoverEvent::setTimestamp` → `QMutableEventPoint::setTimestamp` (qtbase `qeventpoint.cpp`), which only updates the persistent per-device point's velocity when `t > pd->timestamp`. Epoch seconds (1.78e9) always exceed monotonic ms (~3.8e6 after an hour), so the stored timestamp is poisoned forever: every future real event fails the `t >` check, `QEventPoint::velocity()` freezes at ~0, and `QQuickFlickable::handleReleaseEvent` flicks with zero velocity in **every window of the process** (all windows share the same `QPointingDevice` persistent point). The wheel path is unaffected because it computes velocity from its own event timestamps, not the poisoned tracker — which is why only touch/drag-flick momentum dies.
*   **Trigger conditions (why it looks like a Bluetooth-detail bug):** The cursor must rest exactly where hover-enabled rows materialize *after* the last hover pass ended over something non-hoverable. Clicking a CC `ControlRow` expand chevron leaves the cursor there; the detail Loader then instantiates `BluetoothDeviceRow`s (hover-enabled `deviceMouseArea`s) directly under it. With Bluetooth off, the cookie view has no hoverable children — which is why the "BT off first, then on" order never triggers it. One hit is enough: the poison is idempotent afterwards.
*   **Evidence:** `QT_LOGGING_RULES="qt.pointer.velocity.debug=true"` capture — the last tracker update before death: `velocity QVector2D(0, 2.8e-07) ... over time 3806558 -> 1787719505` (monotonic ms → epoch seconds, right between the `[BtDetail] detail opened` and `[BT] Starting discovery` markers). Zero velocity updates for the remaining 1600+ event lines of the session.
*   **Rule:** Any surface where hover-enabled items can appear under a stationary cursor (popouts with expandable detail rows, toasts, dynamic lists) must carry a full-surface hover sink at its base layer, so every hover pass inside the surface leaves `hoveredLeafItemFound` true and the synthesis path is never taken.
*   **Pattern (BarPopout hover sink):** The click-consume `MouseArea` at the bottom of `animatedWrapper` — the lowest-z sibling covering the whole card — sets `hoverEnabled: true`. Hover recursion visits it last, so a pass ending anywhere over the popout (including over non-hoverable spots like the chevron) always finds a hoverable leaf, keeping the flag armed-true:
```qml
// Consume clicks inside the card; hover sink keeps the delivery agent's
// hoveredLeafItemFound true (see gotchas §14).
MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    onClicked: function (event) {
        contentHost.forceActiveFocus();
        event.accepted = true;
    }
}
```
*   **Sink inventory (whole-codebase audit):** the poison is per-window (each window has its own delivery agent), so *every* surface that can materialize hover-enabled `MouseArea`s under a stationary cursor needs a base sink — not just popouts. All surfaces carry one: `ShellWindow.qml` (z0 full-window: launcher rows recreate per keystroke, tray icons appear when apps start, bar/dock widgets materialize), `Notifications.qml` (toast delegate cards embed hover-enabled buttons), `MatusCenteredModal.qml` (click-consume MouseArea is hover-enabled; `MatusConfirmPopup` bodies re-instantiate on every open), `MatusFloatingWindow.qml` (Hub/Polkit page content), `WallpaperPickerView.qml` (`contentCard` base MouseArea), `WallpaperMediaCard.qml` (`thumbMouse`), `WallpaperWorkshopCard.qml` (pure hover sink protecting dynamic GridView delegate hover buttons), `LockscreenSurface.qml` (base click-refocus MouseArea), `BarPopout.qml` (the original fix), and `BackgroundWidgets.qml` (fullscreen bottom-layer canvas: the At a Glance widget's hover-enabled resize `MouseArea` enters the tree when the widget's `Loader` activates). Pure sinks set `acceptedButtons: NoButton` so they participate in hover delivery but never consume clicks. OSD needs none: its only MouseArea is not hover-enabled, and `HoverHandler` has no visibility-change synthesis path.
*   **Diagnostic technique:** `QT_LOGGING_RULES="qt.pointer.velocity.debug=true;qt.quick.flickable.debug=true"` (plus `MatusLogger.debug = true` for QML markers) reproduces and identifies this class of bug in one log read: a healthy tracker prints one line per move with monotonically increasing `over time A -> B`; the kill shot is a jump to a 10-digit value.
*   **Upstream status:** Unreported as of Aug 2026. The correct Qt fix is twofold: pass a proper monotonic-ms timestamp in `QQuickMouseArea::itemChange` (note: epoch *milliseconds* would still poison the monotonic tracker for ~58 years), and/or clamp/ignore out-of-domain timestamps in `QMutableEventPoint::setTimestamp`.


---

## 29. Stale `j/clients` Snapshot Latches Fullscreen Detection Across Shell Restarts
*   **Problem:** Fullscreen detection built on `HyprlandToplevel.lastIpcObject` (e.g. `MatusHyprlandState.isMonitorFullscreen`) reads a **snapshot** of `j/clients` that quickshell only fetches at init and on the `configreloaded` event. Quickshell's own `fullscreen` event handler refreshes *workspaces only* (`j/workspaces` — quickshell source `src/wayland/hyprland/ipc/connection.cpp`, `onEvent`), never toplevels. Consequence: a window fullscreened or maximized **before the shell instance starts** (restart outside the shell lifecycle, `qs` hot reload during dev) records `lastIpcObject.fullscreen >= 1` in the init snapshot; when the window later exits fullscreen, no event ever re-queries `j/clients`, so the stale `> 0` check keeps reporting fullscreen and the shell (bar auto-hide, `ShellWindow.fullscreenDisabled`, reservations) stays hidden **for the whole shell lifetime**. The bug is invisible in normal use because windows fullscreened *after* shell start are caught live by the foreign-toplevel protocol (`toplevel.wayland.fullscreen`), which is why only the pre-shell-fullscreen case latches. For years this could be "fixed" by toggling Game Mode: `disable()` triggers a Hyprland `reload` (now via `MatusDaemonService.hyprReload()` over `.socket.sock`) → Hyprland emits `configreloaded` → quickshell refetches `j/clients` → stale flag cleared. That was healing the snapshot, not the gamemode state.
*   **Rule:** Treat every `lastIpcObject` read as a point-in-time snapshot and route the events that mutate its fields to `Hyprland.refreshToplevels()`. Never assume quickshell's built-in event handling keeps toplevel IPC state fresh — it deliberately doesn't for `fullscreen`.
*   **Pattern (`MatusHyprlandState.qml`)** — two-source detection: the OR of the live protocol state (instant, in-lifecycle) with the IPC snapshot (correct at init, must be kept fresh); caelestia does the same refresh in its `Hypr.qml` event router (`fullscreen`, `pin`, `changefloatingmode`, `minimize`, window/group events → `refreshToplevels()`). Use a `switch` statement rather than an inline array `.includes(...)` to avoid per-event allocations:
```qml
Connections {
    function onRawEvent(event) {
        switch (event.name) {
        case "activespecial":
        case "activespecialv2":
            specialWsRefresh.schedule();
            break;
        case "fullscreen":
        case "fullscreenstate":
        case "minimize":
        case "changefloatingmode":
        case "pin":
        case "openwindow":
        case "closewindow":
        case "movewindow":
            toplevelsRefresh.schedule();
            break;
        }
    }
    target: Hyprland
}
MatusDebounce {
    id: toplevelsRefresh
    interval: 150
    onTriggered: Hyprland.refreshToplevels()
}
```
*   **Note on `fullscreen` JSON values:** `j/clients` encodes `fullscreen` as `0` = off, `1` = maximized, `2` = real fullscreen. Matushell checks `fs === true || fs === 2` so maximized windows (`mode 1`) do not hide shell surfaces and only true fullscreen hides them; both the live Wayland protocol (`toplevel.wayland.fullscreen`) and the IPC snapshot are combined with logical OR.


---

## 32. Window `mask: Region` Never Tracks `transform: Translate` (Revealed Surfaces Stay Unclickable)
*   **Problem:** Items consumed by a `PanelWindow`'s `mask: Region` (e.g. `ShellMask.qml` hitbox unions) that animate their reveal/hide offset via `transform: Translate` produce a **stale input region**. Symptom pattern: a surface visually reveals (fullscreen exit, auto-hide re-reveal, island re-reveal on an empty workspace) but is completely unclickable, and only recovers when an *unrelated* mask region flips (launcher open/close, dock reveal toggle, workspace switch) — each of those rebuilds the whole union from scratch. Hit in `BarSectionHitbox` (float/transparent bar modes only — connected mode uses `contentArea`, which has no transform), `BarDynamicIslandHitbox`, and `DrawersContent.drawerViewport` (float dock).
*   **Root Cause (quickshell `src/core/region.cpp`):** `PendingRegion::setItem` connects change tracking to exactly four item signals — `xChanged`/`yChanged`/`widthChanged`/`heightChanged`. `build()` maps through `mapToScene` (so transforms are *honored* at snapshot time), but a `Translate`/scale/rotation change — or any ancestor movement — emits none of those signals, so the region is never rebuilt. When the region's ShellMask gate flips `null → item` on the same frame the reveal animation starts (region is gated off while hidden, reveal starts from `revealProgress: 0`), the snapshot is taken at the fully-hidden offset: off-screen, so the input region covers nothing inside the window (if the union is truly empty, `Qt::WindowTransparentForInput` additionally latches) until some other region changes. With the dock disabled in config nothing else ever flips, which is why every variant of this bug reported as "only happens when dock is off".
*   **Rule:** Any item fed into a window `mask: Region` must move via its own `x`/`y` (tracked) — never via `transform: Translate` or parent movement. Bake animated reveal offsets into the `x`/`y` bindings directly (e.g. `x: hitboxRect.x + offsetDelta.x`). Per-frame region rebuilds during the reveal animation are cheap (QRegion rect unions, polish-scheduled). Keep transforms on purely *visual* siblings (e.g. the `DynamicIsland` visual itself) — they are not mask consumers.
*   **Diagnostic signature:** "revealed but unclickable" + "healed by opening the launcher / switching workspace / enabling the dock" = stale mask snapshot; grep the hitbox chain feeding `ShellMask` for `transform:`.

