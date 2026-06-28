# Status Bar & Panels Architecture
`Keywords: bar, hugging mode, flat mode, waterdrop mode, PanelWindow, dynamic widgets, widgets, layout, anchoring, panel position, system tray`

The Status Bar is Matushell's root shell window (`PanelWindow`, `WlrLayershell.namespace: "matushell:bar"`). It governs screen layouts, dynamic widget positioning, and dictates the layout positioning and animations of secondary sub-panels.

---

## 1. Bar Geometry & Shape Modes

The status bar window surface itself is transparent (`PanelWindow.color: "transparent"`). Visual boundaries and colors are drawn by internal QML components depending on the active mode (`MatusConfig.barMode`):

### 1.1 Flat Mode (`barMode = "flat"`)
*   **Aesthetic:** Floating, centered capsule.
*   **Dimensions:** Width is a percentage of screen width (`barWidth`, 50-100%). Top margin (`barFlatTopMargin`) and bottom margin (`barFlatBottomMargin`) create gaps around the bar.
*   **Exclusive Zone:** Configured as `_contentHeight + topMargin + bottomMargin`. Windows tile below the bar's bottom margin.

### 1.2 Waterdrop Mode (`barMode = "waterdrop"`) *(Default)*
*   **Aesthetic:** Centered pill flush with the top bezel, with concave bridging corners that blend into the screen edge.
*   **Dimensions:** Same centered-percentage width as flat mode (`barWidth`). The pill's radius is half its height. A flattener rectangle covers the top half so it connects seamlessly to the top bezel.
*   **Corner Corners:** Two `RoundCorner` shapes (`TopRight` on the left, `TopLeft` on the right) sit outside the pill edges to create concave swoops bridging the pill to the bezel.
*   **Layout:** Treated as a floating layout (`_isFloatingLayout = _isFlat || _isWaterdrop`) — widget content and panel anchoring calculations are shared with flat mode.

### 1.3 Hugging Mode (`barMode = "hugging"`)
*   **Aesthetic:** Seamless full-width bar with smooth screen-edge transitions.
*   **Corner Curves:** Quarter-circle `RoundCorner` shapes (rendered using `Shape.CurveRenderer` for anti-aliasing) are placed in a bottom bulge matching `barHuggingStrength` (0–120px) to curve into the screen edges.
*   **Exclusive Zone:** Set to `_contentHeight` only. Client windows tile directly behind the corner curves.

---

## 2. Dynamic Widget Layout Engine

Widgets are represented by ID strings (e.g., `"clock"`, `"controlCenterToggle"`) stored in layout arrays inside `MatusConfig` (`barLeftLayout`, `barMiddleLayout`, `barRightLayout`).

### 2.1 File Resolution
Layout strings are dynamically mapped to widget source URLs inside `Bar.qml`:
```qml
function getWidgetUrl(widgetId) {
    var formatted = widgetId.charAt(0).toUpperCase() + widgetId.slice(1);
    return Qt.resolvedUrl("Widgets/" + formatted + ".qml");
}
```

### 2.2 Visibility & Hardware Guards
Widgets that require specific hardware are conditionally bypassed using `isWidgetVisible(widgetId)` inside the Loader's `active` property to prevent instantiating dead widgets:
*   `powerProfileToggle` → Bypassed if `!MatusBatteryService.isPresent && !MatusPowerProfileService.available`.

### 2.3 Widget Decoupling via `MatusOverlays`
Bar widgets do not hold direct references to panels or services. Instead, toggle widgets call signals on the `MatusOverlays` singleton (e.g. `MatusOverlays.toggleControlCenter()`), and the bar root routes each signal to the corresponding panel instance via `Connections`. See [components.md §8](../ui/components.md) for the full signal list.

---

## 3. Sub-Panel Layout & Relative Anchoring

Secondary panels (like `ControlCenter`, `NotificationPanel`, `MediaPlayer`, and `PowerProfile`) calculate their horizontal screen alignment reactively based on which bar layout section contains their toggle widget. This logic is centralized in the `MatusAnchoredOverlay` component (see [components.md section 3.5](../ui/components.md)) — panels no longer implement it inline.

