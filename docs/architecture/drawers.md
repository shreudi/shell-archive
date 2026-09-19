# Drawers Architecture
`Keywords: drawers, dock, launcher, unified shell, matushell:shell, DrawersContent, DrawerBackground, ShellBackgrounds, input mask, Region, exclusive zone, ReservationWindows, keyboard focus, animation curves, ClippingRectangle, RoundCorner, MultiEffect, shellBackground, masking, shadow, LauncherCommands, command registry, plugin, >settings, action command, view contract, warm loader, retainOnClose, closeFinished, dismiss, flush, close lifecycle, AppView flash`

The drawer is Matushell's bottom-anchored dock/launcher container. The dock and the app launcher share one continuous content surface so width and height can morph fluidly between the compact dock and the full launcher without Wayland surface-creation stutter.

**Where it lives now:** The drawer's *content* (dock + launcher + hover zones) is `Modules/Drawers/DrawersContent.qml`, a single instance on the primary screen rendered on the unified `matushell:shell` surface (z:3, stacked above the bar at z:2 so the launcher click-catcher wins z-priority). The drawer's *background shape* is `Modules/Drawers/DrawerBackground.qml`, hosted inside `Modules/UnifiedShell/ShellBackgrounds.qml` on the same surface, reading live dimensions from `DrawersContent`. One Wayland surface means the dock, bar, and frame ring share a single blur sample — no Hyprland blur seam (see `bar-panels.md` §6.1 for the unified-surface rationale).

`Modules/Drawers/` contains the drawer host (`DrawersContent.qml`), its background (`DrawerBackground.qml`), and the widget implementations (`Widgets/Dock/`, `Widgets/Launcher/`), loaded via `qs.Modules.Drawers.*` imports.

---

## 1. The Drawer Concept

The content surface operates as an invisible full-screen-width container docked to the bottom edge. Visual boundaries are drawn by the background shape in `ShellBackgrounds` and by `clip: true` on the inner `drawerViewport`.

### 1.1 State Transitions
The drawer shifts between three primary logical states:
*   **Hidden:** Clipped below the screen (the content translates below the bottom edge of the static-height clip viewport).
*   **Dock Mode (`showDock`):** Triggered by edge-hover or pinned via `MatusConfig.dock.pinned`. The drawer morphs to `dockWidget.desiredWidth` and `Theming.dockHeight`.
*   **Launcher Mode (`launcherActive`):** Triggered by global shortcuts or clicking the dock's app-grid button. The drawer morphs to the width of the active command view (default `Theming.dockPanelWidth`; a view may declare `implicitWidth` to widen it — e.g. the wallpaper carousel, clamped to the screen in `DrawersContent.targetWidth`) and the height of the active view (`AppView`, `ClipboardView`, ...).

---

## 2. Unified-Surface Input Masking

Because `DrawersContent` lives on the full-screen `matushell:shell` panel (which uses `ExclusionMode.Ignore` to cover the whole monitor for the frame ring), the surface's bounding box would block all clicks across the entire screen. The unified panel solves this with a single `mask: Region` that is a **union of interactive hitboxes** from both the bar and the drawers (`Modules/UnifiedShell/ShellMask.qml`, mounted on the window in `Modules/UnifiedShell/ShellWindow.qml`):

```qml
mask: Region {
    Region { item: (barContentLoader.item && ...) ? barContentLoader.item.hoverHitbox : null }
    Region { item: (...) ? barContentLoader.item.contentHitbox : null }
    // Dock: three zones mirror the bar's HoverHandler-in-Item pattern (bottom-anchored, so top/bottom inverted)
    Region { item: (drawersContentLoader.item && drawersContentLoader.item.launcherActive) ? drawersContentLoader.item.launcherHitbox : null }
    Region { item: (drawersContentLoader.item && drawersContentLoader.item.dockHoverZoneActive) ? drawersContentLoader.item.dockEdgeHitbox : null }
    Region { item: (drawersContentLoader.item && drawersContentLoader.item.reveal) ? drawersContentLoader.item.dockContentHitbox : null }
    Region { item: (drawersContentLoader.item && drawersContentLoader.item.dockHoverZoneActive && drawersContentLoader.item.reveal) ? drawersContentLoader.item.dockBufferHitbox : null }
}
```

`DrawersContent` exposes four hitboxes for this union:
*   **`dockEdgeHitbox`** (alias `bottomEdgeArea`): thin bottom-edge strip, the reveal trigger. Active only when hover-revealable (`dockHoverZoneActive`). When the dock reveals, its height shrinks to `frameInset` so it covers only the frame ring zone below `drawerViewport` (no overlap with dock buttons above it) — it does not collapse, keeping the frame-ring hover state alive.
*   **`dockContentHitbox`** (alias `drawerViewport`): the clipped viewport hosting dock + launcher content. Active whenever the dock or launcher is revealed.
*   **`dockBufferHitbox`** (alias `topBufferArea`): anti-close buffer above the dock content — prevents accidental close when the mouse drifts upward. Active only when hover-revealable and revealed.
*   **`launcherHitbox`** (alias `outsideClickCatcher`): the full-screen catcher, active **only** when the launcher is open.

