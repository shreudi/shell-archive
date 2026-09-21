# Status Bar & Panels Architecture
`Keywords: bar, hugging mode, flat mode, free mode, isolated mode, waterdrop mode, PanelWindow, dynamic widgets, widgets, layout, anchoring, panel position, system tray, auto-hide, smart auto-hide, hover zone, reveal, activePopups, workspaces, workspace name, pager, material workspaces, lazy list view`

The Status Bar is not a window of its own — its interactive content (widgets, hover areas) renders on the unified shell surface (`matushell:shell`, see section 6.1), hosted by `Modules/Bar/BarContent.qml`. It governs screen layouts, dynamic widget positioning, and dictates the layout positioning and animations of secondary sub-panels.

---

## 1. Bar Geometry & Shape Modes

The status bar renders its interactive content (widgets, hover areas) on the unified shell surface (`matushell:shell`, see section 6.1). The bar's visual boundaries and colors are drawn by internal QML components depending on the active mode. There are two top-level `bar.mode` values — `"float"` and `"connected"` — each exposing a secondary style/shape variant:

### 1.1 Float Mode (`bar.mode = "float"`)
Float mode renders floating capsules above application windows. Secondary `bar.floatStyle` selects between two variants:

#### 1.1.1 Free (`bar.floatStyle = "free"`) *(Default float style)*
*   **Aesthetic:** Continuous floating, centered capsule spanning all three widget sections.
*   **Dimensions:** Width is configurable as a percentage of screen width (`bar.width`, 20-100%). Top margin (`bar.floatTopMargin`), bottom margin (`bar.floatBottomMargin`), and corner radius (`bar.floatRadius`) create gaps and rounding around the bar.
*   **Exclusive Zone:** Configured as `contentHeight + topMargin + bottomMargin`. Windows tile below the bar's bottom margin.

#### 1.1.2 Isolated (`bar.floatStyle = "isolated"`)
*   **Aesthetic:** Independent floating islands for each section (left, middle, right), each with its own background rectangle, corner radius, and drop shadow. Empty space between islands passes clicks directly through to underlying windows via `ShellMask`.
*   **Dimensions:** Section widths are derived dynamically from active widgets (`leftSectionWidth`, `middleSectionWidth`, `rightSectionWidth` + `islandPadding`). Configurable top margin (`bar.floatTopMargin`), side margin (`bar.floatSideMargin`), height (`bar.height`), and corner radius (`bar.floatRadius`).
*   **Anchoring & Hitboxes:** Left island anchors to the left screen edge (`islandSideMargin`), middle island centers horizontally, and right island anchors to the right screen edge. `ShellMask` masks each island's hitbox independently.
*   **Popouts:** Popouts are automatically forced to floating card mode below the island (`isConnected: false`) regardless of `appearance.popoutMode`.

### 1.2 Connected Mode (`bar.mode = "connected"`) *(Default)*
In connected mode the bar merges into the screen frame ring (see section 6.1). `bar.connectedShape` selects one of two silhouettes:

#### 1.2.1 Waterdrop (`barConnectedShape = "waterdrop"`)
*   **Aesthetic:** Centered pill flush with the top bezel, with concave bridging corners that blend into the screen edge.
*   **Dimensions:** Same centered-percentage width as float mode (`barWidth`). The pill's bottom corners are rounded at half its height; a flat top connects seamlessly to the top bezel through the frame ring.
*   **Corner Swoops:** Two concave flare fillets (`TopRight` on the left, `TopLeft` on the right) are unioned into the pill body via `MatusConcavedRect` to create seamless swoops where it emerges beneath the frame ring.
*   **Layout:** Treated as non-hugging (`!isHugging`) — widget content and panel anchoring are shared with float mode.

#### 1.2.2 Hugging (`barConnectedShape = "hugging"`) *(Default shape)*
*   **Aesthetic:** Full-width bar that IS the top of the frame ring, with smooth screen-edge transitions. The frame ring's peninsula height tracks the bar height, blending back to the base ring as the bar retracts.
*   **Merge:** The bar fills from screen edge to screen edge with no gap; `mergedWithFrame` is true for both hugging and waterdrop when a frame inset exists.
*   **Source of truth:** `Modules/Bar/BarContent.qml` derives the mode flags; `Modules/Bar/BarBackground.qml` (hosted by `ShellBackgrounds`) renders the backgrounds.