### 3.1 Anchor Calculation
When a panel opens, it determines its target bar section (`"left"`, `"middle"`, or `"right"`) via `getSectionForWidget(toggleId)`. It then sets its window's `WlrLayershell.margins.left` by calling:
```qml
function getSectionAnchorX(section, panelWidth, overshootBuffer) {
    var barW = _isFloatingLayout ? (width * MatusConfig.barWidth / 100) : width;
    var barLeft = (_isFloatingLayout ? ((width - barW) / 2) : 0) + _frameInset;
    var contentLeft = barLeft + Theming.barPadding;
    var contentRight = barLeft + barW - Theming.barPadding;
    var contentCenter = barLeft + barW / 2;

    if (section === "right")
        return Math.max(Theming.barPadding, contentRight - panelWidth - overshootBuffer);
    else if (section === "middle")
        return Math.max(Theming.barPadding, contentCenter - panelWidth / 2 - overshootBuffer);
    else
        return contentLeft;
}
```

### 3.2 Flat Bar Insets & Connected Mode
When a panel is in `connectedMode` and anchored to a flat bar (which does not touch the screen edges and has rounded bottom corners), simply anchoring to the screen edge or the physical bar edge will cause visual overlapping with the bar's curved corners, leaving an ugly gap where the desktop shows through.

*   **Flat Safe Margin:** To solve this, `MatusAnchoredOverlay` dynamically forces an inset margin (`barLeft + MatusConfig.barFlatRadius`). This ensures the panel connects seamlessly to the purely flat horizontal segment of the bar, avoiding the corner curves entirely. 
*   **Forced Double Blobs:** Because this safe margin forces the panel inward and away from the screen edge, flat bar connected panels *always* render concave blobs on both their left and right sides (acting like `middle` anchored panels geometrically) to smoothly bridge the bar and the panel.

### 3.3 Overshoot Direction Adjustment
Panels adjust their visual layouts to prevent bounce animations from clipping off-screen. This is handled internally by `MatusAnchoredOverlay` using `_overshootBuffer` (sourced from `Theming.panelOvershootBuffer`):

| Section | `transformOrigin` | Bounce Direction | Overshoot Buffer |
|---|---|---|---|
| **Right** | `Item.TopRight` | Left-to-Right | Left side of panel content |
| **Left** | `Item.TopLeft` | Right-to-Left | Right side of panel content |
| **Middle** | `Item.Top` | Center-outwards | Both sides of panel content |

---

## 4. Bar Shadow Rendering

All three bar modes (flat, waterdrop, hugging) cast a `MultiEffect` drop shadow from their composited shape groups. The bar shapes are drawn **fully opaque** inside an `Item` with `layer.enabled: true` + `layer.effect: barShadowEffect`, then `opacity: MatusConfig.baseTransparency` is applied to the unified background wrapper — the same self-masking pattern used by panels (see `docs/ui/advanced-masking.md`).

**Bar backgrounds are now rendered on the unified ScreenFrame surface** (see section 6.1), not inside the Bar PanelWindow. The Bar window contains only interactive content (widgets, hover areas). The shadow and shape rendering described below lives in `Modules/ScreenFrame/ScreenFrame.qml`.

*   **Hugging mode:** The main `Rectangle` + two `RoundCorner` jelly-drops are grouped inside a single `huggingBgGroup` Item so the shadow wraps the entire silhouette (bar + curves) as one unit.
*   **Waterdrop mode:** The pill `Rectangle` + flattener + two `RoundCorner` swoops are grouped inside `waterdropBgGroup` for the same unified shadow.
*   **Flat mode:** The flat `Rectangle` has its own `layer.effect` shadow.
*   **Mask expansion:** The click-through `mask: Region` on the Bar window is expanded by `_shadowBuffer` (10px) on all sides so the shadow region doesn't intercept clicks meant for windows below.
*   **Window height:** `implicitHeight` includes `_shadowBufferSize` (20px) to accommodate the shadow bleed below the bar without clipping.