*   **Why each zone is gated, not just `visible`:** `Region` tracks item geometry regardless of the item's `visible` state, so each region must return `null` (zero geometry) when inactive — otherwise a full-screen catcher would eat all desktop clicks even while the launcher is closed.

### 2.1 Keyboard Focus & Space Reservation
These are no longer properties of a dedicated Drawers window; they are delegated upward:
*   **Keyboard Focus:** `DrawersContent.needsKeyboardFocus` (`launcherActive || pendingOpen`) is bound to the unified panel's `WlrLayershell.keyboardFocus` — `OnDemand` while the launcher search field needs typing, `None` otherwise. The grab itself delivers `wl_keyboard::enter` and retains focus even when the pointer leaves the surface, so `OnDemand` is sufficient (never `Exclusive` — see `docs/constraints/gotchas.md` §12).
*   **Space Reservation:** `DrawersContent.dockReservationZone` is consumed by `Modules/UnifiedShell/ReservationWindows.qml`, which claims the bottom screen edge on the primary monitor. The launcher expands as an overlay (zone `-1`) rather than pushing windows up.

---

## 3. The Drawer Background (`drawerVisuals`)

The physical shape is built from native Qt hardware-accelerated primitives rather than a `Canvas`, and lives in `Modules/Drawers/DrawerBackground.qml` (the `drawerVisuals` Item), hosted inside the unified `shellBackground` layer of `Modules/UnifiedShell/ShellBackgrounds.qml` so it shares one blur/shadow pass with the frame ring and bar — guaranteeing one seamless blur sample across all shell backgrounds.

*   **Shape assembly:** A `MatusConcavedRect` component renders the main body (with rounded top corners `Theming.radiusLg` and square bottom corners) alongside the two concave flare fillets (`BottomRight` on the left, `BottomLeft` on the right).
*   **Clip-retract reveal (flipped waterdrop, connected mode):** `drawerVisuals` is an FBO clip (`clip: true` + `layer.enabled`) whose `height = (drawerShapeHeight + bulgeSizeSm) * revealProgress`, anchored to the bottom edge — the vertically-flipped mirror of the bar waterdrop's retract in `BarBackground.qml`. The full-height shape layer is pinned to the clip's bottom edge, so hiding progressively clips the rounded top corners downward instead of y-sliding the whole shape. The `+bulgeSizeSm` headroom keeps the top corners inside FBO bounds when fully revealed and absorbs `revealProgress` overshoot past 1.0. This mirrors the content-side math: visible content height is exactly `contentHeight * revealProgress` from the bottom, so background and content stay in lockstep. Float dock mode replaces this curtain with a rigid screen-edge translate — see §4.2.
*   **Shared self-masking shadow:** `drawerVisuals` is a child of the `shellBackground` `Item` (which has `layer.enabled: true`, `opacity: MatusConfig.appearance.baseTransparency`, and a `MultiEffect` shadow effect). All shell backgrounds are drawn fully opaque, flattened into one FBO, shadowed, then faded by the parent opacity — the same pattern used by the bar and frame ring (see `docs/ui/advanced-masking.md`). The previous per-drawer `ShaderEffectSource` self-mask is gone; flattening onto the shared layer achieves the same edge-sharpening without a second FBO.
*   **Frame overlap:** In connected mode, `anchors.bottomMargin: frameInset - 1` overlaps the frame ring by 1px so the dock's opaque flat bottom covers the ring's texture-softened inner edge (an exact touch leaves a hairline gap). Float mode is detached and rests at `frameInset` exactly, with no overlap.
*   **Live dimension sync:** `drawerVisuals` reads `targetWidth`, `targetHeight`, `roundedCornerRadius`, and the reveal state directly from `DrawersContent`, so the background morphs in lockstep with the content during dock↔launcher transitions.
*   **Why not Canvas?** `Canvas` repaints synchronously on the QML thread and needs explicit `requestPaint()` calls. Native shapes offload path tessellation to the scene-graph render thread and integrate with the layer/FBO system without paint callbacks.

For the complete masking rules and code template, see `docs/ui/advanced-masking.md`.

---

## 4. Animation Engine & State Sync

Animating a dual-purpose container requires careful orchestration to prevent height bounds from fighting each other.

