# Status Bar & Panels Architecture
`Keywords: bar, hugging mode, flat mode, PanelWindow, dynamic widgets, widgets, layout, anchoring, panel position, system tray`

The Status Bar is Matushell's root shell window (`PanelWindow`, `WlrLayershell.namespace: "matushell:bar"`). It governs screen layouts, dynamic widget positioning, and dictates the layout positioning and animations of secondary sub-panels.

---

## 1. Bar Geometry & Shape Modes

The status bar window surface itself is transparent (`PanelWindow.color: "transparent"`). Visual boundaries and colors are drawn by internal QML components depending on the active mode (`MatusConfig.barMode`):

### 1.1 Flat Mode (`barMode = "flat"`)
*   **Aesthetic:** Floating, centered capsule.
*   **Dimensions:** Width is a percentage of screen width (`barWidth`, 50-100%). Top margin (`barFlatTopMargin`) and bottom margin (`barFlatBottomMargin`) create gaps around the bar.
*   **Exclusive Zone:** Configured as `_contentHeight + topMargin + bottomMargin`. Windows tile below the bar's bottom margin.

### 1.2 Hugging Mode (`barMode = "hugging"`)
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

### 2.3 Reference Injector (`wireWidgetProps`)
To avoid coupling widgets to services or parent windows, properties are injected dynamically on widget load using name reflection:
```qml
function wireWidgetProps(widget, widgetId) {
    if (widgetId === "controlCenterToggle" && widget.controlCenter !== undefined)
        widget.controlCenter = controlCenter;
}
```

---

## 3. Sub-Panel Layout & Relative Anchoring

Secondary panels (like `ControlCenter`, `NotificationPanel`, `MediaPlayer`, and `PowerProfile`) calculate their horizontal screen alignment reactively based on which bar layout section contains their toggle widget. This logic is centralized in the `MatusAnchoredOverlay` component (see [components.md section 3.5](../ui/components.md)) — panels no longer implement it inline.

### 3.1 Anchor Calculation
When a panel opens, it determines its target bar section (`"left"`, `"middle"`, or `"right"`) via `getSectionForWidget(toggleId)`. It then sets its window's `WlrLayershell.margins.left` by calling:
```qml
function getSectionAnchorX(section, panelWidth, overshootBuffer) {
    var barW = _isFlat ? (width * MatusConfig.barWidth / 100) : width;
    var barLeft = _isFlat ? ((width - barW) / 2) : 0;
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

Both flat and hugging bar modes cast a `MultiEffect` drop shadow (`shadowBlur: 1.0`, `shadowColor: Qt.rgba(0, 0, 0, 0.5)`) from their composited shape groups. The bar shapes are drawn **fully opaque** (`Theming.surface`) inside an `Item` with `layer.enabled: true` + `layer.effect: MultiEffect`, then `opacity: MatusConfig.baseTransparency` is applied to the outer wrapper — the same self-masking pattern used by panels (see `docs/ui/advanced-masking.md`).

*   **Hugging mode:** The main `Rectangle` + two `RoundCorner` jelly-drops are grouped inside a single `huggingBgGroup` Item so the shadow wraps the entire silhouette (bar + curves) as one unit.
*   **Flat mode:** The flat `Rectangle` has its own `layer.effect` shadow.
*   **Mask expansion:** The click-through `mask: Region` is expanded by 10px on all sides (`+10` on width/height/x/y) so the shadow region doesn't intercept clicks meant for windows below.
*   **Window height:** `implicitHeight` includes `+20` to accommodate the shadow bleed below the bar without clipping.

---

## 4. Sub-Panel Lifecycle Management

*   **Always-Instantiated (Persistent):** Panels whose services run in QML or update reactively (`ControlCenter`, `NotificationPanel`, `NotificationPopups`, `PowerProfile`) are loaded at boot. They run a brief show/hide cycle in `Component.onCompleted` to pre-register their surfaces with the compositor. This pre-registration is now centralized in `MatusAnchoredOverlay.Component.onCompleted` — panels using `MatusAnchoredOverlay` inherit it automatically.
*   **Lazy-Loaded (On-Demand):** Heavy panels accessed rarely (`Settings`, `PowerMenu`) use a `Loader` with `active: false` and a `_pendingToggle` timer (100ms) to ensure smooth transitions and quick boot times.

---

## 5. Screen Corners & Frame (Bezel Simulation)
Separate from the bar's hugging mode, Matushell simulates physical hardware bezels using two overlays:

### 5.1 Screen Corners (`Modules/ScreenCorners/`)
Spawns overlay `PanelWindow`s at all four screen corners to simulate rounded hardware corners.
*   **Modes (`screenCornerMode`):** 0 (Off), 1 (Always visible), 2 (Auto - hidden automatically when any window is fullscreen).

### 5.2 Screen Frame (`Modules/ScreenFrame/`)
Draws a border ring around the entire physical screen edge, acting as a monitor bezel.
*   **Rendering:** Uses a single full-screen `PanelWindow` per monitor. A `MultiEffect` with `maskInverted: true` cuts a transparent hole in the middle, leaving only the solid `Theming.surfaceContainer` border ring visible.
*   **Containment Pattern:** Rather than using complex 4-edge exclusive zones, the Frame acts purely as a visual overlay (`WlrLayer.Overlay`). To prevent the Bar and Drawers from overlapping the Frame bezel, both the `Bar` and `Drawers` apply an internal `_frameInset` margin equivalent to the frame thickness. This visually pushes the shell components inside the frame, while application windows natively slide behind the frame at the left/right/bottom edges.

---

## 6. Configuration Schema

| Config Key | Type | Default | Mode Constraint | Description |
|---|---|---|---|---|
| `barMode` | `string` | `"flat"` | — | Layout shape mode (`"flat"` / `"hugging"`) |
| `barHeight` | `int` | `36` | — | Core bar inner height |
| `barWidth` | `int` | `100` | Flat | Bar width as % of screen |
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
| `dockEnabled`         | `bool` | `true`  | — | Show/hide the dock widget |
| `dockPinned`          | `bool` | `false` | — | Keep dock always visible (not reveal-on-hover) |
| `dockPinnedApps`      | `var`  | `[…]`   | — | List of pinned app desktop IDs |
| `dockIconStyle`       | `int`  | `0`     | — | Dock icon style (0=Normal, 1=Tint, 2=Monochrome) |
| `connectedOverlay`   | `bool` | `false` | — | Connected overlay mode (panels merge with bar edge) |
| `blurEnabled`         | `bool` | `true`  | — | Hyprland blur on matushell layer surfaces |
