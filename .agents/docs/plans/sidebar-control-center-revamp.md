<!--
Agent Navigation Card:
- Domain: Control Center Revamp — Sidebar Surface & ii-p3drovfx Android-Style Control Center Port
- Primary Code Locations: quickshell/Modules/Bar/Sidebar/, quickshell/Modules/UnifiedShell/, quickshell/Core/MatusConfig.qml, quickshell/Core/MatusOverlays.qml, quickshell/Modules/Bar/Popout/ControlCenter/
- Key Symbols: Sidebar, SidebarBackground, AndroidQuickPanel, QuickToggleEditController, QuickToggleCatalog, QuickToggleLayout, QuickToggleResize, EditableQuickToggleItem, QuickToggleResizeHandle, MatusOverlays.activeOverlay, MatusOverlays.activePopups
- Related Docs: ../architecture/bar-panels.md, ../architecture/bar-popouts.md, ../architecture/unified-shell.md, ../constraints/performance.md, ../constraints/gotchas.md, ../ui/design-tokens.md, ../ui/motion-and-shapes.md
- Relevant Skills: code-structure, frontend-design, code-convention, code-review
-->

# Control Center Revamp: Sidebar Surface & Android-Style Dashboard Plan

> **Status: Complete — All phases 1-6 implemented and verified clean.**
> **Current chrome note:** Sidebar backgrounds now feed the shared `BlobField`; the `MatusConcavedRect` sidebar instructions below describe the pre-migration design. That component is retained only for static Hub chrome, and both `WallpaperFloatingBar.qml` and `HubDockIllustrator.qml` use its single-path silhouette, which remains continuous during `HubBentoGrid` hover scaling.
> **Goal:** Transform the Control Center from a `BarPopout` anchored to the top/bottom bar into an independent, edge-docked **Sidebar** sliding in from the right edge of the screen inside the unified `matushell:shell` surface. Simultaneously, replace the legacy Control Center content tree with a faithful port of `ii-p3drovfx`'s **Android-Style Right Sidebar Dashboard** (fixed sliders, bin-packed 4-column flickable grid, live drag-to-reorder, interactive corner resize handles, unused toggle tray, and in-sidebar detail dialogs), omitting notifications, calendar, and pomodoro.

---

## 0. Pre-Flight & Agent Instructions (Mandatory Before Any Phase)

> **STOP. Read this section before executing any phase. The codebase is the single source of truth.**

1. **Baseline & Git Verification:**
   - Run `git status` and ensure the working tree is clean or changes are intentionally staged.
   - Run `git rev-parse --abbrev-ref HEAD` to ensure you are on the intended feature branch (e.g. `feat/sidebar-control-center`).
2. **Mandatory Skills to Load:**
   - `.agents/skills/code-structure/SKILL.md`: Sits under `quickshell/Modules/Bar/Sidebar/`. Enforce domain boundaries.
   - `.agents/skills/frontend-design/SKILL.md`: Enforce M3 Expressive tokens, surface color tiers, variable font weights, and multipliers (`Theming.paddingMultiplier`, `Theming.radiusMultiplier`, etc.).
   - `.agents/skills/code-convention/SKILL.md`: **Authoritative** style rules: `_` prefix for internal state, clean building-block comments, separation of concerns, no duplicated layout dimensions.
   - `.agents/skills/code-review/SKILL.md`: Verify 8ms budget, Wayland input grabbing, and FBO shadow trapping.
3. **Mandatory Constraint Docs:**
   - `.agents/docs/constraints/performance.md`: 8ms single-thread QML frame budget; never use `layer.enabled: true` on resizing items; use `ClippingRectangle` for clipping and reserve `MatusConcavedRect` for static Hub chrome; keep static datasets in JS `.pragma library`.
   - `.agents/docs/constraints/gotchas.md`: §7 layer-once fade discipline (connected = 1, float = `Theming.floatSurfaceOpacity`); §10 hover-sink velocity tracker poison (full-card `MouseArea { hoverEnabled: true }` sink); §11 `activePopups` accounting; §25 ClippingRectangle reallocations.