### 4.1 Target Tracking
The container sets `targetWidth` and `targetHeight` bindings. The components inside (`drawerViewport` and `drawerVisuals`) animate towards these targets.
*   **Standalone Close = Dock Close:** `targetHeight` drops to `Theming.dockHeight` on every close — with the dock disabled the height Behavior morphs the real geometry down exactly like the dock-enabled close, while `revealProgress` tucks the remaining sliver under. The former `closingLauncher` retention flag (which pegged the height to the launcher's open height for a flat clip-retract hide) was removed — see `docs/ui/motion-and-shapes.md` §5.7. No discontinuity: the slide offset consumes the *animated* height, which stays continuous.

### 4.2 Decoupled Spring Animations
In connected dock mode the drawer does not use manual translate properties relative to the screen. Instead, the drawer reveals and hides via a bottom-anchored "sliding curtain" clipping viewport. The viewport itself remains at `contentHeight + MatusMotion.panelOvershootBuffer` while the inner content (`drawerContent`) translates dynamically via its `y` position: `y: MatusMotion.panelOvershootBuffer + (contentHeight * (1 - revealProgress))`. This physically slides the content up and down in sync with the reveal animation while clipping any portion that goes below the screen bottom. The reveal progress rides the `MatusAnim` Standard family in lockstep with the bar reveal; spring-suppression guards during mid-reveal height changes are expressed as directional `type:` bindings on the wrapper (see `docs/ui/motion-and-shapes.md` §5.1).

Float dock mode (`MatusConfig.dock.mode === "float"`) is the deliberate exception on the reveal mechanism: the whole viewport slides rigidly off the screen edge via a `Translate` (`floatTranslateY`), mirroring the bar's float reveal. The clip contract, however, is mode-independent: the viewport's rect clip is the animated background silhouette in both modes, so content overflowing its squeezed bounds during height morphs — the launcher's bottom-anchored stack (hints, search, view) — is cut at the card edge instead of painting over the wallpaper. The translate consumes the *animated* `drawerContent.height` — never the instant `targetHeight` — so the content and the background capsule (which translates by the identically-animated `drawerHeight`) stay glued during launcher↔dock height morphs; disconnecting the two height sources makes the content visibly pop out of the capsule mid-slide.
*   For the exact math on how the launcher achieves its bouncy expansion without double-animating, and how shrinking overshoot is mitigated, see the comprehensive breakdown in `docs/ui/motion-and-shapes.md` sections 5.1 and 5.5.

---

## 5. Launcher Command Registry (plugin layer)

Launcher commands are registered in **`Modules/Drawers/Widgets/Launcher/LauncherCommands.qml`** (singleton) — the single place to add a `>command`. This replaced the old hardcoded `commands[]` array + `iconShapeFor()` switch + per-mode toggle chain in `LauncherContent`.

### 5.1 Command schema

Every entry needs: `name` (unique; implicit `">name"` shorthand), `description`, `icon` (Material Symbols), `shape` (`MaterialShape.Shape` for the search-icon morph; falls back to `defaultShape`), `shorthands` (extra aliases).

One of:

*   **View command** — `view` (a `Component`) + optional `placeholder`. The Component lives in a `property Component` on the singleton so it is wrapped implicitly and instantiated lazily by the command `Loader` only (same pattern as CC detail rows). Because views are referenced as static Components — not `Loader.source` strings — the whole `Views/`/`Components/` chain is scanner-visible and the old scanner-anchor imports are gone (see `imports-and-vfs.md` §2.3).
*   **Action command** — `action` (a function). Runs on Enter/click from the `>suggestion` list, then the launcher closes. Action commands never auto-switch while typing (that path is view-only). Example: `>settings` → `MatusOverlays.toggleHub()`.

### 5.2 View contract

A command view must (documented in the `LauncherContent.qml` header):

*   declare `filterText` (bound to the search text by `commandLoader.onLoaded`) and `implicitHeight`;
*   optionally declare `implicitWidth` to widen the drawer past `Theming.dockPanelWidth` (height-only views skip it — the drawer stays at the dock-panel width);
*   emit `closeRequested` when an entry is activated;
*   implement `refresh()` (re-filter from current `filterText`) — the single contract entry point; `selectUp()`/`selectDown()`/`activateCurrent()` when list-based; optionally `deleteCurrent()`, `dismiss()` (launcher closed — pause live side effects, see §6.2; only WallpaperView implements it), `cycleSourceIndex(delta)` (←/→ source-colour cycling — WallpaperView's live dry-run index preview), and a `commandActivated(cmd)` signal. `Component.onDestruction` remains the cleanup for *destruction* (mode-switch view swaps, loader flush), while `dismiss()` covers the *close-without-destruction* path (§6.1);
*   optionally declare `launcherContent` to receive the shared `LauncherContent` back-reference (ClipboardView uses it for the persistent `decodedImages` image cache).

`LauncherContent.handleCommandActivated(cmd)` is the single decision point: `cmd.action` → run + close, otherwise → `switchToCommandMode`.

### 5.3 Deep-link toggles

`Launcher.toggleCommand(name)` (validated against the registry) is the deep-link entry, invoked via `MatusDestroyableLoader.toggleAs("toggleCommand", [name])`. The chain is `ShellShortcuts` → `DrawersContent.toggleCommand(name)` → `Launcher.toggleCommand`. GlobalShortcut names (`launcher`, `clipboard`, `calculator`, `emoji`, `wallpaperCarousel`) are unchanged. Tab cycling only traverses view commands — action commands have no view to switch into.

---

## 6. Warm Loading & Close Lifecycle

The launcher rides a warm `MatusDestroyableLoader { retainOnClose: true, asynchronous: true }` in `DrawersContent` (same tier as ControlCenter/MediaPlayer): instantiated on first toggle, retained across closes, flushed on sleep/screen-off. This section records why the lifecycle is shaped the way it is — each rule below was learned by breaking it.

### 6.1 Close must not touch content (the AppView flash)

`Launcher.close()` only flips `isOpen` and calls `launcherContent.notifyClosed()` — it deliberately does **not** reset the active view. An earlier version called `launcherContent.reset(false)` on close, which synchronously swapped `commandLoader.sourceComponent` back to `AppView` (and cleared the search filter) **while the close fade was still on screen** — closing from clipboard/wallpaper mode visibly flashed the unfiltered AppView over the fading view.

The reset isn't lost, it moved: `present()` already calls `launcherContent.reset()` synchronously on open, in the same event-frame as `isOpen = true`, so the swap-to-apps is never painted (the first rendered frame of the open animation is already the clean AppView). State is therefore cleaned at *open*, not at close — and the retained view stays visually stable through the fade-out.

### 6.2 Why destroy-on-close is not the answer (and `dismiss()` is)

The retained view keeps executing after close, so views with **live side effects** need a pause hook. WallpaperView is the motivating case: scrolling the carousel live-previews the centered wallpaper on the real desktop (`onCurrentIndexChanged` → `previewDebounce` → `MatusWallpaperService.startPreview`), and it used to rely on close-time destruction to stop/revert. Once close stopped destroying (§6.1), a flick + immediate close left the hidden carousel snapping and previewing wallpapers to an empty screen.

Hence the optional `dismiss()` contract: `Launcher.close()` → `LauncherContent.notifyClosed()` → `item.dismiss()` if implemented. WallpaperView's `dismiss()` stops the debounce, reverts `MatusMatugenService.previewSourceIndex`, calls `stopPreview()`, and raises its `suspended` flag — `updatePreview()` early-returns while suspended, because the hidden ListView's snap animation keeps settling indexes for a few hundred ms and each settle would otherwise re-trigger the preview. `refresh()` (called on every open) clears the flag.

Why not just switch the loader to `retainOnClose: false` and let destruction do all cleanup?

*   **Nothing would be destroyed.** `Launcher` emits no `closeFinished`, so `MatusDestroyableLoader`'s `onCloseFinished → active = false` never fires — the instance stays loaded anyway, but `flush()` becomes a no-op (it early-returns unless `retainOnClose`), silently losing the sleep/screen-off memory flush. Strictly worse.
*   **Emitting `closeFinished` correctly is impossible from `Launcher`.** It doesn't own its close animation — the fade is the loader's `opacity` Behavior plus the `revealProgress` slide, both in `DrawersContent`. A timed `Timer` in `close()` couples to `MatusMotion` durations and breaks silently when animation config changes (too early = the original flash returns as content vanishing mid-fade). The panels that legitimately use destroy-on-close (PowerMenu, `MatusConfirmPopup`) *own* their close animation and emit `closeFinished` from it.
*   **Every open would pay full incubation.** With `asynchronous: true` and a cold loader, each open re-incubates Launcher + AppView mid-reveal: content pops in late and `DrawersContent.targetHeight` animates dock-height → `400` fallback → real height (the height-jump class of bugs the warm loader exists to prevent). The launcher is the most frequently toggled panel — cold opens are the wrong trade.

### 6.3 Residency cost (why warm is not a RAM problem)

What stays resident while closed: Launcher + AppView (sub-MB), plus the last command view if it was clipboard/wallpaper (a few MB of decoded 400px thumbnails worst case). Static — nothing grows while it sits. CPU/GPU is ~zero: the loader is `visible: opacity > 0.01`, so closed = no paint, and the views' only timers are debounces. The one transient (WallpaperView's post-close snap) runs a few hundred ms then stops, gated by `suspended`.

The bounds are already wired: `MatusDestroyableLoader.flush()` frees the whole tree on sleep/screen-off, which is exactly when RAM matters. If a future view becomes a genuine hog, the lever is `launcherLoader.flush()` — not switching the loader to cold.
