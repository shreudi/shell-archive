# Drawers Architecture
`Keywords: drawers, dynamic island, dock, launcher, unified shell, matushell:shell, DrawersContent, DrawerBackground, ShellBackgrounds, input mask, Region, exclusive zone, ReservationWindows, keyboard focus, animation curves, ClippingRectangle, RoundCorner, MultiEffect, shellBackground, masking, shadow`

The dynamic island is Matushell's bottom-anchored dock/launcher container. The dock and the app launcher share one continuous content surface so width and height can morph fluidly between the compact dock and the full launcher without Wayland surface-creation stutter.

**Where it lives now:** The island's *content* (dock + launcher + hover zones) is `Modules/Drawers/DrawersContent.qml`, a single instance on the primary screen rendered on the unified `matushell:shell` surface (z:3, stacked above the bar at z:2 so the launcher click-catcher wins z-priority). The island's *background shape* is `Modules/Drawers/DrawerBackground.qml`, hosted inside `Modules/UnifiedShell/ShellBackgrounds.qml` on the same surface, reading live dimensions from `DrawersContent`. The standalone `Modules/Drawers/Drawers.qml` `PanelWindow` and its `matushell:drawers` namespace no longer exist — migrating onto one Wayland surface eliminates the Hyprland blur seam that previously appeared between the dock and the bar/frame (see `bar-panels.md` §6.1 for the unified-surface rationale).

`Modules/Drawers/` contains the island host (`DrawersContent.qml`), its background (`DrawerBackground.qml`), and the widget implementations (`Widgets/Dock/`, `Widgets/Launcher/`), imported relatively by `DrawersContent`.

---

## 1. The Dynamic Island Concept

The content surface operates as an invisible full-screen-width container docked to the bottom edge. Visual boundaries are drawn by the background shape in `ShellBackgrounds` and by `clip: true` on the inner `islandContainer`.

### 1.1 State Transitions
The island shifts between three primary logical states:
*   **Hidden:** Clipped below the screen (the content translates below the bottom edge of the static-height clip viewport).
*   **Dock Mode (`showDock`):** Triggered by edge-hover or pinned via `MatusConfig.dockPinned`. The island morphs to `dockWidget.desiredWidth` and `Theming.dockHeight`.
*   **Launcher Mode (`launcherActive`):** Triggered by global shortcuts or clicking the dock's app-grid button. The island morphs to `Theming.dockPanelWidth` and the height of the active command view (e.g., `AppView`, `ClipboardView`).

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
*   **`dockEdgeHitbox`** (alias `bottomEdgeArea`): thin bottom-edge strip, the reveal trigger. Active only when hover-revealable (`dockHoverZoneActive`). When the dock reveals, its height shrinks to `_frameInset` so it covers only the frame ring zone below `islandContainer` (no overlap with dock buttons above it) — it does not collapse, keeping the frame-ring hover state alive.
*   **`dockContentHitbox`** (alias `islandContainer`): the clipped viewport hosting dock + launcher content. Active whenever the dock or launcher is revealed.
*   **`dockBufferHitbox`** (alias `topBufferArea`): anti-close buffer above the dock content — prevents accidental close when the mouse drifts upward. Active only when hover-revealable and revealed.
*   **`launcherHitbox`** (alias `outsideClickCatcher`): the full-screen catcher, active **only** when the launcher is open.

*   **Why each zone is gated, not just `visible`:** `Region` tracks item geometry regardless of the item's `visible` state, so each region must return `null` (zero geometry) when inactive — otherwise a full-screen catcher would eat all desktop clicks even while the launcher is closed.

### 2.1 Keyboard Focus & Space Reservation
These are no longer properties of a dedicated Drawers window; they are delegated upward:
*   **Keyboard Focus:** `DrawersContent.needsKeyboardFocus` (`launcherActive || _pendingOpen`) is bound to the unified panel's `WlrLayershell.keyboardFocus` — `OnDemand` while the launcher search field needs typing, `None` otherwise. The grab itself delivers `wl_keyboard::enter` and retains focus even when the pointer leaves the surface, so `OnDemand` is sufficient (never `Exclusive` — see `docs/constraints/gotchas.md` §12).
*   **Space Reservation:** `DrawersContent.dockReservationZone` is consumed by `Modules/UnifiedShell/ReservationWindows.qml`, which claims the bottom screen edge on the primary monitor. The launcher expands as an overlay (zone `-1`) rather than pushing windows up.