4. **Tool & Build Discipline:**
   - Everything goes through the root `Makefile`: `make qml-lint` after every phase.
   - Use `make qml-fmt` to format code (never invoke system `qmlformat` directly).
   - Never run `scripts/dev/test-shortcuts.sh` yourself; let the user test interactively.

---

## 1. Locked Architectural Decisions

### 1.1 Sidebar Shell Contract & Unified Shell Integration
- **Single Window (`matushell:shell`):** The sidebar MUST NOT create a separate `PanelWindow`. It lives inside the existing `matushell:shell` fullscreen surface:
  - **`z1` Background (`SidebarBackground.qml` in `ShellBackgrounds.qml`):** Drawn inside the single GPU blur and drop-shadow layer pass, sharing compositor blur with the frame ring and status bar.
  - **`z3` Interactive Content (`Sidebar.qml` in `ShellOverlays.qml`):** Hosts the sliding curtain/rigid translation container, click-outside scrim, and the interactive control center grid.
  - **Input Masking (`ShellMask.qml`):** When open (`activePopups > 0`), the unified window mask becomes full-screen (`null`) so the outside click scrim intercepts clicks to dismiss. When closed, input passes through completely to applications below.
- **Bar-Mode Awareness:**
  The sidebar dynamically evaluates `MatusConfig.bar.mode` to select its silhouette:
  ```qml
  readonly property string effectiveMode: {
      if (MatusConfig.bar.mode === "waterdrop")
          return "waterdrop"
      if (MatusConfig.bar.mode === "connected")
          return "hugging"
      return "float"
  }
  ```
  - **`float`:** Detached floating card taking full height minus screen margin clearances (`Theming.barPadding`, `frameInset`, and bar thickness if a horizontal bar is present). Uses `Theming.radiusLg` and independent drop shadow.
  - **`waterdrop`:** Emerges from the right bezel as an organic capsule fused to the right screen bezel / frame ring, with concave fillets at the top-right and bottom-right junction points.
  - **`hugging`:** Fuses flush with the right screen edge / frame ring with concave flare fillets (`MatusConcavedRect`) on the top-left and bottom-left corners.
- **Chrome Fade & Color:**
  - `chromeColor`: `barConnected ? Theming.connectedSurface : Theming.surface`.
  - `chromeOpacity`: `(overlay.isConnected && barConnected) ? 1 : Theming.floatSurfaceOpacity` (faded once by the `shellBackground` layer to prevent 1px junction line double-blending).

### 1.2 Android-Style Dashboard Scope & Exclusions
- **Exclusions (Locked):**
  - **NO Notification list / center group.**
  - **NO Pomodoro timer.**
  - **NO Calendar month grid / agenda.**
- **Inclusions (Strict Android Style from `ii-p3drovfx`):**
  - **Header Row:** User avatar (`MatusFaceService`), username/uptime (`MatusSystemService`), Edit Mode toggle button (✎), lock screen trigger, and power menu trigger.
  - **Fixed Top Sliders:** Brightness (`MatusDisplayService`), Volume Sink (`MatusAudioService`), and Microphone Source (`MatusAudioService`) using the Android pill-slider track.
  - **4-Column Multi-Page Flickable Grid:** Powered by the ported `QuickToggleLayout.js` bin-packing engine with horizontal snap animations and dot indicators.
  - **Live Edit Mode State Machine:** Drag-and-drop reordering with hysteresis (0.25) and reflow animation; edge-drag page scrolling; sliding drawer for unused toggles.
  - **Corner Resize Handles (`QuickToggleResizeHandle.qml`):** Live geometry morphing between supported footprints (`1x1`, `2x1`, `2x2`, `4x2`).
  - **In-Sidebar Detail Dialogs:** Floating detail modals over the sidebar for Wi-Fi networks (with password input), Bluetooth devices (pairing/connect), and Audio device sink/source selection.