---

## 5. Sub-Panel Lifecycle Management

*   **Always-Instantiated (Persistent):** `ControlCenter` and `NotificationPopups`. ControlCenter is kept direct-instantiated for compositor surface pre-registration; NotificationPopups is a reactive plain `PanelWindow` (visibility bound to `MatusNotificationService.popups.length`). All services either references are already bootstrapped by OSD and bar widgets.
*   **Lazy-Loaded (On-Demand):** Panels accessed on-demand (`Settings`, `PowerMenu`, `NotificationPanel`, `PowerProfile`, `MediaPlayer`) use the `MatusLazyLoader` component (`Components/Overlays/MatusLazyLoader.qml`) with `active: false` and an internal `_pendingToggle` timer (100ms) to ensure smooth transitions and quick boot times.

---

## 6. Screen Corners & Unified Shell Surface (Bezel Simulation)

Matushell simulates physical hardware bezels and rounded corners using overlay surfaces. The unified shell surface (`matushell:shell`) acts as the **single background surface** for the bar, dock, and frame ring, ensuring seamless Hyprland blur across all shell backgrounds.

### 6.1 Unified Shell Surface (`Modules/UnifiedShell/`)

A single `PanelWindow` per monitor (`matushell:shell`, `WlrLayer.Overlay`, `ExclusionMode.Ignore`) hosts all shell backgrounds and interactive content on one Wayland surface:

1. **Frame ring** (`ScreenFrameContent`, z:1) — `MultiEffect` with `maskInverted: true` cuts a rounded-rect hole in a `surfaceContainer` fill, leaving the border ring. Thickness animates to 0 on fullscreen and ramps back on bar/dock hover.
2. **Bar backgrounds** (`ScreenFrameContent`, z:1) — all 3 bar modes (flat/waterdrop/hugging) with shadows. Positioned via `MatusOverlays.barContent` property references (`_contentHeight`, `_revealTranslateY`, etc.).
3. **Dock background** (`ScreenFrameContent`, z:1) — dynamic island shape synced from `drawersContentLoader.item` (`islandWidth`, `islandHeight`).
4. **Bar content** (`BarContent`, z:2) — widgets, hover areas, sub-panel launchers, shortcuts. Single instance, gated to primary screen via `Loader { active: modelData === barScreen }`.
5. **Drawers content** (`DrawersContent`, z:3) — dock + launcher + shortcuts. Single instance, gated to primary screen. Stacked above bar so launcher click-catcher intercepts clicks with z-priority.

**Why unified:** Each `PanelWindow` is a separate Wayland surface. Hyprland blurs surfaces independently. When bar and dock backgrounds lived on separate surfaces, blur created visible seams at boundaries. One surface = one blur sample = seamless result.

**Input mask:** The panel's `mask: Region` is a union of interactive hitboxes (`BarContent.hoverHitbox`, `.contentHitbox`, `DrawersContent.launcherHitbox`, `.dockHitbox`). Everything else passes through to windows below.

**Keyboard focus:** `WlrLayershell.keyboardFocus` binds to `DrawersContent.needsKeyboardFocus` — goes `Exclusive` when the launcher needs text input, `None` otherwise.

**Space reservation:** `ExclusionMode.Ignore` means the unified panel cannot reserve screen edge space itself. `ReservationWindows.qml` uses `Variants` over all screens, spawning **four edge-anchored `PanelWindow`s per screen** (`matushell:reservation`, `WlrLayer.Top`, `ExclusionMode.Normal`, empty `mask: Region`). Each edge's `exclusiveZone`:
- **Left / Right:** `frameZone` — frame ring thickness (`screenFrameThickness`) when the ring is visible, else `-1`.
- **Top:** `max(frameZone, barZone)` — frame reserves its strip; the bar adds its taller zone on the primary screen only.
- **Bottom:** `max(frameZone, dockZone)` — frame reserves its strip; the dock adds its zone on the primary screen only.