---

## 2. Dynamic Widget Layout Engine

Widgets are represented by ID strings (e.g., `"clock"`, `"controlCenterToggle"`) stored in layout arrays inside `MatusConfig.bar` (`leftLayout`, `middleLayout`, `rightLayout`).

### 2.1 File Resolution
Layout strings are dynamically mapped to widget source URLs inside `Modules/Bar/BarContent.qml` (`getWidgetUrl`, which resolves to `"Widgets/<Name>.qml"`):
```qml
function getWidgetUrl(widgetId) {
    const formatted = widgetId.charAt(0).toUpperCase() + widgetId.slice(1);
    return Qt.resolvedUrl("Widgets/" + formatted + ".qml");
}
```

### 2.2 Visibility & Hardware Guards
Widgets that require specific hardware are conditionally bypassed using `isWidgetVisible(widgetId)` inside the Loader's `active` property to prevent instantiating dead widgets:
*   `powerProfileToggle` → Bypassed if `!MatusBatteryService.isPresent && !MatusPowerProfileService.available`.

### 2.3 Widget Decoupling via `MatusOverlays`
Bar widgets do not hold direct references to panels or services. Instead, toggle widgets call signals on the `MatusOverlays` singleton (e.g. `MatusOverlays.toggleControlCenter()`), and the `ShellOverlays` component routes each signal to the corresponding panel instance via `Connections`. See [components.md §9](../ui/components.md) for the full signal list.

### 2.4 Workspaces Widget (`Widgets/Workspaces.qml` + `Widgets/MaterialWorkspaces.qml`)
Two styles behind `wsStyle` (`"gnome"` dots / `"material"` shapes) sharing one data layer in `Workspaces.qml`:

*   **Workspace name is the canonical identifier.** Everything (the `wsMap`, dispatches, scroll helpers in `WorkspacesWheel.js`) keys off `workspace.name`, never `id` — quickshell's Hyprland IPC resolves workspaces by name, ids are frozen at creation (stale after `renameworkspace`) and named workspaces carry negative ids. Numeric state is derived via `parseInt(name)` (`activeWsNumber`, `maxWorkspaceNumber`); named (non-numeric) workspaces yield 0/NaN and never enter the numbered pager. Focus dispatches quote the name into the Lua expression: `hl.dsp.focus({ workspace = "<name>" })`.
*   **Fixed-size pager model, lazily rendered.** The material view shows `wsShownCount` name slots (`max(wsMinCount, maxWorkspaceNumber)`, capped 6) as a horizontal `ListView` + `ScriptModel` (lazy delegates, value-diffed model). `groupOffset` (page base) is **latched**: it only updates while a numbered workspace is focused, so focusing a named workspace keeps the current page instead of collapsing to a negative offset. The trailing active/hover pills assume uniform cell width + fixed spacing, which is why the model stays fixed-size and only the names inside it change.
*   **Mathematically centered shapes.** Cell base is 24 (`cellSize`), pill height 34 (= cell + 2×5 symmetric inset), and the shape scales are exact divisors of the cell — active `2/3`, occupied `1/3`, empty `1/4` → 16/8/6px at the default scale. The cell row is anchor-centered (`anchors.verticalCenter`), never `Math.round`-positioned: rounding `(34−25)/2` = 4.5 → 5 was the old 1px off-center defect. `MaterialShape` draws its polygon centered in its own box (verified in m3shapes `buildPath`: `cX + (px − 0.5) * size`), so `anchors.centerIn` + centered `scale` origin keeps every state concentric.
*   **Scroll helpers** (`WorkspacesWheel.js`) are pure name-based functions: gnome style wraps through *visible* (active/occupied) numbered workspaces and calls `ws.activate()`; material style steps `focused ± 1` unbounded (Hyprland creates the target on dispatch), returning null when the focused workspace is not numbered.