- **Matushell Standards:**
  - Every label uses `MatusText` — never bare `Text`.
  - Every icon uses `MatusIcon` — never bare font icons.
  - Variable-axis weights, token multipliers (`Theming.paddingMultiplier`, `Theming.radiusMultiplier`), and semantic motion tokens (`MatusMotion`).
  - `_` prefixes for private/internal properties and helper functions.

---

## 2. Directory Layout & File Structure

New and modified files across the 6 phases:

```
quickshell/
├── Core/
│   ├── MatusConfig.qml                      # Add sidebar configuration & JSON layout adapter
│   └── MatusOverlays.qml                    # Route toggleControlCenter to Sidebar
├── Modules/
│   ├── Bar/
│   │   ├── Popout/
│   │   │   └── ControlCenter/               # Deprecated & removed in Phase 6
│   │   └── Sidebar/                         # NEW Sidebar Module
│   │       ├── Sidebar.qml                  # Overlay host: slide translation, scrim, key focus
│   │       ├── SidebarBackground.qml        # Background silhouette in ShellBackgrounds (z1)
│   │       ├── SidebarContent.qml           # Main content container: header, sliders, grid, dialogs
│   │       ├── SidebarHeader.qml            # User avatar, username, uptime, edit button, actions
│   │       ├── AndroidGrid/                 # Android Quick Panel Engine
│   │       │   ├── QuickToggleCatalog.js    # Declarative footprint limits & default registry
│   │       │   ├── QuickToggleLayout.js     # Shelf 2D bin-packing algorithm & row metrics
│   │       │   ├── QuickToggleResize.js     # Interpolation math & candidate hysteresis snapping
│   │       │   ├── QuickToggleEditController.qml # Reorder & resize transaction state machine
│   │       │   ├── QuickToggleResizeHandle.qml   # Bottom-right corner arc SVG/Shape grip
│   │       │   ├── EditableQuickToggleItem.qml   # Edit overlay for gestures & drag handles
│   │       │   ├── AndroidQuickPanel.qml    # Multi-page Flickable grid & unused toggle drawer
│   │       │   ├── AndroidToggleDelegateChooser.qml # Maps toggle type to QML component
│   │       │   ├── AndroidSliderWidgetBase.qml      # Pill track slider base
│   │       │   └── AndroidQuickToggleButton.qml     # Morphing tile base (1x1, 2x1, 2x2, 4x2)
│   │       ├── Toggles/                     # Individual service-backed toggles
│   │       │   ├── NetworkToggle.qml        # Wi-Fi toggle + dialog trigger
│   │       │   ├── BluetoothToggle.qml      # Bluetooth toggle + dialog trigger
│   │       │   ├── AudioSliderToggle.qml    # Output volume slider + mixer trigger
│   │       │   ├── MicSliderToggle.qml      # Input volume slider
│   │       │   ├── BrightnessSliderToggle.qml # Display brightness slider
│   │       │   ├── NightLightToggle.qml     # Night light color temp toggle
│   │       │   ├── IdleInhibitorToggle.qml  # Keep awake / coffee toggle
│   │       │   ├── DndToggle.qml            # Do Not Disturb toggle
│   │       │   ├── GameModeToggle.qml       # Game mode toggle
│   │       │   ├── ScreenSnipToggle.qml     # Screen capture trigger
│   │       │   ├── ScreenRecordToggle.qml   # Screen recorder trigger
│   │       │   ├── PowerProfileToggle.qml   # Power profile 3-way toggle
│   │       │   ├── ColorPickerToggle.qml    # Loupe color picker trigger
│   │       │   ├── MediaWidgetToggle.qml    # 2x1 / 2x2 MPRIS media player tile
│   │       │   └── SystemResourcesToggle.qml # CPU / RAM / GPU telemetry tile
│   │       └── Dialogs/                     # In-Sidebar Detail Dialogs
│   │           ├── DialogHost.qml           # Floating dialog host overlay inside sidebar
│   │           ├── NetworkDialog.qml        # Wi-Fi list, connect, password popup
│   │           ├── BluetoothDialog.qml      # Paired & available Bluetooth devices
│   │           └── AudioMixerDialog.qml     # PipeWire sink & source output selector
│   └── UnifiedShell/
│       ├── ShellBackgrounds.qml             # Host SidebarBackground at z1
│       ├── ShellOverlays.qml                # Host Sidebar at z3
│       └── ShellMask.qml                    # Add sidebar interactive regions
```

