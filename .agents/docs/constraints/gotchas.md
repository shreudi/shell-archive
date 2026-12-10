# Quickshell & Wayland Gotchas

<!--
Agent Navigation Card:
- Domain: Quickshell, Wayland, and Qt Quick Gotchas, Failure Modes, and Battle-Tested Workarounds
- Categorized Topics: Wayland Layer Shell, Seat Grabs & Idle, Qt Scene Graph & FBOs, Input Regions & Masks, Hot-Reload & JSON
- Key Symbols: `IdleMonitor`, `WlSessionLock`, `Region`, `JsonAdapter`, `MultiEffect`, `LazyLoader`
- Related Docs: .agents/docs/constraints/performance.md, .agents/docs/architecture/unified-shell.md, .agents/docs/ui/advanced-masking.md
- Relevant Skills: code-review, frontend-design, backend-dev
-->

This document captures critical architectural quirks, race conditions, and silent failures within Quickshell and Wayland APIs, along with proven workarounds.

## Top Rules (Always-Check)

| Area | Non-Negotiable Rule | Section |
|---|---|---|
| **Wayland Surfaces & Masks** | Never resize a `PanelWindow` during animation; never drive `mask: Region` items with `transform: Translate` (use `x`/`y` bindings); use `exclusionMode: ExclusionMode.Ignore` for centered fullscreen overlays. | [§4](#4-input-click-through-masking-region), [§9](#9-centered-overlays-vs-exclusive-zones-exclusionmodeignore), [§32](#32-window-mask-region-never-tracks-transform-translate-revealed-surfaces-stay-unclickable) |
| **Idle & Focus** | Never mutate `IdleMonitor.timeout` live (soft-reboot via `Loader`); split screen-off vs wake `IdleMonitor`s; anchor regular workspace (`ws.activate()`) 50ms before unmapping floating windows. | [§1](#1-idlemonitor-runtime-timeout-changes), [§2](#2-idlemonitor-session-locks-the-seat-grab-reset), [§12](#12-special-workspace-reopens-after-overlay-close-hyprland-focus-restoration) |
| **Pointer & Hover** | Never overlap high-z `HoverHandler`s over lower-z `MouseArea`s; place a full-surface `hoverEnabled: true` sink at the base of any surface that materializes hoverable items under a stationary cursor. | [§10](#10-hoverhandler-shadowing-mousearea-hover-at-high-z-order), [§14](#14-hover-synthesis-poisoning-the-pointer-velocity-tracker-epoch-seconds-timestamp) |
| **Scene Graph & FBOs** | Keep shapes opaque (`1.0` alpha) and fade only the parent container; never put `MultiEffect` outside rotating/scaling items; keep interactive children out of root shadow FBOs; prefer `ClippingRectangle` over `MultiEffect` masks. | [§7](#7-anti-aliasing-destruction-hyprland-blur--multieffect), [§19](#19-multieffect-snapshots-the-source-in-local-coordinates-rotation-ghosting), [§23](#23-interactive-ui-trapped-in-root-fbo-shadow-layers-whole-surface-rerenders-on-keystroketick), [§25](#25-multieffect-mask-fbo-churn-during-resizing--carousel-animations) |
| **Layout & Anchors** | Never toggle opposing anchors with `undefined` (use `y`/`x` math); never bind `implicitWidth`/`implicitHeight` on a `RowLayout`/`ColumnLayout` root; never size a `Loader` to `item.width` when the child sizes itself. | [§6](#6-list-delegate-binding-loops), [§21](#21-layouts-overwrite-explicit-implicitwidthimplicitheight-bindings), [§27](#27-opposing-anchor-flipping-with-undefined-causes-fullscreen-item-stretching--anchor-loops), [§31](#31-loader-size-deadlocks--0-width-collapses-on-content-driven-sizing) |
| **Models & Views** | Use `ScriptModel` (`objectProp` or `ObjectComparison.Identity`) instead of reassigning JS arrays; never attach `add`/`remove`/`displaced` transitions to a `FolderListModel` with dynamic `nameFilters`. | [§5](#5-list-recreation-stutter-scriptmodel), [§30](#30-folderlistmodel-filter-changes-are-remove-all--insert-all--never-combine-with-item-transitions) |
| **Loaders & Lifecycles** | Guard `activePopups` and `retain()`/`release()` idempotently; add `Component.onCompleted` safety nets for warm loaders; never poll `LazyLoader.item` mid-incubation. | [§11](#11-activepopups-leak-on-pending-bar-reveals--mid-close-reversal), [§13](#13-lazyloader-force-completing-item-getter), [§24](#24-double-retain-leaks-high-frequency-service-timers-across-initial-tab-open), [§26](#26-warm-loaders-construct-while-already-open--change-handlers-miss-the-initial-state) |
| **Persistence & Timers** | Buffer pre-load writes on async `FileView`s; debounce `JsonAdapter` reloads; cap `Timer.interval` (~60s) and compare `Date.now()` for wall-clock deadlines; materialize `image://qsimage` URLs during ingest. | [§3](#3-fileview--jsonadapter-hot-reload-corruption), [§16](#16-async-fileview-load-vs-early-event-writers-empty-base-overwrite), [§22](#22-qt-timers-are-monotonic--long-one-shots-miss-wall-clock-deadlines-across-suspend), [§28](#28-imageqsimage-notification-urls-die-with-the-notification-object) |
| **Go Daemon** | Never `.Close()` `dbus.SystemBus()` (use `dbus.ConnectSystemBus()`); release `s.mu.Unlock()` before `broadcast()` or blocking I/O; dispatch slow IPC handlers via `s.srv.Go(...)`. | [§33](#33-go-daemon-shared-dbussystembus-singleton-mutex-held-broadcasts--blocking-handleclient) |

---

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

## 3. `FileView` + `JsonAdapter` Hot-Reload Corruption
*   **Problem:** Editors (like VS Code or vim) save files using temp-swap files. If a `FileView` watches the config file with `watchChanges: true`, it attempts to parse the JSON the exact millisecond it is modified—often catching it half-written. This causes a `JSON Parse Error`, which silently wipes the `JsonAdapter` in memory, resetting all configurations back to defaults.
*   **Rule:** Never reload file adapters instantly on file change.
*   **Pattern:** Implement a dual-timer buffer (100ms delay for external saves, 500ms reload block for internal UI saves) to isolate write/read events.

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

## 5. List Recreation Stutter (`ScriptModel`)
*   **Problem:** Assigning a JavaScript array to a QML view model forces QML to recreate the entire delegate list on every update. This breaks enter/exit animations and causes visual stutter.
*   **Rule:** Use Quickshell's built-in `ScriptModel` for lists that update incrementally.
*   **Pattern:** Specify `objectProp` to track object identity (e.g., `notifId`) so the list calculates minimal updates:
```qml
ListView {
    model: ScriptModel {
        objectProp: "notifId"
        values: MatusNotificationService.popups
    }
}
```
*   **Note (QObject lists):** For lists of QObject wrappers (e.g. `BluetoothDevice`), use `comparisonMode: ObjectComparison.Identity` instead of `objectProp`/`Structure` mode — structural comparison walks every exposed property, so a `name`/`connected` flip registers as remove+insert and recreates delegates. Identity mode diffs by QObject pointer: delegates are reused, moved, or updated in place. See `MatusBluetoothService.pairedDevicesModel`.
*   **Note (change + move combos):** The diff (`scriptmodel.cpp updateValuesUnique`) silently drops a value update that lands together with a row move — the move branch relocates the *stale* object, and `dataChanged` only fires for objects whose index is unchanged in the diff walk. A `map`+`sort` toggle (flip a flag + float to top in one reassignment) therefore shows stale delegate state, position-dependently. Split it into two reassignments: first the new object at its *original* index (aligned → `dataChanged`), then a reordered copy of the same references (pure move → glide transitions still work). See `MatusNotesService.togglePin`.

---

## 6. List Delegate Binding Loops
*   **Problem:** Binding the `height` of a list delegate (`NotificationCard`) to the height of its child `ColumnLayout` triggers QML layout engine recursion warnings (`Binding loop detected for property "height"`).
*   **Rule:** Never use `ColumnLayout` as the root element inside resizing delegates.
*   **Pattern:** Use a standard QML `Column` and position elements using explicit `x` offsets rather than `Layout.margins`.

---

## 7. Anti-Aliasing Destruction (Hyprland Blur & MultiEffect)
*   **Problem:** If you apply transparency directly to the color of shapes (e.g. `Theming.withAlpha(color, 0.8)`) and then use them in a `MultiEffect` mask or blur them with Hyprland, the edges will appear heavily pixelated and jagged.
*   **Cause 1 (MultiEffect):** When shapes have an anti-aliased edge, their alpha smoothly gradients to 0. `MultiEffect` requires `maskThresholdMin: 0.5` to cut silhouettes. If the shape is already semi-transparent (e.g. max alpha 0.8), the 0.5 threshold slices off the smooth anti-aliasing gradient, destroying the curve.
*   **Cause 2 (Hyprland Blur):** Hyprland's `ignore_alpha` layer rule acts as a hard cutoff. If set to `ignore_alpha = 0.2`, it stops blurring the moment an anti-aliased pixel falls below 20% opacity, leaving a sharp, unblurred "cliff" visible behind the edge.
*   **Rule:** Never apply `Theming.withAlpha` to shapes participating in a `MultiEffect` mask. 
*   **Pattern:** 
    1. Draw all shapes **fully opaque** (so their anti-aliased edges reach 1.0 alpha).
    2. Apply the user fade to the **container that owns the mask/layer**, never to the individual shapes. `ShaderEffectSource` reads local opacity (meaning it captures the 1.0 opaque shapes), allowing `MultiEffect` to cut a perfect mask, and then Qt fades the final result. The chrome fade is applied ONCE at the shared `shellBackground` layer (`Theming.shellSurfaceOpacity`, which resolves to `1` in OLED mode) — never per chrome container: the deliberate 1–2px connect bleeds between frame/bar/drawer/popout/dock-preview would double-blend into dark 1px junction seams. Surfaces painted outside that layer consume the color-alpha form of the same gate (`Theming.shellSurface`) instead of hand-rolling color × opacity.
    3. Dynamically set Hyprland's `ignore_alpha` rule to exactly match `baseTransparency` so the compositor skips blurring the thin anti-aliased edge altogether.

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

## 11. `activePopups` Leak on Pending Bar Reveals & Mid-Close Reversal
*   **Problem:** When opening a popout while the bar is auto-hidden, the popout parks in `isPendingBarReveal` and increments `MatusOverlays.activePopups++` to force the bar to reveal. If `performOpen()` subsequently runs and blindly increments `activePopups++` again, or if a rapid `open → close → open` toggle occurs during the close animation window, `activePopups` increments to 2 but decrements only once on close. Because `activePopups` remains 1, the bar stays permanently revealed and the fullscreen click mask remains dropped.
*   **Rule:** Any panel managing `activePopups` must use an idempotent local registration boolean guard so that multiple calls to `open()`, `performOpen()`, or pending reveal transitions increment at most once, and close/destruction paths decrement at most once.
*   **Pattern (`BarPopout.qml`):**
```qml
property bool popupRegistered: false

function registerPopup() {
    if (!popupRegistered) {
        popupRegistered = true;
        MatusOverlays.activePopups++;
    }
}

function unregisterPopup() {
    if (popupRegistered) {
        popupRegistered = false;
        MatusOverlays.activePopups = Math.max(0, MatusOverlays.activePopups - 1);
    }
}

Component.onDestruction: unregisterPopup()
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

## 13. `LazyLoader` Force-Completing `item` Getter
*   **Problem:** Quickshell's `LazyLoader` (unlike QtQuick's `Loader`) has no `loaded` signal — the completion hooks are `itemChanged`/`activeChanged`. Worse, its `item` getter **force-completes asynchronous incubation synchronously** when read mid-load (`LazyLoader::item()` calls `setActive(true)` → `forceCompletion`, `src/core/lazyloader.cpp`): touching `loader.item` from a binding or signal handler during incubation blocks the frame for the remainder of a potentially expensive component creation (Control Center is the known slow case), causing a visible hitch.
*   **Rule:** Don't build a pending-toggle queue for `LazyLoader`-hosted panels — reading `item` cannot observe a "still loading" state, because the read itself self-completes the load. The only window where `item` is genuinely `null` is before the config-reload pass finishes (incubation is gated on `reloadComplete`), i.e. the first milliseconds of boot.
*   **Pattern:** A plain guard is sufficient (`ShellOverlays.qml`):
```qml
function onToggleControlCenter() {
    if (controlCenterLoader.item)
        controlCenterLoader.item.toggle();
}
```
*   **Note:** Plain QtQuick `Loader` does *not* force-complete on `item` access — that is why panels like ControlCenter, SystemTray, and Hub use native async `Loader` with pending method/args dispatch in `MatusOverlays.requestOverlay` without hitching incubation.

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

## 18. `Variants` Delegates: Never Redeclare `required property modelData` Inside the Component File
*   **Problem:** A `Variants` delegate whose root component *also* declares `required property var modelData` in its own file fails creation with `Required property modelData was not initialized` followed by `failed to create variant` — even though `Variants` passes `modelData` in `createWithInitialProperties` (verified in `src/core/variants.cpp`: the initial-property map is `{modelData: variant}`). Quickshell reports the failure as a bare qWarning at boot; the affected per-screen surface silently never exists (hit in the ScreenSnip overlay, since refactored into `quickshell/Modules/AreaPicker/Common/AreaPickerOverlay.qml` — no overlay mapped, no shortcut feedback).
*   **Root Cause:** `modelData` must be declared exactly once. The outer delegate instance (in the host file, e.g. `ShellWindow { required property var modelData ... }`) is the declaration site; redeclaring it in the component's own root is a duplicate property, and Qt reports it as an unsatisfied required property instead of the real error.
*   **Rule:** For per-screen/`Quickshell.screens` modules, declare `required property var modelData` ONLY in the host file's delegate. The component file binds nothing to it directly — the host passes what the component needs (`screen: modelData`, `host: root`) as ordinary bindings.
*   **Related (Repeater delegate whose root is an inline component):** the same duplicate-declaration trap fires when the delegate root itself declares a `required property` (e.g. an inline `component NavPill: Item { required property int subIdx ... }` used as `delegate: NavPill { ... }`). Redeclaring that property in the delegate instance (`readonly property int subIdx: ...`) leaves the required property uninitialized → "Required property subIdx was not initialized" + "Cannot create delegate" for every item. Bind it instead of redeclaring: `subIdx: group.startIdx + index`. Hit in `HubChapterSidebar.qml` `ChapterNavPill`.
*   **Pattern (`ScreenSnip.qml`):**
```qml
Variants {
    model: Quickshell.screens
    AreaPickerOverlay {
        required property var modelData  // the ONLY declaration
        screen: modelData
        host: root
        freezeFrame: true
    }
}
```
*   **Related (snipper freeze-frame):** the two-phase open still guarantees the dim/pill never bake into the capture, but the mechanism changed: the displayed backdrop is a **single-shot `ScreencopyView { live: false }`** that delivers its first frame while the surface maps drawing nothing — showing content on `hasContent` therefore cannot race our own pixels into the shot (a *live* view, still rejected, would). The `grim -t ppm` Process remains, captured in the same pre-content window, but the ppm is now only the capture-chain crop source (`magick` reads the file) — it is never decoded as an `Image`, which removes the old sync-decode fullscreen upload from the frame budget. Both sources must complete (`screencopyReady && cropCaptureDone`) before input arms, so a commit can never read a half-written ppm.
*   **Related (session-close resets must cover coordinates, not just flags):** the snip overlay originally reset `dragging`/`hoveredWindow` on session close but left `pressX/pressY/curX/curY` untouched. The next open then re-armed the previous session's selection rect the instant the dim faded in — a stale cutout "left over" from the last snip. Rule: when a session-scoped surface closes, reset **every** transient input field its derived bindings read (drag origins/current points included), because bindings like the selection cutout recompute from them the moment the surface reappears. Alternative structural fix: host the surface in a `Loader`/`LazyLoader` so state dies with the instance (caelestia's areapicker does this) — heavier, but immune by construction.
*   **Related (capture-on-freeze via daemon holds):** a confirm-time screencopy is a **re-capture**, not the freeze the user selected on — it drifts from moving content and races the overlay teardown (the `matushell:snip` surface can still be mapped mid-unmap and bake the dim/border into the "clean" shot). Rule: `snip_arm` holds every output's raw frame while a picker is open; confirms send `"frozen": true` **before** closing the overlays so the daemon crops/samples the held frame (`frameFor`), and `snip_done`/`color_picked` disarm what's left. A 30s TTL is the backstop for a missed disarm. `snip_fullscreen` (FullscreenNow) must stay unfrozen — its semantics are capture *now*.
*   **Related (never disarm on a cross-tool switch where the other tool re-arms):** both pickers' `Connections` handlers fire on the same `MatusOverlays` signal and inter-file handler order is undefined — if the old tool's `snip_disarm` lands after the new tool's `snip_arm`, the new session's freeze frames are wiped and confirms silently fall back to fresh captures. Rule: the snip↔color switch paths only `closeInstant()`; the arming tool's `storeHold` overwrite releases the previous holds. Disarm belongs on paths where nothing re-arms: cancel fade, record switch, idle/sleep/lock/screen-off, and post-`snip_done`.

---

## 19. `MultiEffect` Snapshots the Source in Local Coordinates (Rotation Ghosting)
*   **Problem:** In the cookie clock, the drop-shadow `MultiEffect` sat outside the rotating container (`source: cookieContainer`) with `RotationAnimation` on the container. Enabling constant rotation rendered a second, static cookie "in the back" while the live shape rotated on top — a ghost/desync instead of one rotating shape.
*   **Cause:** `MultiEffect` wraps its source in an internal `QQuickShaderEffectSource` (see `qgfxsourceproxy.cpp`; `hideSource` is never set, so the real item still draws on top of the effect copy). The texture is grabbed in the source item's **own local coordinates** — the item's own `rotation`/`scale` are transforms applied when the quad is drawn, never baked into the texture. An effect declared outside the rotating subtree therefore keeps drawing an unrotated snapshot while the live item moves.
*   **Rule:** Any `MultiEffect`/`ShaderEffectSource` shadowing (or texturing) a transforming item must live in the same transformed space — put the effect inside the rotating/scaling container and point `source` at the inner shape. The shadow then rotates with the item (its blur offset swings around too; accepted, matches end4's DropShadow-in-rotating-container). If a screen-fixed light direction is ever needed, the only correct route is re-grabbing per frame (expensive) — don't.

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

## 21. Layouts Overwrite Explicit `implicitWidth`/`implicitHeight` Bindings
*   **Problem:** Declaring `implicitWidth: <expr>` directly on a `RowLayout`/`ColumnLayout` root (e.g. `ClockProgress`) is silently ignored — the layout recomputes its implicit size from its children and overwrites the binding. If the children declare no width (`Rectangle` defaults to 0), the whole column collapses to zero and the hosting popout sizes around only the siblings.
*   **Rule:** Never rely on an explicit `implicitWidth`/`implicitHeight` binding on a `Layout` type. Declare the footprint through the children instead.
*   **Pattern:** Put the intended width in a `readonly property int columnWidth` and give every top-level child `Layout.preferredWidth: root.columnWidth`. The layout's computed implicit size then derives from the children and propagates to parents reading `.implicitWidth` (e.g. `DashboardContent` sizing the popout). Plain `Item`/`Rectangle` roots (e.g. `ClockTools`) are unaffected — explicit `implicit*` bindings are safe there.
*   **Related — `Layout.fillWidth` + zero implicit width collapses to zero:** Stretch space is weighted by the item's preferred (implicit) width, so a `fillWidth` child whose type has no natural `implicitWidth` (`ListView`, `Item`, plain `Text`-free views) receives **zero** of the extra space and renders 0px wide at the row's end. Found by rendering a minimal harness offscreen (`qml6 -platform offscreen` + `grabToImage`) after the MediaPlayer popout's inline `LyricsView` came out invisible. **Fix:** give the child an explicit `Layout.preferredWidth` (any sane baseline — `fillWidth` still stretches it to the real remaining space); height via `implicitHeight` is fine because the layout reads it for the cross axis. Anchor/embed sizes (`anchors.fill`) are unaffected.

---

## 22. Qt Timers Are Monotonic — Long One-Shots Miss Wall-Clock Deadlines Across Suspend
*   **Problem:** Scheduling a QML `Timer` with `interval = target - Date.now()` (hours or days out) silently misfires after system suspend. Qt timers run on the monotonic clock, which freezes while suspended, while the target timestamp came from the wall clock — an alarm set for 07:00 on a laptop suspended overnight rings hours after resume (found in `MatusAlarmService`).
*   **Rule:** Never trust a long `Timer.interval` to hit a wall-clock deadline. Cap the interval (~60s) and re-check `Date.now()` on every expiry, re-arming until the deadline actually passes.
*   **Pattern:** `MatusAlarmService.scheduleNext()` + `fireTimer.onTriggered`. Countdown-style services (Timer/Stopwatch/Pomodoro) are immune: they recompute from `Date.now()` on every short tick, so they jump to the true remaining/elapsed time after resume.

---

## 23. Interactive UI Trapped in Root FBO Shadow Layers (Whole-Surface Rerenders on Keystroke/Tick)
*   **Problem:** Placing `layer.enabled: true` with a `MultiEffect` shadow on a root card container (`mainCard`) that encloses dynamic child components (live clocks, password dots, avatar, power buttons) causes severe CPU/GPU stalls. Every keystroke, mouse hover, or clock tick marks the child dirty, forcing Qt to re-render the entire window-sized offscreen FBO texture and re-blur the drop shadow.
*   **Rule:** Decouple drop shadows into a sibling background rectangle behind the interactive content.
*   **Pattern (`LockscreenSurface.qml`):**
```qml
// Outer card: inert background + shadow layer ONLY
Rectangle {
    id: mainCard
    anchors.fill: parent
    radius: Theming.radiusLockCard
    color: Theming.withAlpha(Theming.surface, MatusConfig.lockscreen.elementTransparency)
    layer.enabled: MatusConfig.appearance.shadowsEnabled
    layer.effect: MultiEffect { shadowEnabled: true; shadowBlur: 0.5 }
}

// Inner card: active interactive content (NO layers)
Rectangle {
    id: subCard
    anchors.fill: parent
    anchors.margins: root.subCardMargin
    // Live clock, avatar, password field, power buttons live here
}
```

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

## 25. MultiEffect Mask FBO Churn During Resizing / Carousel Animations
*   **Problem:** Continuous resizing (e.g. wallpaper carousel width animations in `WallpaperView` or `WallpaperPicker`) while holding active `MultiEffect` mask pairs forces Qt Scene Graph to reallocate GPU offscreen framebuffer textures every single frame across visible delegates, causing visible micro-stutters during scrolling.
*   **Rule:** Replace `MultiEffect` rounded mask pairs with `Quickshell.Widgets.ClippingRectangle` or `MatusMaskedImage`. `ClippingRectangle` grabs children through a single internal `ShaderEffectSource` FBO (~half the mask-pair cost, no mask-threshold pass) — but still reallocates when resized, so keep the same static-size-content discipline.


---

## 26. Warm Loaders Construct While Already Open — Change Handlers Miss the Initial State
*   **Problem:** A warm native `Loader` can finish incubating its content *after* the host panel's `isOpen` already flipped true. A `revealActive: isOpen` binding then evaluates `true` at construction, so `onRevealActiveChanged` **never fires** and initial-state setup is silently skipped (`MatusWaveSlider._revealFactor` stayed 0 → wave progress pinned at zero until an open/close cycle happened to fire the handler).
*   **Rule:** Any behavior gated on a property *change* that can be `true` at construction needs a `Component.onCompleted: if (prop) samePath()` safety net. Factor the open-time logic into a function and call it from both handlers. Existing nets: `MediaPlayerContent` entrance (`Qt.callLater(startEntrance)`), `MatusWaveSlider.startReveal()`. The inverse trap (both handlers firing on a real change + completion) is §24 — guard idempotently.

---

## 27. Opposing Anchor Flipping with `undefined` Causes Fullscreen Item Stretching & Anchor Loops
*   **Problem:** Dynamically flipping an item's vertical anchoring between top and bottom using ternary bindings with `undefined` (e.g. `anchors.top: isTop ? parent.top : undefined; anchors.bottom: !isTop ? parent.bottom : undefined`) causes Qt Quick's `QQuickAnchors` engine to evaluate the incoming anchor before clearing the outgoing anchor during the property update pass. When both `anchors.top` and `anchors.bottom` are attached simultaneously, Qt Quick overrides the explicit `height` and stretches the item across the full parent height (e.g. 1080px). If children inside that item use `anchors.verticalCenter: parent.verticalCenter` (e.g. status bar sections in `contentArea`), they snap to the vertical center of the screen (`y = 540`). In drawer/dock background silhouettes (`drawerVisuals`, `drawerViewport`), this stretches the visual card across the entire monitor and breaks coordinate clipping. Furthermore, opposing ternary anchor chains between siblings (e.g. search field, list view, and hint row in `LauncherContent`) trigger circular dependency cycles that permanently break the anchor solver.
*   **Rule:** Never toggle opposing anchors (`top` vs `bottom`, or `left` vs `right`) on the same `Item` using ternary `undefined` expressions when the item has an explicit/fixed dimension. Use deterministic, arithmetic `y` (or `x`) property bindings instead.
*   **Pattern:**
```qml
// BAD (Stretches item to parent height during runtime isBottom toggle):
Item {
    id: contentArea
    height: Theming.barHeight
    anchors.top: !root.isBottom ? parent.top : undefined
    anchors.bottom: root.isBottom ? parent.bottom : undefined
    anchors.topMargin: !root.isBottom ? root.topPad : 0
    anchors.bottomMargin: root.isBottom ? root.bottomPad : 0
}

// GOOD (Deterministic coordinate calculation, immune to anchor evaluation race):
Item {
    id: contentArea
    height: Theming.barHeight
    y: !root.isBottom ? root.topPad : (parent.height - height - root.bottomPad)
    anchors.horizontalCenter: parent.horizontalCenter
}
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

## 30. `FolderListModel` Filter Changes Are Remove-All + Insert-All — Never Combine With Item Transitions
*   **Problem:** `Qt.labs.folderlistmodel` `nameFilters` changes do NOT reset the model. They set `UpdateType::Contents` in `FileInfoThread`, so the async result lands in `QQuickFolderListModelPrivate::_q_directoryUpdated`, which applies any size change as `beginRemoveRows(0, all)` followed by `beginInsertRows(0, all)`. A view bound to that model fires its `remove`/`add` transitions for **every delegate on every filter switch**. Rapid switching (e.g. the wallpaper category split button: sorted → all → other sort) interrupts transitions mid-flight; Qt does not restore transition-modified properties (`opacity`, `scale` animating to 0) on `reuseItems`-pooled delegates, leaving flickering/blank cells — and fading delegates remain clickable while still holding the previous filter's `fileUrl`, so a click applies the wrong wallpaper. Only the genuinely-empty result takes the clean `beginResetModel` path (`directoryChanged`).
*   **Rule:** Never put `add:`/`remove:`/`displaced:` transitions on a `ListView`/`GridView` whose model is a `FolderListModel` with dynamic `nameFilters` (or any model that churns via remove-all/insert-all). Treat `count`/`status` as stale for 1–N frames after a filter change — the fetch runs on `FileInfoThread` and lands via a queued cross-thread signal, so anything reading `count` synchronously after assigning `nameFilters` sees the previous filter's data.
*   **Safe swap animation:** animate the container, never delegates — one restart-safe fade on the view (`SequentialAnimation`: quick `FastEffects` leg out, single long `DefaultEffects` leg back in, `restart()` on the filter driver). Worst case under rapid switching is a quicker fade; no per-delegate property is ever written, so pooled reuse stays clean. **Not yet implemented:** `WallpaperLocalView.qml` (`localGrid`) currently hard-cuts on filter/sort switches (transitions removed, no container fade yet); when adding it, name it `gridFade` and `restart()` it from every filter driver (category button, sort button, search debounce).
*   **Reference:** `WallpaperLocalView.qml` (`localGrid` using `WallpaperGrid.qml`, transitions removed — `displaced` could never even fire under all-removed/all-inserted churn); confirmed against Qt 6.12 `qtdeclarative/src/labs/folderlistmodel/{fileinfothread,qquickfolderlistmodel}.cpp`.

---

## 31. Loader Size Deadlocks & 0-Width Collapses on Content-Driven Sizing
*   **Problem:** When a `Loader` declares explicit size bindings tracking its loaded item (e.g. `width: item ? item.width : 0`) or the loaded item specifies `anchors.horizontalCenter: parent.horizontalCenter` where the parent's width depends on the item, Qt Quick creates a circular geometry constraint cycle. The Loader's width initializes to 0 before the item loads and locks the loaded item's width at 0. Furthermore, sibling background renderers (such as `IslandConnectedBackground.qml` or `ShellBackgrounds.qml`'s frame cutout) binding strictly to `item.width` receive 0 during initial Loader incubation, mode switches, or unmount. For the shared SDF field, that can collapse a fed background shape and expose the wallpaper underneath. `MatusConcavedRect` is static Hub chrome only and is not used by these shell background renderers.
*   **Rule:** 
    1. Never set explicit `width` or `height` bindings on a `Loader` when its loaded item owns its dimensions — let Qt Quick automatically size the Loader to the loaded item's footprint.
    2. Never anchor a loaded child item to `parent.horizontalCenter` when the parent is an auto-sizing `Loader`. Center the `Loader` itself in the outer host layout.
    3. Sibling background renderers and frame cutouts must bind with a fallback to the declarative target dimension: `item ? (item.width > 0 ? item.width : item.currentWidth) : 0`. This guarantees the background immediately renders with its resting base width (`180 * Theming.paddingMultiplier`) on frame 0 before the loaded view tree completes measurement, while still tracking live animated morphs.
    4. Gate spatial morph Behaviors (`Behavior on width`, `Behavior on height`) on dynamically loaded root items with `enabled: MatusOverlays.shellReady` so the item initializes at its rest size on boot instead of animating up from 0.

---

## 32. Window `mask: Region` Never Tracks `transform: Translate` (Revealed Surfaces Stay Unclickable)
*   **Problem:** Items consumed by a `PanelWindow`'s `mask: Region` (e.g. `ShellMask.qml` hitbox unions) that animate their reveal/hide offset via `transform: Translate` produce a **stale input region**. Symptom pattern: a surface visually reveals (fullscreen exit, auto-hide re-reveal, island re-reveal on an empty workspace) but is completely unclickable, and only recovers when an *unrelated* mask region flips (launcher open/close, dock reveal toggle, workspace switch) — each of those rebuilds the whole union from scratch. Hit in `BarSectionHitbox` (float/transparent bar modes only — connected mode uses `contentArea`, which has no transform), `BarDynamicIslandHitbox`, and `DrawersContent.drawerViewport` (float dock).
*   **Root Cause (quickshell `src/core/region.cpp`):** `PendingRegion::setItem` connects change tracking to exactly four item signals — `xChanged`/`yChanged`/`widthChanged`/`heightChanged`. `build()` maps through `mapToScene` (so transforms are *honored* at snapshot time), but a `Translate`/scale/rotation change — or any ancestor movement — emits none of those signals, so the region is never rebuilt. When the region's ShellMask gate flips `null → item` on the same frame the reveal animation starts (region is gated off while hidden, reveal starts from `revealProgress: 0`), the snapshot is taken at the fully-hidden offset: off-screen, so the input region covers nothing inside the window (if the union is truly empty, `Qt::WindowTransparentForInput` additionally latches) until some other region changes. With the dock disabled in config nothing else ever flips, which is why every variant of this bug reported as "only happens when dock is off".
*   **Rule:** Any item fed into a window `mask: Region` must move via its own `x`/`y` (tracked) — never via `transform: Translate` or parent movement. Bake animated reveal offsets into the `x`/`y` bindings directly (e.g. `x: hitboxRect.x + offsetDelta.x`). Per-frame region rebuilds during the reveal animation are cheap (QRegion rect unions, polish-scheduled). Keep transforms on purely *visual* siblings (e.g. the `DynamicIsland` visual itself) — they are not mask consumers.
*   **Diagnostic signature:** "revealed but unclickable" + "healed by opening the launcher / switching workspace / enabling the dock" = stale mask snapshot; grep the hitbox chain feeding `ShellMask` for `transform:`.

---

## 33. Go Daemon: Shared `dbus.SystemBus()` Singleton, Mutex-Held Broadcasts & Blocking `handleClient`
*   **Problem 1 (Shared D-Bus singleton):** `godbus/dbus`'s `dbus.SystemBus()` returns a process-global singleton shared across all daemon subsystems. Calling `.Close()` on it during one subsystem's shutdown (`display`, `power`) tears down the bus for every other subsystem.
    *   **Rule:** Always open a private connection via `dbus.ConnectSystemBus()` (or `dbus.ConnectSessionBus()` for `mpris`, kept persistent and reconnected on error) when a subsystem manages its own lifecycle and calls `.Close()`.
*   **Problem 2 (Mutex-held `broadcast()` deadlock):** Calling `s.broadcast()` while holding `s.mu.Lock()` deadlocks if `s.Data()` acquires `s.mu.RLock()` (hit in `nightlight`'s 5th-crash handler).
    *   **Rule:** Always release `s.mu.Unlock()` before calling `s.broadcast()`, `exec.Command`, or any blocking I/O.
*   **Problem 3 (Blocking `server.handleClient`):** Running slow RPCs (`record_stop`, `skwd` walld calls, `power` `pkexec`, `hypr_*` socket queries) synchronously on `server.handleClient`'s reader goroutine stalls all subsequent IPC commands from Quickshell.
    *   **Rule:** Dispatch any blocking or I/O-bound IPC handler asynchronously via `s.srv.Go(...)` (and note `server.handleClient` copies `scanner.Bytes()` before dispatch so async handlers never race with the next `scanner.Scan()`).