---

## 3. The Island Background (`islandVisuals`)

The physical shape is built from native Qt hardware-accelerated primitives rather than a `Canvas`, and lives in `Modules/Drawers/DrawerBackground.qml` (the `islandVisuals` Item), hosted inside the unified `shellBackground` layer of `Modules/UnifiedShell/ShellBackgrounds.qml` so it shares one blur/shadow pass with the frame ring and bar — guaranteeing one seamless blur sample across all shell backgrounds.

*   **Shape assembly:** A `ClippingRectangle` (`islandMainBody`, color `Theming.surfaceContainer`) forms the main body with rounded top corners (`Theming.radiusLg`) and square bottom corners. Two `RoundCorner` items (`BottomRight` on the left, `BottomLeft` on the right) extend the left/right "bulge" transitions into the screen edge, each overlapping the body by 1px to fix the FBO anti-aliasing seam.
*   **Shared self-masking shadow:** `islandVisuals` is a child of the `shellBackground` `Item` (which has `layer.enabled: true`, `opacity: MatusConfig.baseTransparency`, and a `MultiEffect` shadow effect). All shell backgrounds are drawn fully opaque, flattened into one FBO, shadowed, then faded by the parent opacity — the same pattern used by the bar and frame ring (see `docs/ui/advanced-masking.md`). The previous per-island `islandMask` + `ShaderEffectSource` self-mask is gone; flattening onto the shared layer achieves the same edge-sharpening without a second FBO.
*   **Frame overlap:** `anchors.bottomMargin: barInset - 1` overlaps the frame ring by 1px so the dock's opaque flat bottom covers the ring's texture-softened inner edge (an exact touch leaves a hairline gap).
*   **Live dimension sync:** `islandVisuals` reads `islandWidth`, `islandHeight`, `bulge`, and `revealProgress` directly from `DrawersContent`, so the background morphs in lockstep with the content during dock↔launcher transitions.
*   **Why not Canvas?** `Canvas` repaints synchronously on the QML thread and needs explicit `requestPaint()` calls. Native shapes offload path tessellation to the scene-graph render thread and integrate with the layer/FBO system without paint callbacks.

For the complete masking rules and code template, see `docs/ui/advanced-masking.md`.

---

## 4. Animation Engine & State Sync

Animating a dual-purpose container requires careful orchestration to prevent height bounds from fighting each other.

### 4.1 Target Tracking
The container sets `targetWidth` and `targetHeight` bindings. The components inside (`islandContainer` and `islandVisuals`) animate towards these targets.
*   **Standalone Close Retention:** If the launcher is closed while the dock is disabled, `_closingLauncher` keeps the `targetHeight` pegged to the launcher height during the slide-down. Without this, the container would instantly snap to `Theming.dockHeight`, causing a visual height discontinuity (clipping jump) mid-frame.

### 4.2 Decoupled Spring Animations
The island does not use manual translate properties relative to the screen. Instead, the drawer reveals and hides via a bottom-anchored "sliding curtain" clipping viewport. The viewport itself remains at `contentHeight + Theming.panelOvershootBuffer` while the inner content (`islandContent`) translates dynamically via its `y` position: `y: Theming.panelOvershootBuffer + (contentHeight * (1 - revealProgress))`. This physically slides the content up and down in sync with the reveal animation while clipping any portion that goes below the screen bottom. Asymmetric curves are used: launcher open takes a spatial spring (overshoot allowed, bouncing the content upward into the transparent overshoot safety zone), while dock reveal and all hides take a clean effects curve (no overshoot).
*   For the exact math on how the launcher achieves its bouncy expansion without double-animating, and how shrinking overshoot is mitigated, see the comprehensive breakdown in `docs/ui/motion-and-shapes.md` sections 5.1 and 5.5.