---

## 3. Phase-by-Phase Implementation Plan

### Phase 1: Sidebar Shell Container & Dual-Layer Render Pipeline

**Objective:** Build the new `Sidebar.qml` and `SidebarBackground.qml` components, integrate them into `UnifiedShell`, and establish the two-part render contract.

1. **Create `quickshell/Modules/Bar/Sidebar/SidebarBackground.qml`:**
   - Lives at `z1` inside `ShellBackgrounds.qml`.
   - Binds to `MatusOverlays.activeOverlay` when `activeOverlay.isSidebar === true`.
   - Evaluates `effectiveMode`:
     - `"float"`: Renders `Rectangle { radius: Theming.radiusLg; color: Theming.surface }`.
     - `"waterdrop"`: Renders `MatusConcavedRect` connected to the right edge with top-right and bottom-right fillets (`CornerEnum.BottomRight` at top, `CornerEnum.TopRight` at bottom).
     - `"hugging"`: Renders `MatusConcavedRect` flush with the right screen edge with concave flare fillets on `TopLeft` and `BottomLeft`.
   - Observes layer fade rules: local opacity is `1` for connected/waterdrop (faded once by shell layer) and `Theming.floatSurfaceOpacity` for float.
2. **Create `quickshell/Modules/Bar/Sidebar/Sidebar.qml`:**
   - Lives at `z3` inside `ShellOverlays.qml`.
   - Exports geometry: `bgX`, `bgY`, `bgWidth`, `bgHeight`, `revealProgress`, `effectiveMode`, `isSidebar: true`.
   - Sizing: Width defaults to `460 * Theming.paddingMultiplier / 5` (default ~460px), clamped to screen width.
   - Height: Full screen height minus `frameInset * 2` and bar clearance if a horizontal bar is present.
   - Slide animation: Driven by `revealProgress` (0.0 → 1.0) using `MatusMotion.curveDefaultSpatial` and `MatusMotion.durationDefaultSpatial`.
   - Scrim: Click-outside catcher covering `x: 0, y: 0, width: screen.width - sidebarWidth, height: screen.height` that calls `close()` on click.
   - Keyboard: Handles `Escape` — if an inner detail dialog or edit mode is active, cancels it; otherwise calls `close()`.
3. **Integrate into `UnifiedShell`:**
   - **`ShellBackgrounds.qml`:** Add `SidebarBackground { bar: root.bar }` right after `BarPopoutBackground`.
   - **`ShellOverlays.qml`:** Add `Loader { id: sidebarLoader; sourceComponent: Sidebar { ... } }` registered in `MatusOverlays` with `key: "controlCenter"`, `warm: true`.
   - **`MatusOverlays.qml`:** Direct `toggleControlCenter` to request the sidebar overlay.
4. **Validation:**
   - Pressing the Control Center shortcut or bar toggle opens an empty sliding sidebar from the right.
   - Test in Float, Waterdrop, and Connected bar modes to verify background silhouettes render seamlessly under blur.
   - `make qml-lint` passes.

---

### Phase 2: Android Quick Panel Grid Engine & Edit State Machine

**Objective:** Port the mathematical algorithms and transactional edit controller from `ii-p3drovfx` into Matushell to power the bin-packed tile grid, live drag-to-reorder, and corner resize.