### 2.5 Widget Group Container (`Modules/Bar/Components/MatusBarGroup.qml`)
Every widget slot in a `MatusBarSection` is wrapped in a position-aware `MatusBarGroup` — a port of end4's `BarGroup` (fetched via opensrc from `pctrade/end4-pC`). The group owns **all** slot chrome, derived entirely from `bar.groupStyle`; widgets are content-only and never paint their own pill (the group is not a MouseArea).

*   **`bar.groupStyle`** selects the mode:
    *   `"pills"` (default) — every widget slot renders as its own full-radius floating pill (`height/2`), separated by a positive gap.
    *   `"segmented"` — ChromeOS-style fusion: slots sit near-touching (~2px); a seam side that faces a neighbour flattens to `midRadius` (`radiusSm`-scaled) while free outer corners keep the full pill radius.
    *   `"none"` — zero chrome, zero backgrounds; spacing stays near-touching.
*   **Chrome ownership (end4 model):** the group paints every slot's background and hover tint; widgets keep press ripples / their own hover effects. `Theming.barGroupColor` (from `bar.groupColor`, default `surfaceContainer` × layer transparency) colors all group chrome.
*   **Widgets hold no chrome of their own.** Former self-painting widgets (Workspaces dots, MaterialWorkspaces, AudioVisualiser, SystemMonitor, SystemTray, ControlCenterToggle, PowerProfileToggle) render bare content and receive the derived pill from their group — the old per-widget `widgetStyle` contract (`auto`/`pill`/`none`) and the per-widget pill configs (`clock.pillBackground`, `monitors.pill`, `audioVisualiser.pillEnabled`) were removed with it.
*   **Icon-widget exception (`MatusBarIconWidget`):** the cookie icon toggles duck-type a `selfChrome: true` flag that the section feeds to their group — in `pills`/`none` they keep the standalone cookie (no group pill behind it); in `grouped` the button goes `flat` (no own bg, active state via icon color) and the slot snaps to `barPillHeight` so the fused run stays uniform.
*   **Hover tint:** a low-z `HoverHandler` on the group drives the chrome's state layer, so it never shadows widget MouseAreas (gotchas §10); press feedback stays with the widgets' ripples.
*   **Zero overhead in the default mode:** the group is a sized pass-through (`childrenRect`), so popout anchor math (`MatusOverlays.toggleX(anchorWidget, …)`) is unchanged.
*   **Inter-group spacing** lives in `MatusBarSection.groupSpacing`: positive pill gap in `"pills"`, near-touching in `"grouped"`/`"none"`.

---

## 3. Sub-Panel Layout & Relative Anchoring

Secondary panels (like `ControlCenter`, `NotificationPanel`, `MediaPlayer`, and `PowerProfile`) calculate their horizontal screen alignment reactively based on which bar layout section contains their toggle widget. This logic is centralized in the `BarPopout` component (see [components.md section 5.1](../ui/components.md)) — panels no longer implement it inline.

### 3.1 Anchor Calculation
When a panel opens, it determines its target bar section (`"left"`, `"middle"`, or `"right"`) via `getSectionForWidget(toggleId)`. It then computes its anchor x by calling:
```qml
function getSectionAnchorX(section, panelWidth, overshootBuffer) {
    const barLeft = !isHugging ? ((root.width - barWidth) / 2) : frameInset;
    const contentLeft = barLeft + Theming.barPadding;
    const contentRight = barLeft + barWidth - Theming.barPadding;
    const contentCenter = barLeft + barWidth / 2;
    if (section === "right")
        return Math.max(Theming.barPadding, contentRight - panelWidth - overshootBuffer);
    else if (section === "middle")
        return Math.max(Theming.barPadding, contentCenter - panelWidth / 2 - overshootBuffer);
    else
        return contentLeft;
}
```

### 3.2 Float Bar Insets & Connected Mode
When a panel is in `connectedMode` and anchored to a float bar (which does not touch the screen edges and has rounded bottom corners), simply anchoring to the screen edge or the physical bar edge will cause visual overlapping with the bar's curved corners, leaving an ugly gap where the desktop shows through.