`frameZone` mirrors `ScreenFrameContent.frameRingVisible` per screen: it is `screenFrameThickness` when `barMode === "connected"` and the ring isn't fullscreen-hidden (`screenFrameMode !== 2 || !fullscreen`), otherwise `-1`. Bar/dock contributions (`BarContent.barReservationZone`, `DrawersContent.dockReservationZone`) apply only on the primary screen (`Quickshell.screens[0]`), matching the bar/dock gating. In flat/float mode `frameZone` is always `-1`, so left/right retract and top/bottom collapse to the existing bar/dock zones — zero behavior change.

**Layer strategy:**
- Unified shell: `WlrLayer.Overlay` — above all windows, hosts both content and backgrounds.
- Reservation: `WlrLayer.Top` — below Overlay, claims edge space for tiling.
- Screen corners: `WlrLayer.Overlay` — independent corner-rounding overlays.
- Hyprland blur on `^matushell:.*` only. Some namespaces (`screencorners`, `reservation`, sub-panels) have `blur = false`.

**Fullscreen behavior:** `ScreenFrameContent.fullscreen` watches active toplevels via `MatusOverlays.isMonitorFullscreen`. Frame thickness and corner radius animate to 0, restoring on bar/dock hover.

### 6.2 Screen Corners (`Modules/ScreenCorners/`)

Spawns overlay `PanelWindow`s at all four screen corners to simulate rounded hardware corners. Used independently when `screenFrameMode = 0` (frame off) but `screenCornerMode` is on.
- **Modes (`screenCornerMode`):** 0 (Off), 1 (Always visible), 2 (Auto — hidden when any window is fullscreen).

---

## 7. Configuration Schema

| Config Key | Type | Default | Mode Constraint | Description |
|---|---|---|---|---|
| `barMode` | `string` | `"waterdrop"` | — | Layout shape mode (`"flat"` / `"waterdrop"` / `"hugging"`) |
| `barHeight` | `int` | `36` | — | Core bar inner height |
| `barWidth` | `int` | `60` | Flat, Waterdrop | Bar width as % of screen |
| `barFlatTopMargin` | `int` | `0` | Flat | Outer top margin |
| `barFlatBottomMargin`| `int` | `0` | Flat | Gap between bar and windows |
| `barFlatRadius` | `int` | `0` | Flat | Corner rounding radius |
| `barHuggingStrength` | `int` | `25` | Hugging | Corner curve size |
| `wsPillShape` | `string` | `"pill"` | `"none"`, `"pill"`, `"waterdrop"` | Shape of the background on workspace pills |
| `wsPillPad` | `int` | `16` | — | Spacing inside workspace pills |
| `barTrayCompact` | `bool` | `true` | — | Hide tray icons behind toggle arrow |
| `barTrayClickExpand` | `bool` | `false` | — | Expand tray on click instead of hover (compact mode only) |
| `barTrayIconStyle` | `int` | `0` | — | Tray icon style (0=Normal, 1=Tint, 2=Monochrome) |
| `screenCornerMode`    | `int`  | `2`     | — | Bezel rounding mode (0=Off, 1=Always, 2=Auto) |
| `screenCornerRadius`  | `int`  | `23`    | — | Bezel curve radius |
| `screenFrameContainBar` | `bool` | `true` | — | Frame visually wraps bar (hugging mode extends to screen edge) |
| `dockEnabled`         | `bool` | `true`  | — | Show/hide the dock widget |
| `dockPinned`          | `bool` | `false` | — | Keep dock always visible (not reveal-on-hover) |
| `dockPinnedApps`      | `var`  | `[…]`   | — | List of pinned app desktop IDs |
| `dockIconStyle`       | `int`  | `0`     | — | Dock icon style (0=Normal, 1=Tint, 2=Monochrome) |
| `connectedOverlay`   | `bool` | `false` | — | Connected overlay mode (panels merge with bar edge) |
| `blurEnabled`         | `bool` | `true`  | — | Hyprland blur on matushell layer surfaces |