1. **Port JS Libraries (`quickshell/Modules/Bar/Sidebar/AndroidGrid/`):**
   - **`QuickToggleCatalog.js` (`.pragma library`):**
     - Declarative definitions of all supported toggle types.
     - Footprint bounds: `defaultSize: [w, h]`, `minSize: [w, h]`, `maxSize: [w, h]`.
     - Standard categories (`toggles`, `sliders`, `widgets`).
     - Functions: `normalizeSize()`, `normalizePages()`, `isResizable()`, `allTypes()`, `kind()`.
   - **`QuickToggleLayout.js` (`.pragma library`):**
     - Shelf 2D bin-packing algorithm with occupancy matrix (`createOccupancy(columns)`).
     - Row pixel height tracking: compact height (~38px) for rows containing only sliders, base cell height (56px) for standard tile rows.
     - Functions: `packPages()`, `computePageHeight()`, `canPlace()`, `findSlot()`.
   - **`QuickToggleResize.js` (`.pragma library`):**
     - Continuous geometry interpolation: `progress(val, min, max)`, `mix(a, b, p)`, `pixels()`.
     - Candidate snapping: `candidate(type, spanW, spanH, columns)` with `0.24` hysteresis band to prevent jitter between adjacent footprint sizes.
2. **Build `QuickToggleEditController.qml`:**
   - Manages active edit mode transactions: `active`, `mode: "none"|"drag"|"resize"`.
   - Reorder transactions:
     - Maintains `draftPages` vs `persistedPages`.
     - Hysteresis tracking (`reorderHysteresis: 0.25`) so subpixel mouse jitter does not rapidly swap adjacent tiles.
     - Auto-paging on edge drag: triggers page flip when dragging within 40px of screen edge with 500ms delay.
   - Resize transactions:
     - Tracks `draggedId`, `candidateSizeW`, `candidateSizeH`.
     - Computes live layout reflow while dragging the corner handle.
   - Methods: `beginDrag()`, `updateDrag()`, `endDrag()`, `beginResize()`, `updateResize()`, `commit()`, `cancel()`, `removeToggle()`, `addToggle()`.
3. **Build Edit Affordances:**
   - **`QuickToggleResizeHandle.qml`:**
     - Corner arc SVG/Shape grip rendered at the bottom-right of resizable tiles.
     - Arc radius scales with tile corner radius.
   - **`EditableQuickToggleItem.qml`:**
     - Attached overlay on every tile.
     - Manages `MouseArea` for dragging, handle press detection, and coordinate mapping to panel root.
4. **Build `AndroidQuickPanel.qml`:**
   - Hosts `Flickable` for multi-page horizontal scrolling (`contentWidth: width * pages.length`).
   - Page dots indicator at bottom.
   - Unused toggle drawer/tray: sliding tray at bottom visible during edit mode, allowing drag-to-add or drag-to-remove.
5. **Validation:**
   - Test grid packing in isolation with a dummy model of 8 tiles.
   - Verify drag-to-reorder settles smoothly without jumping.
   - Verify resizing a 1x1 tile to 2x1 and 2x2 updates neighboring tile positions cleanly.
   - `make qml-lint` passes.

---

### Phase 3: Android Sliders & Base Quick Toggle Components

**Objective:** Create the M3 Expressive Android-style slider and button primitives that adapt their presentation based on footprint dimensions.

1. **Create `AndroidSliderWidgetBase.qml`:**
   - Built for continuous range controls (Volume, Mic, Brightness).
   - Horizontal pill track: height ~38px (`compactHeight`), radius `height / 2`.
   - Inset icon on left (`MatusIcon`) with click action (e.g. mute toggle).
   - Inset readout on right (`MatusText` showing percentage).
   - Drag scrubbing with immediate local feedback and debounce to daemon/services.
   - Vertical morph: if resized to tall (`effectiveSizeH >= 3`), rotates track -90° to become a vertical fader.