*   **Flat Safe Margin:** To solve this, `BarPopout` dynamically forces an inset margin (`barLeft + MatusConfig.bar.floatRadius`). This ensures the panel connects seamlessly to the purely flat horizontal segment of the bar, avoiding the corner curves entirely. 
*   **Forced Double Rounded Corners:** Because this safe margin forces the panel inward and away from the screen edge, float bar connected panels *always* render concave rounded corners on both their left and right sides (acting like `middle` anchored panels geometrically) to smoothly bridge the bar and the panel.

### 3.3 Overshoot Direction Adjustment
Panels adjust their visual layouts to prevent bounce animations from clipping off-screen. This is handled internally by `BarPopout` using `overshootBuffer` (sourced from `MatusMotion.panelOvershootBuffer`):

| Section | `transformOrigin` | Bounce Direction | Overshoot Buffer |
|---|---|---|---|
| **Right** | `Item.TopRight` | Left-to-Right | Left side of panel content |
| **Left** | `Item.TopLeft` | Right-to-Left | Right side of panel content |
| **Middle** | `Item.Top` | Center-outwards | Both sides of panel content |

---

## 4. Bar Shadow Rendering

All bar modes (float, connected/waterdrop, connected/hugging) cast a `MultiEffect` drop shadow from their composited shape groups. The bar shapes are drawn **fully opaque** inside the unified background `Item` (`shellBackground`) with `layer.enabled: true` + a `MultiEffect` shadow effect, then `opacity: MatusConfig.appearance.baseTransparency` is applied to the wrapper — the same self-masking pattern used by panels (see `docs/ui/advanced-masking.md`).

**Bar backgrounds are rendered on the unified shell surface** (see section 6.1), not on a dedicated Bar `PanelWindow`. The Bar surface contains only interactive content (widgets, hover areas). The shadow and shape rendering described here lives in `Modules/Bar/BarBackground.qml`, hosted inside the `shellBackground` Item of `Modules/UnifiedShell/ShellBackgrounds.qml` (the per-mode background items `floatBarBg` / `waterdropBarBgContainer` / `huggingBarBg`).

*   **Float mode:** the `floatBarBg` rectangle carries its own shadow via the shared `shellBackground` MultiEffect.
*   **Waterdrop mode:** the `waterdropBarBgContainer` holds a `waterdropBarClip` item whose height tracks `barRevealProgress` (enables height-clipping retract-on-hide). Inside, a `MatusConcavedRect` pill body + two concave flare fillets are rendered under the shared `shellBackground` layer so the shadow wraps the whole shape without FBO multi-item seams.
*   **Hugging mode:** when a frame ring is active the bar IS the frame's top edge (rendered through the frame mask); when there is no frame, `huggingBarBg` draws the standalone bar rectangle, again shadowed by `shellBackground`.
*   **Input mask:** the click-through `mask: Region` on the unified shell panel is a union of interactive hitboxes (see section 6.1); everything outside those hitboxes passes through to windows below.

---

## 5. Sub-Panel Lifecycle Management

*   **Hybrid Lifecycle Strategy:** Matushell separates panels into two performance tiers, both served by `MatusDestroyableLoader` (`Components/Overlays/MatusDestroyableLoader.qml`) via its `retainOnClose` flag:
    *   **Warm-Cache (Frequently-Toggled):** `ControlCenter`, `NotificationPanel`, `MediaPlayer`, `PowerProfile`, and the `Dashboard` use `MatusDestroyableLoader { retainOnClose: true }`. Once opened, these panels remain instantiated in memory so subsequent opens are instant. They are destroyed only upon suspend (sleep) or screen off (dpms off) via `flush()` hooks on `MatusIdleService` (`onSleepRequested`, `onScreenIsOffChanged`).
    *   **Destroyed-on-Close (Rarely-Accessed):** `SystemTrayPopup`, `PowerMenu`, `Hub`, and `SystemMonitor` use the default `MatusDestroyableLoader` and destroy themselves completely upon `closeFinished` to reclaim RAM.
    *   Each loader delegates to the panel's `open()` / `close()` / `toggle()` methods. Warm panels are guarded against premature flushing while open via `!item.isOpen`.
