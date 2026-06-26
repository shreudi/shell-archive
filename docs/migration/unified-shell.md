# Unified Shell Migration Plan

> **Status:** Planning  
> **Reference:** [Axenide/Ambxst](https://github.com/Axenide/Ambxst) — unified shell panel architecture  
> **Created:** 2026-06-25  
> **Tracking:** Update phase checkboxes as work progresses. Each phase is independently shippable.

---

## Problem Statement

Currently Matushell uses **3 separate Wayland surfaces** for its always-visible shell:

| Surface | Layer | Content |
|---|---|---|
| `matushell:screenframe` | Top | Frame ring + bar/dock **backgrounds** |
| `matushell:bar` | Overlay | Bar **content** (widgets, hover zones) |
| `matushell:drawers` | Overlay | Dock/launcher **content** |

Hyprland applies blur **per-surface**. Even though backgrounds were unified onto screenframe (commit `45dc4f0`), the bar/dock content sits on separate surfaces composited *on top* of the blurred frame. This creates visible blur discontinuity at boundaries — the blurred "halo" from the frame surface doesn't seamlessly extend under the content surfaces.

**Ambxst's solution:** Put frame ring + bar content + dock content + backgrounds as **siblings in one PanelWindow**. One Wayland surface = one blur pass = zero seams.

---

## Target Architecture

```
ShellRoot
├── UnifiedShell                          ← NEW: per-monitor Variants
│   └── PanelWindow "matushell:shell"     (Overlay, exclusionMode: Ignore, full-screen)
│       ├── ScreenFrameContent (Item)     ← frame ring + all backgrounds
│       ├── BarContent (Item, z:2)        ← widgets, hover zones, sub-panels
│       └── DrawersContent (Item, z:3)    ← dock + launcher
├── ReservationWindows                    ← NEW: invisible, claim edge space
├── ScreenCorners                         (unchanged)
├── Osd                                   (unchanged)
└── Lockscreen                            (unchanged)
```

**Sub-panels** (ControlCenter, NotificationPopups, Settings, PowerMenu, etc.) stay as independent PanelWindows — they're on-demand overlays, not part of the always-visible blur surface.

### Key Principles (from Ambxst)

1. **One surface, one blur pass** — frame + bar + dock backgrounds + content all composite on the same Wayland surface. Hyprland blurs the whole thing as a unit.
2. **Full-screen fill + mask cut-out** — the frame ring is achieved by filling the entire screen with a themed rect, then using `MultiEffect { maskInverted: true }` to cut out the inner work area. What remains is the border ring. Per-side thickness = how far the mask is inset from each edge.
3. **Reservation decoupled from paint** — invisible `PanelWindow`s claim edge space (exclusive zone). The visual panel uses `exclusionMode: Ignore` so it can paint the full-screen frame ring without pushing windows.
4. **State coordination via registry** — a singleton (MatusOverlays) registers per-monitor panel instances so the frame can read bar/dock reveal state and synchronize its expansion animation.
5. **Thickness = ring + expansion** — each side's thickness = base frame ring + bar expansion (when contained) + sidebar expansion. Expansions are multiplied by reveal animation progress so the ring and bar slide in together.

---

## Phases

### Phase 1: UnifiedShellPanel Skeleton + Registry

**Goal:** Create the empty unified panel and a registry so other components can find it.

- [x] Create `Modules/UnifiedShell/qmldir`
- [x] Create `Modules/UnifiedShell/UnifiedShell.qml` — per-monitor `PanelWindow` via `Variants { model: Quickshell.screens }`:
  - `WlrLayershell.namespace: "matushell:shell"`
  - `WlrLayershell.layer: WlrLayer.Overlay`
  - `exclusionMode: ExclusionMode.Ignore`
  - `mask: Region { item: null }` (click-through initially)
  - Full-screen anchors (top/bottom/left/right)
  - `color: "transparent"`
- [x] Add registry to `Core/MatusOverlays.qml`:
  - `registerShellPanel(screenName, panel)` / `getShellPanel(screenName)`
  - Mirrors Ambxst's `Visibilities` pattern
- [x] Instantiate `UnifiedShell {}` in `shell.qml` alongside existing components (both run in parallel during migration)
- [x] Verify: panel appears as invisible full-screen overlay, no visual change, registry works

**Estimate:** Small (~100 lines)

---

### Phase 2: Migrate ScreenFrame Into UnifiedShellPanel

**Goal:** Move frame ring + bar/dock backgrounds from the standalone ScreenFrame PanelWindow into the unified panel.

- [x] Move the `shellBackground` Item (frame ring, bar backgrounds, dock background) from `Modules/ScreenFrame/ScreenFrame.qml` into a new `Modules/UnifiedShell/ScreenFrameContent.qml` (`Item`, `z: 1`), instantiated inside the unified `PanelWindow` delegate
- [x] Move `monitorScope` properties with it (thickness, fullscreen, reveal progress, bar/dock geometry mirrors)
- [x] `Modules/ScreenFrame/` deleted (ScreenFrame.qml + qmldir)
- [x] Update `shell.qml` — remove `ScreenFrame` import+instantiation, pass `barWindow`/`drawersWindow` refs to `UnifiedShell`
- [ ] Verify: frame ring + backgrounds render identically, blur now on unified panel surface (pending live test)

**Key risk:** The bar/dock geometry bindings (`barWindow._contentHeight`, `drawersWindow.islandWidth`, etc.) still work because bar/dock are still separate PanelWindows at this point — the unified panel just reads from them.

**Estimate:** Medium (move ~290 lines, update bindings)

---

### Phase 3: Convert Bar → BarContent Item

**Goal:** Move bar content from its own PanelWindow into the unified panel as a child Item. This is the largest phase.

- [x] Create `Modules/UnifiedShell/BarContent.qml` as an `Item` (from `Bar.qml` PanelWindow)
- [x] Property migration:

| Current (Bar.qml PanelWindow) | New (BarContent.qml Item) |
|---|---|
| `WlrLayershell.namespace/margins/exclusiveZone` | Removed — unified panel owns these |
| `mask: Region { ... }` (click-through shapes) | Replaced by hitbox items (`hoverHitbox`/`contentHitbox`) referenced from the unified panel's `mask` |
| `screen` property (from PanelWindow) | `property var screen` bound to parent unified panel's screen |
| `width` (from PanelWindow = screen width) | `anchors.fill: parent`; `_insetWidth = width - 2*_frameInset` preserves the old inset-width math |
| Sub-panels (`ControlCenter`, `NotificationPopups`, etc.) | Stay as children — PanelWindows don't need PanelWindow parents |
| `barBottomY`, `getSectionAnchorX()`, `getSectionForWidget()` | Unchanged — Item exposes same API |
| Global shortcuts, MatusOverlays connections | Stay as children of the Item |
| `_frameInset` margins on window | Applied as `contentArea`/`topHoverArea` margins inside the full-screen Item |
| `keyboardFocus` | Removed — launcher focus handled by unified panel (Phase 4) |

- [x] **`barWindow` API compatibility:** Sub-panels reference `barWindow.screen`, `barWindow.width`, `barWindow.barBottomY`, `barWindow._isFlat`, `barWindow.getSectionAnchorX()`. All resolve correctly from an Item. `barWindow` is now `MatusOverlays.barContent` (registered in `Component.onCompleted`) since the single BarContent lives inside a `Variants` delegate, not a named shell.qml child.
- [x] **Input mask merging:** The unified panel `mask` references `barContentLoader.item.hoverHitbox` / `.contentHitbox` (null-guarded so non-primary screens stay click-through). Dock hover/content zones + launcher click-catcher are added in Phase 4.
- [x] Remove `exclusiveZone` from Bar (Phase 5 adds ReservationWindows)
- [ ] Verify: bar widgets render, hover zones work, sub-panels open at correct positions, auto-hide works (pending live test)

> **Simplification noted:** the input mask now covers only the interactive hitboxes (`topHoverArea` + `contentArea`) rather than the full bar shape. Clicks on empty bar background/shadow areas now pass through to windows below (previously captured). Re-add subtractive shape Regions if dead-zone clicks become noticeable.

**Estimate:** Large (rewrite ~400 lines, test all sub-panel anchoring)

---

### Phase 4: Convert Drawers → DrawersContent Item

**Goal:** Move dock + launcher content into the unified panel.

- [x] Create `Modules/UnifiedShell/DrawersContent.qml` as an `Item` (from `Drawers.qml` PanelWindow)
- [x] Property migration:

| Current (Drawers.qml PanelWindow) | New (DrawersContent.qml Item) |
|---|---|
| `WlrLayershell.namespace/exclusiveZone` | Removed |
| `screen: barWindow.screen` | `property var screen` from parent panel |
| `keyboardFocus: Exclusive` (launcher) | Exposes `needsKeyboardFocus` bool → unified panel binds `WlrKeyboardFocus` |
| `mask` (launcher click-catcher + dock hover) | Exposes `launcherHitbox` + `dockHitbox` aliases → unified panel composite mask |
| `_frameInset` margins | Applied as `bottomHoverZone.anchors.bottomMargin: _frameInset` |
| Dock/launcher content | Unchanged — moved as-is |

- [x] **Keyboard focus:** Unified panel's `WlrLayershell.keyboardFocus` binds to `drawersContentLoader.item.needsKeyboardFocus` (true when `launcherActive || _pendingOpen`). Returns `Exclusive` or `None`.
- [x] **No MatusOverlays registration needed** — ScreenFrameContent accesses `drawersContentLoader.item` directly (same delegate scope). Removed `drawersWindow` property from UnifiedShell and shell.qml.
- [ ] Verify: dock reveals on hover, launcher opens/closes, clipboard/calculator/emoji modes work, outside-click closes launcher (pending live test)

**Estimate:** Medium (~350 lines, focus logic is the tricky part)

---

### Phase 5: ReservationWindows

**Goal:** Invisible PanelWindows claim screen edge space so app windows don't slide under bar/dock.

- [x] Create `Modules/UnifiedShell/ReservationWindows.qml` — primary-screen (not per-monitor) invisible `PanelWindow`s:
  - `color: "transparent"`, `mask: Region { item: null }` (click-through), `WlrLayer.Top`
  - `namespace: "matushell:reservation"`
- [x] **Bar reservation** (top edge): `exclusiveZone` driven by `BarContent.barReservationZone = barAutoHide ? -1 : (_frameInset + _contentHeight + _topPad + _bottomPad)`. Reads via `MatusOverlays.barContent`.
- [x] **Dock reservation** (bottom edge): `exclusiveZone` driven by `DrawersContent.dockReservationZone = launcherActive ? -1 : dockWidget.exclusiveZoneHeight`. Reads via `MatusOverlays.drawersContent` (new registry slot). `dockWidget.exclusiveZoneHeight` already checks `dockEnabled && dockPinned && !fullscreenActive`.
- [x] Added `hl.layer_rule({ match = { namespace = "^matushell:reservation$" }, blur = false })` to `matus.lua` — reservation windows are invisible; no blur rendering needed.
- [ ] Ambxst pattern: reservation thickens by `_frameInset` when `containBar && frameEnabled` — **deferred**, old formula matches the pre-migration behavior exactly.
- [ ] Verify: windows tile below bar, dock pinned reserves space, auto-hide bar releases reservation (pending live test)

**Estimate:** Small-medium (~150 lines)

---

### Phase 6: Cleanup & Hyprland Rules

**Goal:** Remove dead code, update layer rules, update docs.

- [ ] Delete `Modules/ScreenFrame/` (merged into UnifiedShell)
- [ ] Delete old `Modules/Bar/Bar.qml` and `Modules/Drawers/Drawers.qml` (content moved to BarContent/DrawersContent)
- [ ] Final `shell.qml` structure with only `UnifiedShell`, `ReservationWindows`, `ScreenCorners`, `Osd`, `Lockscreen`
- [ ] Update `dots/hypr/shell/matus.lua` — layer rules:
  ```lua
  hl.layer_rule({ match = { namespace = "^matushell:shell$" }, blur = true, ignore_alpha = 0.0 })
  hl.layer_rule({ match = { namespace = "^matushell:reservation" }, blur = false })
  -- Remove old bar/drawers/screenframe rules
  ```
- [ ] Update `Core/MatusConfig.qml` — `_updateHyprlandIgnoreAlpha` targets `^matushell:shell$` instead of `^matushell:.*`
- [ ] Update `docs/architecture/bar-panels.md` §6 — rewrite for unified architecture
- [ ] Update `AGENTS.md` namespace table

**Estimate:** Small

---

## Risk Areas

1. **Mask region complexity** — Bar has intricate per-mode mask regions (flat/waterdrop/hugging shapes with shadow buffers). Merging these with dock masks and launcher click-catchers into one `Region` tree is the most error-prone part. May need iterative debugging.

2. **Keyboard focus** — Currently Drawers owns `WlrKeyboardFocus.Exclusive`. In the unified panel, focus management must coordinate between bar (no focus) and launcher (exclusive focus). A single `keyboardFocus` binding driven by launcher state.

3. **Multi-monitor** — Bar content must be per-screen (each monitor gets its own widget instances). The `Variants` pattern handles this, but sub-panel anchoring (`getSectionAnchorX`) needs to reference the correct screen's bar.

4. **Sub-panel `barWindow` contract** — 17 call sites reference `barWindow.screen`, `barWindow.width`, `barWindow.barBottomY`, `barWindow._isFlat`, etc. All must resolve correctly from an Item instead of a PanelWindow. The `screen` property binding is critical.

5. **Auto-hide bar + reservation** — When bar auto-hides, reservation should release. Ambxst handles this by tying reservation to reveal state.

6. **`baseTransparency` interaction** — Currently backgrounds use `opacity: MatusConfig.baseTransparency`. On the unified surface, opacity applies to the whole `shellBackground` Item. Need to verify blur looks correct with the new single-surface approach.

---

## Migration Safety Strategy

Each phase leaves the system **fully functional**. The old components run in parallel until their replacement is verified:

- **Phase 1–2:** Unified panel runs alongside old Bar/Drawers (old ones visible, unified panel is invisible/click-through).
- **Phase 3–4:** Content is migrated one at a time. Bar first (test thoroughly), then Drawers.
- **Phase 5–6:** Cleanup only after everything works.

At any point, `git checkout` to previous phase = working shell.

---

## File Impact Summary

| File | Action | Phase |
|---|---|---|
| `Modules/UnifiedShell/UnifiedShellPanel.qml` | **NEW** | 1–4 |
| `Modules/UnifiedShell/BarContent.qml` | **NEW** (from Bar.qml) | 3 |
| `Modules/UnifiedShell/DrawersContent.qml` | **NEW** (from Drawers.qml) | 4 |
| `Modules/UnifiedShell/ReservationWindows.qml` | **NEW** | 5 |
| `Modules/UnifiedShell/qmldir` | **NEW** | 1 |
| `Modules/ScreenFrame/` | **DELETE** | 2/6 |
| `Modules/Bar/Bar.qml` | **REFACTOR → thin wrapper or delete** | 3/6 |
| `Modules/Drawers/Drawers.qml` | **REFACTOR → thin wrapper or delete** | 4/6 |
| `shell.qml` | **MODIFY** | 1–6 |
| `Core/MatusOverlays.qml` | **MODIFY** (add registry) | 1 |
| `Core/MatusConfig.qml` | **MODIFY** (blur rules) | 6 |
| `dots/hypr/shell/matus.lua` | **MODIFY** (layer rules) | 6 |
| `docs/architecture/bar-panels.md` | **MODIFY** | 6 |

---

## Ambxst Reference Notes

### Blur Implementation

Ambxst has **no QML-level blur**. Blur is entirely compositor-side via Hyprland `layerrule`:

```js
keyword layerrule noanim, <namespace>
keyword layerrule blur, <namespace>
keyword layerrule blurpopups, <namespace>
keyword layerrule ignorealpha <value>, <namespace>
```

The `ignorealpha` value is computed dynamically from the background opacity of the panel/bar, so blur auto-enables when the bg is translucent and auto-disables when opaque. `Config.compositor.blurExplicitIgnoreAlpha` allows a fixed override.

> **Caveat discovered during research:** Ambxst's layerrule targets the literal namespace `quickshell`, yet their panels use `ambxst` namespaces. This is either a latent bug or relies on an undocumented Quickshell behavior. Matushell should target its own namespace directly.

### Frame Ring Mask Technique

The frame ring is achieved by:
1. Fill the entire screen with a themed `StyledRect` (background fill).
2. Apply `MultiEffect { maskEnabled: true; maskSource: frameMask; maskInverted: true; maskThresholdMin: 0.5; maskSpreadAtMin: 1.0 }`.
3. The mask is an inner `Rectangle` inset by per-side thickness, colored white, with `radius: innerRadius`.
4. `maskInverted: true` = keep pixels OUTSIDE the mask, drop INSIDE → the inner rect is erased, leaving only the ring.

This is identical to Matushell's current ScreenFrame approach — the technique doesn't change, only the surface it lives on.

### Thickness Coordination

Per-side thickness = `baseThickness + expansions`:

- `baseThickness = clamp(frameThickness, 0, 40)`
- **barExpansion** = `(containBar && frameEnabled) ? round((barSize + baseThickness) * _barAnimProgress) : 0`
- **sidebarExpansion** = `(sidebarPinned && frameEnabled) ? round((sidebarWidth + baseThickness) * _sidebarAnimProgress) : 0`
- **Fullscreen behavior:** thickness = 0 unless bar/notch/dock on that side is hovered, then `baseThickness * max(revealProgress)` (ring fades back in on hover).

Animation drivers: four `_animProgress` properties, each with `Behavior` → `NumberAnimation { duration: animDuration/2; easing: OutCubic }`. Progress is `1.0`/`0.0` set from each panel's reveal bool. Duration family shared = perfectly synced.

### Bar Containment Geometry Contract

Both sides coordinate:
- **Frame side:** adds `barExpansion = (barSize + thickness) * revealProgress` on the bar's side.
- **Bar side:** `outerMargin: 0` (flush), `margin: frameThickness` (content inside ring), `radius: innerRadius` (corners match frame cut-out), shadow/border disabled (no double-border against ring).
- **Reservation side:** adds `actualFrameSize` to the zone on the bar side when contained.