2. **Create `AndroidQuickToggleButton.qml`:**
   - Base component for all interactive tiles.
   - Dynamic footprint morphing:
     - **`1x1` Compact:** Pill/circle icon button with no text.
     - **`2x1` Wide:** Pill capsule with icon on left, title (`DemiBold`) and subtitle status (`fontSizeSmall`) on right.
     - **`2x2` Large:** Card with prominent icon, large status, and secondary action trigger (or mini-visualizer / metadata).
     - **`4x2` Full:** Hero card spanning the full width of the grid.
   - States:
     - Active: `Theming.primary` background, `Theming.primaryOn` foreground, filled icon (`fill: 1`).
     - Inactive: `Theming.surfaceContainer` background, `Theming.surfaceVariantOn` foreground, outline icon (`fill: 0`).
     - Hover/Press: `MatusRipple` with dynamic radius compression.
   - Detail expand chevron / arrow for tiles that have modal dialogs.
3. **Create `AndroidToggleDelegateChooser.qml`:**
   - Evaluates `modelData.type` and instantiates the matching toggle component from `Toggles/`.
   - Injects `buttonData`, `baseCellWidth`, `baseCellHeight`, `editMode`, and controller bindings.
4. **Validation:**
   - Verify 1x1, 2x1, and 2x2 buttons render with correct M3 colors, variable font weights, and ripple feedback.
   - Verify sliders scrub smoothly without dropping frames (confirming <8ms execution).
   - `make qml-lint` passes.

---

### Phase 4: Service-Backed Toggles, Media & System Telemetry Tiles

**Objective:** Implement the full suite of Matushell system toggles inside the Android grid, wired to existing singletons in `qs.Services`.

1. **Fixed Top Sliders (pinned above the tile grid in `SidebarContent.qml`):**
   - **`BrightnessSliderToggle.qml`:** Wired to `MatusDisplayService.brightness`. Icon `brightness_6`. Suppresses OSD on drag.
   - **`AudioSliderToggle.qml`:** Wired to `MatusAudioService.outputVolume`. Icon `volume_up`/`volume_off`. Icon click toggles mute. Clicking header/chevron opens Audio Output dialog.
   - **`MicSliderToggle.qml`:** Wired to `MatusAudioService.inputVolume`. Icon `mic`/`mic_off`. Icon click toggles mute. Clicking header/chevron opens Audio Input dialog.
2. **System Quick Toggles (`Toggles/`):**
   - **`NetworkToggle.qml`:** Wired to `MatusNetworkService`. Shows Wi-Fi SSID / Ethernet status. Click toggles Wi-Fi; detail arrow opens `NetworkDialog`.
   - **`BluetoothToggle.qml`:** Wired to `MatusBluetoothService`. Shows connection count / state. Click toggles adapter; detail arrow opens `BluetoothDialog`.
   - **`NightLightToggle.qml`:** Wired to `MatusNightLightService.toggle()`. Retains service via `MatusServiceRef`.
   - **`IdleInhibitorToggle.qml`:** Wired to `MatusIdleService.toggle()` (Keep Awake / Coffee). Guarded by `MatusGamemodeService.isLocked("keepawake")`.
   - **`DndToggle.qml`:** Wired to `MatusNotificationService.toggleDnd()`. Guarded by `MatusGamemodeService.isLocked("dnd")`.
   - **`GameModeToggle.qml`:** Wired to `MatusGamemodeService.toggle()`.
   - **`PowerProfileToggle.qml`:** Wired to `MatusPowerProfileService`. Converts to 3-way segmented pill if footprint is 2x1 (Power Saver / Balanced / Performance).
   - **`ScreenSnipToggle.qml`:** Closes sidebar, invokes `MatusOverlays.snipRequested(ScreenSnip.Mode.Region)`.
   - **`ScreenRecordToggle.qml`:** Controls `MatusRecorderService` (toggle start/stop).
   - **`ColorPickerToggle.qml`:** Closes sidebar, invokes `MatusOverlays.pickColor()`.