*   **View-Content Warmth (the Dashboard's third tier):** the Dashboard is itself a warm panel hosting multiple views behind its nav rail. Its home view is direct content (always warm with the panel); each other view sits in its own `MatusDestroyableLoader { retainOnClose: true }`, activated on first nav visit and kept warm for the rest of the open session. On the popout's `closeFinished`, `DashboardContent.closeSession()` resets to home and flushes every lazy view — view memory is scoped to a single open session while the panel shell stays warm. The active view publishes `implicitWidth`/`implicitHeight` and the popout's outer size follows it, morphing width/height via `BarPopout`'s dynamic-size Behaviors (see [components.md §5.1](../ui/components.md)).
*   **Detail-Content Warmth (one tier below the panels):** expandable detail content (CC network/bluetooth/audio details, media player lyrics, Hub bar-widget picker dropdown) is managed by `MatusDetailHost` (`Components/Overlays/`), which embeds a warm `MatusDestroyableLoader` keyed to the holder's open state (`holderOpen: panel.isOpen`): content loads on first expand, stays warm across collapse for instant re-expands, and flushes itself shortly after the holder closes (delayed so the close/collapse animations finish first). The preloaded CC therefore flushes its details on every popout close; Hub subpages get an implicit flush because `StackView` destroys them on navigate. See `docs/ui/components.md` §5.4.

---

## 6. Screen Corners & Unified Shell Surface (Bezel Simulation)

Matushell simulates physical hardware bezels and rounded corners using overlay surfaces. The unified shell surface (`matushell:shell`) acts as the **single background surface** for the bar, dock, and frame ring, ensuring seamless Hyprland blur across all shell backgrounds.

### 6.1 Unified Shell Surface (`Modules/UnifiedShell/`)

A single `PanelWindow` per monitor (`matushell:shell`, `WlrLayer.Overlay`, `ExclusionMode.Ignore`) hosts all shell backgrounds and interactive content on one Wayland surface:

1. **Frame ring** (`ShellBackgrounds`, z:1) — `MultiEffect` with `maskInverted: true` cuts a rounded-rect hole in a `surfaceContainer` fill, leaving the border ring. Thickness animates to 0 on fullscreen and ramps back on bar/dock hover.
2. **Bar backgrounds** (`BarBackground`, z:1, hosted by `ShellBackgrounds`) — all 3 bar modes (float/waterdrop/hugging) with shadows. Reads live geometry via the `bar` property (`MatusOverlays.barContent`: `contentHeight`, `revealTranslateY`, etc.).
3. **Dock background** (`DrawerBackground`, z:1, hosted by `ShellBackgrounds`) — drawer shape synced from the `drawers` property (`targetWidth`, `targetHeight`).
4. **Bar content** (`BarContent` from `Modules/Bar/`, z:2) — widgets, hover areas, sub-panel launchers. Single instance, gated to primary screen via `Loader { active: modelData === barScreen }`.
5. **Overlay panels** (`ShellOverlays`, z:3) — Control Center + notification toasts (preloaded `LazyLoader`), notification panel / media player / power profile (warm `MatusDestroyableLoader`s), system monitor / tray popup / power menu / Hub (destroy-on-close loaders). Single instance, gated to primary screen.
6. **Drawers content** (`DrawersContent` from `Modules/Drawers/`, z:4) — dock + launcher. Single instance, gated to primary screen. Stacked above bar so launcher click-catcher intercepts clicks with z-priority.
7. **Shortcuts** (`ShellShortcuts`, non-visual) — all 15 system-wide global shortcuts. Single instance, gated to primary screen.

**Why unified:** Each `PanelWindow` is a separate Wayland surface. Hyprland blurs surfaces independently. When bar and dock backgrounds lived on separate surfaces, blur created visible seams at boundaries. One surface = one blur sample = seamless result.

**Input mask:** The panel's input mask is encapsulated in `ShellMask.qml`. It is a union of interactive hitboxes (`BarContent.hoverHitbox`, `.contentHitbox`, `DrawersContent.launcherHitbox`, `.dockEdgeHitbox`, `.dockContentHitbox`, `.dockBufferHitbox`). Everything else passes through to windows below.

**Keyboard focus:** `WlrLayershell.keyboardFocus` binds to `DrawersContent.needsKeyboardFocus` — goes `OnDemand` when the launcher needs text input, `None` otherwise. The grab handles keyboard focus retention (see `docs/constraints/gotchas.md` §12).

**Space reservation:** `ExclusionMode.Ignore` means the unified panel cannot reserve screen edge space itself. `ReservationWindows.qml` uses `Variants` over all screens, spawning **four edge-anchored `PanelWindow`s per screen** (`matushell:reservation`, `WlrLayer.Top`, `ExclusionMode.Normal`, empty `mask: Region`). Each edge's `exclusiveZone`:
- **Left / Right:** `frameZone` — frame ring thickness (`connectedFrameThickness`) when the ring is visible, else `-1`.
- **Top:** `max(frameZone, barZone)` — frame reserves its strip; the bar adds its taller zone on the primary screen only.
- **Bottom:** `max(frameZone, dockZone)` — frame reserves its strip; the dock adds its zone on the primary screen only.

`frameZone` mirrors `ShellBackgrounds.frameRingVisible` per screen: it is `connectedFrameThickness` when `barMode === "connected" && !fullscreen` (the frame auto-hides on any fullscreen window), otherwise `-1`. Bar/dock contributions (`BarContent.barReservationZone`, `DrawersContent.dockReservationZone`) apply only on the primary screen (`Quickshell.screens[0]`), matching the bar/dock gating. In flat/float mode `frameZone` is always `-1`, so left/right retract and top/bottom collapse to the existing bar/dock zones — zero behavior change.

**Layer strategy:**
- Unified shell: `WlrLayer.Overlay` — above all windows, hosts both content and backgrounds.
- Reservation: `WlrLayer.Top` — below Overlay, claims edge space for tiling.
- Screen corners: `WlrLayer.Overlay` — independent corner-rounding overlays.
- Hyprland blur on `^matushell:.*` only. Some namespaces (`screencorners`, `reservation`, sub-panels) have `blur = false`.

**Fullscreen behavior:** `ShellBackgrounds.fullscreen` watches active toplevels via `MatusOverlays.isMonitorFullscreen`. Frame thickness and corner radius animate to 0, restoring on bar/dock hover.

### 6.2 Screen Corners (`Modules/ScreenCorners/`)

Spawns overlay `PanelWindow`s at all four screen corners to simulate rounded hardware corners. Operates independently of the frame ring — usable in flat/float mode or alongside it — gated only by `screenCornerMode`.
- **Modes (`screenCornerMode`):** 0 (Off), 1 (Always visible), 2 (Auto — hidden when any window is fullscreen).

---

## 7. Bar Auto-Hide & Hover Zone Architecture

### 7.1 Three auto-hide modes

`MatusConfig.bar.autoHide` is a string with three values. The effective hide decision is:

```qml
effectiveAutoHide: _fullscreen || barAutoHide === "always" || (barAutoHide === "smart" && _hasWindows)
```

| Mode | Behavior | Reservation zone |
|------|----------|------------------|
| `"off"` | Bar always visible. | Full height (windows stop below it). |
| `"always"` | Bar slides up; reveal on hover. | `-1` (overlay — windows slide under). |
| `"smart"` | Same as `"always"`, but the bar stays visible when no window/toplevel is on the active workspace (or a special workspace). | `-1` (overlay) **even while the bar is showing**. |

**Note on smart-mode reservation:** `barReservationZone` gates on `barAutoHide !== "off"`, not on `effectiveAutoHide`. This means in smart mode the bar is *always* an overlay (windows slide under it) whether or not it is currently retracted. The bar retracts to give full screen height when windows are present, but never claims exclusive space — that is reserved for `"off"` only. Fullscreen always forces retract regardless of the user setting.

### 7.2 Smart-mode window detection (mirrors Dock.qml)

`_hasWindows` is true when the active workspace (or a visible special workspace) has any toplevel. Detection mirrors the dock pattern exactly:

```qml
readonly property bool _hasWindows: {
    if (_specialWorkspace)
        return _specialWorkspace.toplevels.values.length > 0;
    return (_monitor && _monitor.activeWorkspace)
        ? _monitor.activeWorkspace.toplevels.values.length > 0 : false;
}
```

Because Hyprland fires `activespecial` / `activespecialv2` in bursts when special workspaces toggle, a `Connections { target: Hyprland; onRawEvent }` (enabled only in smart mode) debounces `Hyprland.refreshMonitors()` + `refreshWorkspaces()` at 150ms via `MatusDebounce`. Multi-monitor safe: uses `_monitor.activeWorkspace`, never the global focused workspace.

### 7.3 Hover zones (three, non-overlapping)

When `effectiveAutoHide` is active the bar slides via `contentLayout.y: revealTranslateY`. Three `HoverHandler`-equipped zones control reveal:

*   **`topHoverArea`** (z:9999, visible when `hoverZoneActive`) — thin strip at the screen top edge. Height matches `contentArea`'s `topMargin` exactly so it catches the cursor entering from the bezel **without overlapping** the widget area below it — see [gotchas.md §10](../constraints/gotchas.md).
*   **`contentHoverZone`** (`HoverHandler` on `contentLayout`) — covers the widget area. Maintains `reveal = true` while the cursor is over the bar content. Lives on the sliding `contentLayout` (its `y` tracks `revealTranslateY`) so it follows the content during the slide animation, keeping hover aligned with the visible widgets.
*   **`bottomHoverArea`** (z:9999, visible when `hoverZoneActive && reveal`) — buffer below the bar content, `height = Theming.barHeight * 2`. Prevents the bar from snapping closed when the cursor drifts slightly past the content edge during interaction. Only armed once the bar is already revealed.

`topHoverArea` and `contentArea` are **adjacent** (y=0 → topMargin, then topMargin onward); the cursor transitions from edge trigger to content hold with no gap and no overlap. `bottomHoverArea` only exists once revealed, so it cannot shadow the edge trigger.

**Reveal formula:**

```qml
reveal: !effectiveAutoHide
     || (hoverZoneActive && (topHoverZone.hovered || contentHoverZone.hovered || bottomHoverZone.hovered))
     || MatusOverlays.activePopups > 0
```

### 7.4 Input mask gating

The unified shell's `mask: Region` is a union of hitboxes. Region tracks item geometry regardless of `visible`, so each hitbox uses explicit ternary gating (see [§6.1](#61-unified-shell-surface-modulesunifiedshell)):

| Region hitbox | Gating condition |
|---------------|------------------|
| `hoverHitbox` (top edge) | `hoverZoneActive && MatusOverlays.activePopups === 0` |
| `contentHitbox` (widgets) | `!effectiveAutoHide \|\| reveal` |
| `bottomHoverHitbox` (buffer) | `hoverZoneActive && reveal && MatusOverlays.activePopups === 0` |

The hover hitboxes add `activePopups === 0` so that when a popup (tray menu, Control Center) is open, clicks pass through to it instead of being absorbed by the bar hover zones. `contentHitbox` is ungated by popups so bar widgets stay clickable while a popup is open.

---

## 8. Configuration Schema

| Config Key | Type | Default | Mode Constraint | Description |
|---|---|---|---|---|
| `barMode` | `string` | `"float"` | — | Layout mode (`"float"` = floating capsule, `"connected"` = merges with frame ring) |
| `barFloatStyle` | `string` | `"free"` | Float | Floating bar variant (`"free"` = continuous capsule, `"isolated"` = independent islands) |
| `barConnectedShape` | `string` | `"hugging"` | Connected | Bar silhouette in connected mode (`"waterdrop"` / `"hugging"`) |
| `barHeight` | `int` | `40` | — | Core bar inner height |
| `barPillHeight` | `int` | `32` | — | Bar widget pill inner height |
| `barIconButtonSize` | `int` | `30` | — | Standalone bar icon button diameter |
| `barWidth` | `int` | `88` | Float (Free), Connected/Waterdrop | Bar width as % of screen |
| `barFloatTopMargin` | `int` | `16` | Float | Outer top margin |
| `barFloatSideMargin` | `int` | `16` | Float (Isolated) | Outer side margin between islands and screen edges |
| `barFloatBottomMargin`| `int` | `0` | Float | Gap between bar and windows |
| `barFloatRadius` | `int` | `16` | Float | Corner rounding radius |
| `barGroupStyle` | `string` | `"pills"` | — | Widget group mode (`"pills"` = each widget its own floating pill, `"segmented"` = ChromeOS-style fusion with flattened seams, `"none"` = bare) — see §2.5 |
| `barGroupColor` | `string` | `"primaryContainer"` | — | Default/unified color role behind widget-group chrome (`surfaceContainer*` tiers, `surfaceVariant`, `primaryContainer`, `secondaryContainer`, `tertiaryContainer`) |
| `barUnifyGroupColors` | `bool` | `true` | — | When true, `barGroupColor` applies to all sections; when false, per-section colors are used |
| `barLeftGroupColor` | `string` | `"primaryContainer"` | Unify=false | Color role behind left section widget group pills |
| `barMiddleGroupColor` | `string` | `"primaryContainer"` | Unify=false | Color role behind middle section widget group pills |
| `barRightGroupColor` | `string` | `"primaryContainer"` | Unify=false | Color role behind right section widget group pills |
| `barGroupPillSpacing` | `int` | `6` | Pills | Inter-widget spacing in pills mode |
| `barGroupNoneSpacing` | `int` | `4` | None | Inter-widget spacing in unstyled mode |
| `wsStyle` | `string` | `"material"` | — | Workspace indicator style (`"gnome"` / `"material"`) |
| `widgets.clock.format` | `string` | `"hh:mm"` | — | Clock time format preset (`"hh:mm"` = 24h, `"h:mm ap"` = 12h am/pm, `"h:mm AP"` = 12h AM/PM) |
| `widgets.clock.showDate` | `bool` | `true` | — | Show the date string before the time in the clock widget |
| `widgets.clock.style` | `string` | `"material"` | — | Clock widget form (`"text"` = plain, `"material"` = end4-style pill form, `"pixel"` = Google Pixel style overlapping Titan One digits) |
| `widgets.clock.pillSide` | `string` | `"left"` | Material | Side of the time pill relative to the date (`"left"`/`"right"`) |
| `widgets.monitors.*` | `—` | — | — | System monitor options (`showCpu`, `showMemory`, `showTemp`, `showGpu`, `showGpuTemp`, `gpuSelection`, `showValue`, `ringStyle`, `*WarningThreshold`) |
| `widgets.tray.compact` | `bool` | `true` | — | Hide tray icons behind toggle arrow |
| `widgets.tray.clickExpand` | `bool` | `false` | — | Expand tray on click instead of hover, compact mode only |
| `widgets.tray.iconStyle` | `int` | `0` | — | Tray icon style (0=Normal, 1=Tint, 2=Monochrome) |
| `widgets.audioVisualiser.pillWidth` | `int` | `104` | — | Visualiser slot width |
| `widgets.audioVisualiser.pillGain` | `real` | `2.0` | — | Visualiser pill bar gain |
| `screenCornerMode`    | `int`  | `2`     | — | Bezel rounding mode (0=Off, 1=Always, 2=Auto) |
| `screenCornerRadius`  | `int`  | `23`    | — | Bezel curve radius |
| `dockEnabled`         | `bool` | `true`  | — | Show/hide the dock widget |
| `dockPinned`          | `bool` | `false` | — | Keep dock always visible (not reveal-on-hover) |
| `dockPinnedApps`      | `var`  | `[…]`   | — | List of pinned app desktop IDs |
| `dockIconStyle`       | `int`  | `0`     | — | Dock icon style (0=Normal, 1=Tint, 2=Monochrome) |
| `popoutMode`         | `string` | `"connected"` | — | Widget popout mode (`"float"` = popouts float below bar, `"connected"` = popouts emerge from bar edge) |
| `blurEnabled`         | `bool` | `true`  | — | Hyprland blur on matushell layer surfaces |
| `barAutoHide`         | `string` | `"smart"` | — | Bar auto-hide mode (`"off"` = always visible, `"always"` = slide up and reveal on hover, `"smart"` = hide only when a window/special workspace is present) |