3. **Rich Widget Tiles:**
   - **`MediaWidgetToggle.qml` (Footprints: 2x1, 2x2, 4x2):**
     - Powered by `MatusMprisService`.
     - 2x1: Compact title, artist, and play/pause button.
     - 2x2 / 4x2: Album artwork backdrop, progress wave slider (`MatusWaveSlider`), prev/next/play controls, and track metadata.
   - **`SystemResourcesToggle.qml` (Footprints: 2x1, 2x2):**
     - Powered by `MatusDaemonService` telemetry.
     - Displays live CPU, RAM, and GPU percentage meters.
4. **Validation:**
   - Every toggle reflects real hardware state and updates reactively.
   - Gamemode lock guards prevent false clicks on DND/KeepAwake.
   - Screen Snip and Record close the sidebar before starting capture.
   - `make qml-lint` passes.

---

### Phase 5: Header, Detail Dialog Overlays & Config Persistence

**Objective:** Complete the sidebar interface with the user header, in-sidebar modal dialogs, and persistent JSON layout storage in `MatusConfig`.

1. **Build `SidebarHeader.qml`:**
   - Pinned at top of sidebar.
   - **User Profile:** `MatusMaskedImage` loading `MatusFaceService.faceUrl`, username from `MatusSystemService.username`, and uptime label.
   - **Action Buttons:**
     - Edit Button (✎): Toggles `root.editMode = !root.editMode` on the Android quick panel.
     - Lock Button: Closes sidebar, dispatches `hl.dsp.global('matushell:lock')` on close finished.
     - Power Button: Closes sidebar, starts 230ms timer, opens `MatusOverlays.togglePowerMenu()`.
2. **Build In-Sidebar Detail Dialogs (`Dialogs/`):**
   - **`DialogHost.qml`:**
     - Overlays on top of the sidebar grid (`z: 50`) with an entrance pop-fade animation.
     - Back arrow button at top to dismiss back to the grid.
   - **`NetworkDialog.qml`:**
     - Ported from current `CCDetails.NetworkDetail`: Wi-Fi scan list, signal strength icons, connect button, and password entry modal.
   - **`BluetoothDialog.qml`:**
     - Ported from current `CCDetails.BluetoothDetail`: Paired devices, discovery scanning, pair/disconnect/forget actions.
   - **`AudioMixerDialog.qml`:**
     - Ported from current `CCDetails.AudioOutputDetail` & `AudioInputDetail`: Output sinks list and input sources list with default selection radio pills.
3. **Configuration Persistence in `MatusConfig.qml`:**
   - Add a `sidebar` adapter block inside `quickshell/Core/MatusConfig.qml`:
     ```json
     "sidebar": {
         "width": 460,
         "quickToggles": {
             "columns": 4,
             "pages": [
                 [
                     { "id": "network", "type": "network", "sizeW": 2, "sizeH": 1 },
                     { "id": "bluetooth", "type": "bluetooth", "sizeW": 2, "sizeH": 1 },
                     { "id": "nightLight", "type": "nightLight", "sizeW": 1, "sizeH": 1 },
                     { "id": "idleInhibitor", "type": "idleInhibitor", "sizeW": 1, "sizeH": 1 },
                     { "id": "dnd", "type": "dnd", "sizeW": 1, "sizeH": 1 },
                     { "id": "gameMode", "type": "gameMode", "sizeW": 1, "sizeH": 1 },
                     { "id": "media", "type": "media", "sizeW": 4, "sizeH": 2 }
                 ]
             ]
         }
     }
     ```
   - Wire `QuickToggleEditController.commit()` to update `MatusConfig.sidebar.quickToggles.pages` via the debounced config writer (gotchas §3 & §5).
4. **Validation:**
   - Clicking Edit button (✎) enters edit mode; reorganizing tiles or resizing them persists across shell restarts (`qs -p ...`).
   - Clicking Wi-Fi or Bluetooth arrow opens the in-sidebar dialog; back button returns to the quick toggles.
   - `make qml-lint` passes.

---

### Phase 6: Decommissioning BarPopout Control Center & Wiring

**Objective:** Remove obsolete Popout Control Center code, update all bar triggers and global shortcuts, and conduct final integration checks.

1. **Retire Old Code:**
   - Delete `quickshell/Modules/Bar/Popout/ControlCenter/` (entire folder and its subcomponents).
   - Clean up imports in `quickshell/Modules/UnifiedShell/ShellOverlays.qml`.
2. **Update Bar Widgets & Keybinds:**
   - In status bar widgets (`quickshell/Modules/Bar/Widgets/ControlCenterToggle.qml` or similar): ensure clicking emits `MatusOverlays.toggleControlCenter()`, which opens the new Sidebar.
   - Verify Hyprland global shortcuts (`dots/hypr/shell/matus.lua`): `matushell:controlcenter` toggles the new Sidebar.
3. **Format & Lint:**
   - Run `make qml-fmt` across the repository.
   - Run `make qml-lint` and ensure zero errors or warnings.
4. **Validation:**
   - End-to-end user testing of all features: open via bar, open via shortcut, edit mode, tile resize, toggle actions, dialog popups, and click-outside dismissal.

---

## 4. Visual & Scenario Validation Matrix

| Test Scenario | Bar Mode | Expected Result |
| :--- | :--- | :--- |
| **Float Bar** | `float` | Sidebar renders as a floating card with `Theming.radiusLg` and margin clearances from top/bottom screen edges. |
| **Waterdrop Bar** | `waterdrop` | Sidebar renders with concave fillets at the top-right and bottom-right edges, fusing into the right bezel. |
| **Hugging / Connected Bar** | `connected` | Sidebar renders flush against the right edge with concave flare fillets on top-left and bottom-left. |
| **Vertical Bar (Left)** | Any | Sidebar opens from the right edge with full height without colliding with the left status bar. |
| **Vertical Bar (Right)** | Any | Sidebar opens mirrored from the left edge (mirrored background, slide animation, and corner radii), avoiding collision with the right vertical bar. |
| **Edit Mode Reorder** | Any | Dragging a tile over another swaps slots with reflow animation; dragging to edge scrolls pages. |
| **Tile Resize** | Any | Dragging the corner handle resizes from 1x1 to 2x1 or 2x2 with clean candidate snapping. |
| **Persistence Test** | Any | Changes made in edit mode survive restarting the shell (`killall qs && make run`). |
| **Outside Click** | Any | Clicking anywhere on the desktop to the left of the sidebar closes it immediately. |
| **Escape Key** | Any | First Esc closes open detail dialog or exits edit mode; second Esc closes the sidebar. |

---

## 5. Potential Gotchas & Performance Bounds

1. **8ms Single-Thread Budget:**
   - *Risk:* Animating multiple tile positions simultaneously during drag reflow can drop frames if delegates are heavy.
   - *Mitigation:* Delegates keep simple hierarchies. Complex components (Media artwork, Visualizers) freeze shader passes while `editController.active === true`.
2. **GPU Texture Thrashing on Resize:**
   - *Risk:* Setting `layer.enabled: true` on resizing tiles forces FBO reallocation every frame.
   - *Mitigation:* Tiles MUST NOT use `layer.enabled: true`. Sizing is driven purely by QML Item `width`/`height` geometry and native `ClippingRectangle`.
3. **Pointer Velocity Tracker Poisoning (Gotchas §14):**
   - *Risk:* Detail dialogs or drawer items appearing under a stationary cursor trigger Qt hover synthesis, corrupting velocity trackers and killing scroll momentum.
   - *Mitigation:* Keep a full-surface `MouseArea { anchors.fill: parent; hoverEnabled: true }` hover sink at `z: -1` in `Sidebar.qml`.
4. **Config Write Bursts (Performance §5):**
   - *Risk:* Dragging resize handles sends dozens of updates per second, which could corrupt `MatusConfig.json` if written immediately.
   - *Mitigation:* Only commit to `MatusConfig` on mouse release (`onReleased` / `editController.commit()`), never during active drag updates.
