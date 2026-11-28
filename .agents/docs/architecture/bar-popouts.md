# Bar Popouts Architecture (`quickshell/Modules/Bar/Popout`)

<!--
Agent Navigation Card:
- Domain: Bar Popout Panel System, Two-Part Render Contract, Anchoring Geometry, and Lifecycle
- Primary Surface: `matushell:shell` (Interactive Content at z3, Connected Background Blur at z1)
- Primary Code Locations: `quickshell/Modules/Bar/Popout/BarPopout.qml`, `quickshell/Modules/Bar/Popout/BarPopoutBackground.qml`, `quickshell/Modules/UnifiedShell/ShellOverlays.qml`
- Key Symbols: `BarPopout`, `BarPopoutBackground`, `MatusOverlays.activeOverlay`, `isPendingBarReveal`, `MatusDetailHost`
- Related Docs: .agents/docs/architecture/bar-panels.md, .agents/docs/architecture/unified-shell.md, .agents/docs/architecture/island-and-dashboard.md, .agents/docs/ui/components.md, .agents/docs/ui/motion-and-shapes.md
- Relevant Skills: code-structure, frontend-design
-->

## 1. Overview & Two-Part Render Contract

The Bar Popout system powers all drop-down and pop-out panels anchored to the status bar (Control Center, Dashboard, Media Player, Power Profile, System Monitor, System Tray, Active Window). The notification panel is not a popout — it renders as the sidebar's second view (see §6.4).

**Vertical bars.** Popouts slide out sideways from the left/right edge: the unified `targetAcross()` pins the across axis to the bar edge (`BarGeometry` `startPos`/`endPos`) and `targetAlong()` anchors along the bar via `BarGeometry.anchorFor()`, with a lateral curtain (`popupWidth * progress`) and flat side fusion (`connectLeft/Right`, no fillets yet). Dashboard instead anchors screen top-center via `BarPopout.PositionMode.EdgeAnchoredTop` when the bar is vertical (otherwise `Centered`), with the unchanged vertical curtain. Without an island, hovering the top edge opens it (`dashboardTopHoverArea`, open-only on enter; see [island-and-dashboard.md](island-and-dashboard.md) §4).

To maintain seamless compositor blur under Wayland while allowing interactive content to layer above other shell elements, rendering is split into two synchronized parts inside the single `matushell:shell` surface:

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ matushell:shell (Single Fullscreen PanelWindow)                             │
│                                                                             │
│  z3 ┌────────────────────────────────────────────────────────────────────┐  │
│     │ Interactive Content Slot (quickshell/Modules/Bar/Popout/BarPopout.qml)        │  │
│     │ • Hosted in ShellOverlays.qml                                      │  │
│     │ • Click scrims, buttons, sliders, list delegates, inputs           │  │
│     │ • Exports live geometry: bgX, bgY, bgWidth, bgHeight, corner state │  │
│  z2 ├────────────────────────────────────────────────────────────────────┤  │
│     │ Status Bar Content (Widgets, sections, auto-hide hitboxes)         │  │
│  z1 ├────────────────────────────────────────────────────────────────────┤  │
│     │ Connected Background Blur (BarPopoutBackground.qml)                │  │
│     │ • Rendered inside ShellBackgrounds.qml                             │  │
│     │ • Shares the single GPU blur & drop-shadow pass with frame ring    │  │
│     │ • blobChrome: one blob-field shape from the geometry contract      │
│     │ • !blobChrome: MatusConcavedRect + flare fillets + 1px tucks │  │
│     └────────────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────────────┘
```

- **Synchronization Hub:** When a popout opens, it registers itself to `MatusOverlays.activeOverlay`. `BarPopoutBackground.qml` binds reactively to the active overlay's exported properties (`bgX`, `bgY`, `bgWidth`, `bgHeight`, `isRight`, `isLeft`, `doubleRoundedCorners`, `tuckLeft`, `tuckRight`, `contentSpatialProgress`).

---

## 2. Popout Modes & Silhouettes

Popouts support two primary presentation modes controlled by `MatusConfig.appearance.popoutMode`:

### 2.1 Connected Mode (`popoutMode = "connected"`)
The popout physically emerges from the bottom edge of the status bar, creating an organic single-silhouette extension:
- **Blob field (behind `blobChrome`):** `BarPopoutBackground.fieldShapes` feeds the body rect as one blob-field shape — docked-edge corners `0`, open corners `Theming.radiusLg`, hugging extras folded into the corner table, `joins: [bar section, frame]`. The union's smooth-`fuse` neck bridges the popout into the bar/ring with no fillets and no seams.
- **Concave Flare Fillets (`!blobChrome` rollback):** Uses `MatusConcavedRect` to draw concave flare corners (`TopLeft` and `TopRight`) that smoothly bridge the status bar into the popout body.
- **1px Frame Tuck (`tuckLeft` / `tuckRight`):** In hugging bar mode, side-anchored panels tuck 1px under the screen frame ring's inner edge to prevent anti-aliasing subpixel seams.
- **Sliding Curtain Reveal:** The content uses a sliding curtain viewport (`clip: true`) where inner content translates dynamically along `y: (contentHeight * (1 - contentSpatialProgress))` in lockstep with the background shape.

### 2.2 Float Mode (`popoutMode = "float"`)
The popout renders as an independent floating card detached from the bar:
- Detached from the bar edge with a top margin.
- Uses full outer corner rounding (`Theming.radiusLg`) and an independent drop shadow.
- **Automatic Float Override:** If the status bar is in isolated float mode (`bar.isFloatIsolated`) or M3-hug connected mode (`bar.isConnectedIsolated`), popouts are automatically forced to float mode regardless of the `popoutMode` user setting.

### 2.3 Chrome Fade & Color — Popouts Follow the Bar

`BarPopoutBackground` never decides its own look; both bindings follow the bar so a connected-styled popout hanging off a float bar keeps its parent's translucency and color instead of becoming a foreign opaque card:

- **Color:** `chromeColor = barConnected ? Theming.connectedSurface : Theming.surface` — bezel black only when the bar itself is connected (and `Theming.bezelActive`, which also requires a connected bar or dock).
- **Opacity:** `chromeOpacity = (overlay is connected && barConnected) ? 1 : Theming.floatSurfaceOpacity`. Local `1` means the shared `shellBackground` layer applies the fade once — the popout's 2px `connectTop` bleed overlaps the bar by design, and fading either piece individually would double-blend that overlap into a dark junction line (full rationale: [bar-panels.md](bar-panels.md) §1.4). `Theming.floatSurfaceOpacity` self-fades float popouts and keeps the user fade in bezel mode.
- **Content mirrors the background:** popout content chrome that must visually match the card (`MediaPlayer.qml`, `Dashboard/Music/MusicBackdrop.qml` blurred-art backdrops) is *not* inside the `shellBackground` layer, so it cannot inherit the layer fade — it self-fades to the card's effective look: `chromeOpacity = barConnected && Theming.bezelActive ? 1 : MatusConfig.appearance.baseTransparency` with `chromeColor = barConnected ? Theming.connectedSurface : Theming.surface`. Never bind content chrome to `Theming.connectedSurfaceOpacity` — that token is the single layer fade and would double-apply the user fade here.
- **Residual caveat:** bezel active via the dock while the bar is float → the connected-styled popout follows its float parent's translucency and a faint band shows at the `connectTop` overlap. Accepted; see [bar-panels.md](bar-panels.md) §1.4.

---

## 3. Horizontal Anchoring & Dynamic Geometry Math

Popout placement is calculated dynamically in the unified `computeTargetX()`/`computeTargetY()` dispatchers over `targetAlong()`/`targetAcross()` in `BarPopout.qml`:

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ Popout Section Alignments                                                   │
│                                                                             │
│ [ Left Anchor ]               [ Middle Anchor ]              [ Right Anchor]│
│ ┌──────────────┐             ┌─────────────────┐             ┌─────────────┐│
│ │ Left Section │             │ Centered / Icon │             │Right Section││
│ │ Popout       │             │ Popout          │             │Popout       ││
│ └──────────────┘             └─────────────────┘             └─────────────┘│
└─────────────────────────────────────────────────────────────────────────────┘
```

### 3.1 Popout Size & Anchoring Modes (`BarPopout.SizeMode`)
Popouts declare their sizing and placement strategy via `sizeMode: BarPopout.SizeMode.*`:
- **`SizeMode.Small` (Widget Anchored):** Used by compact popouts (`ActiveWindow`, `SystemTrayPopup`, `PowerProfile`). Centers directly beneath the triggering widget item (`anchorWidget` or resolved via `bar.getWidgetItem(toggleWidgetId)`). Renders double concave flare fillets (`doubleRoundedCorners = true`).
- **`SizeMode.Normal` (Section Anchored):** Default mode used by standard-sized popouts (`ControlCenter`, `MediaPlayer`, `SystemMonitor`). Aligns horizontally with the widget's bar section (`left`, `middle`, `right`).
- **`SizeMode.Big` (Middle Anchored):** Used by wide multi-view popouts (`Dashboard`). Always centers in the middle section of the bar regardless of triggering widget location, maintaining clean geometry and symmetric fillets during width morphs.

### 3.2 Popout Position Modes (`BarPopout.PositionMode`)
Popouts declare their placement strategy via `positionMode: BarPopout.PositionMode.*` (default `Anchored`, `BarPopout.qml:11-22`):
- **`PositionMode.Anchored` (Widget Anchored):** Resolves the trigger widget (`toggleWidgetId` via `bar.getWidgetItem()`) and centers the popout on it, clamped to the screen margins; falls back to section anchoring when no widget resolves.
- **`PositionMode.Sectioned` (Section Anchored):** Skips `toggleWidgetId` resolution (unless `anchorWidget` is set) and aligns with the bar section (`anchorSection`, or the section owning the trigger widget).
- **`PositionMode.Centered` (Middle Anchored):** Forces the middle section (`anchorFor("middle", …)`) and `fixedMiddlePan: true` (parallax pans from screen center). Used by Dashboard on horizontal bars.
- **`PositionMode.EdgeAnchoredTop` (Screen Top-Center):** Ignores the bar entirely — x centers on the screen, y pins to the top edge (`frameInset`, plus bar padding when not connected). `open()` also skips the pending-bar-reveal park (§4), so it opens immediately even with a hidden side bar. Used by Dashboard on vertical bars (`Dashboard.qml` picks `EdgeAnchoredTop` vs `Centered` by orientation).
- **`PositionMode.SideOpen` (Side Curtain):** Pins the across axis to the bar edge (`targetAcross()`) and anchors along the bar (`targetAlong()`), revealing with a lateral curtain (`popupWidth * progress`) that grows sideways from the bar. This is also the implicit default for every popout on a vertical bar that is not `EdgeAnchoredTop` (`isSideOpen = positionMode === SideOpen || (barOrientation === Vertical && !isEdgeAnchored)`), so side popouts need no mode set on left/right bars.

### 3.3 Anchor Calculation Steps
1. **Size Mode Resolution:** Evaluates `sizeMode` — `Big` forces middle section; `Small` / anchored resolves the widget item; `Normal` resolves the section.
2. **Widget-Specific Centering:** When anchored to a widget, `widget.QsWindow.mapFromItem` resolves screen coordinates, centering the popout directly beneath the widget and clamping within safe screen margins.
3. **Hugging Edge-Docking:** In hugging connected mode, a widget-anchored popout whose computed x lands within one corner radius of a screen edge docks flush against the bar's edge (`isDockedLeft`/`isDockedRight`): the docked side drops its corner radius and the `isLeft`/`isRight` silhouette resolution (bottom-corner fillets) follows the dock, so an edge-widget trigger still fuses with the hugging bar instead of floating a rounded card beside it.
4. **Float Bar Safe Margins:** When connecting to a floating bar capsule, `BarPopout` forces an inset margin (`targetMargin()`, i.e. along-bar start `barStart + floatRadius`) to ensure the popout connects only to the flat horizontal segment of the bar, avoiding curved corner intersections.
5. **Double Rounded Corners (`doubleRoundedCorners`):** When safe margins or middle/anchored placement push the popout away from screen edges, concave fillets are rendered on *both* left and right sides.
6. **Overshoot Direction Buffers:** Panels set `transformOrigin` based on section (`TopRight` for right, `TopLeft` for left, `Top` for middle) and apply `overshootBuffer` to prevent spring animations from clipping off-screen.

---

## 4. Pending-Bar-Reveal Parking (Auto-Hide Coordination)

When the status bar is retracted under auto-hide (`bar.state.effectiveAutoHide && bar.state.revealProgress < 1`) and a user triggers a popout (e.g. via keyboard shortcut):

1. `BarPopout.open()` detects that the bar is retracted.
2. It sets `isPendingBarReveal = true` and registers `MatusOverlays.activePopups++`.
3. Incrementing `activePopups` instructs `BarContent` to immediately force-reveal the status bar.
4. `BarPopout` watches `bar.state.revealProgress`. When the bar fully completes its slide-in (`revealProgress === 1`), `BarPopout.performOpen()` executes automatically.
5. This prevents popouts from floating in empty space before the bar arrives.

Exception: an `EdgeAnchoredTop` surface (vertical Dashboard) anchors top-center by itself, so `open()` skips the park and `performOpen()`s immediately even with the side bar hidden; `BarState.barReveal` likewise ignores its `activePopups` contribution in vertical mode (the vertical island follows the same rule). `MatusOverlays.pendingBarReveals` tracks parked side popouts, so a side popout triggered under an open island/dashboard still force-reveals the bar before opening.

---

## 5. Sub-Panel Lifecycle & Memory Tiers

Popouts follow explicit lifecycle tiers managed by the centralized `MatusOverlays` lifecycle registry:

| Lifecycle Tier | Popout Panels | Loader Strategy | Memory Behavior |
| :--- | :--- | :--- | :--- |
| **On-Demand Popups** | Notification Toasts | `Loader { active: popups.length > 0 }` | Instantiated dynamically when incoming notifications arrive; automatically unloaded when all toasts dismiss. |
| **Warm Retained** | Control Center | `Loader { asynchronous: true }` (`warm: true`) | Instantiated on first toggle, kept warm in RAM for 0ms subsequent opens. Automatically evicted on 5-minute idle inactivity or flushed on system sleep/lock/screen-off via `MatusOverlays.flushWarmOverlays()`. |
| **Destroy on Close** | Dashboard, Media Player, Power Profile, Notification Panel, System Monitor, Active Window, System Tray Menu | `Loader { asynchronous: true }` (`warm: false`) | Instantiated on demand; reset `active = false` on `closeFinished` to minimize steady-state memory footprint. |

### Detail Viewport Host (`MatusDetailHost`)
Expandable detail rows inside popouts (e.g. Network and Bluetooth sub-views in Control Center) wrap their heavy sub-views inside `MatusDetailHost`. The detail sub-view remains warm while the parent popout is open, and automatically flushes its memory after 5 minutes of inactivity or immediately when the hosting panel flushes.

---

## 6. Popout Catalog & Specific Architectures

### 6.1 Control Center (`quickshell/Modules/Bar/Popout/ControlCenter/`)
- **Structure:** `ControlCenter.qml` with modular sections (`UserSection.qml`, `ConnectivitySection.qml`, `MediaSection.qml`, `QuickActions.qml`, `RecordingSection.qml`).
- **Expandable Detail Rows:** `ControlRow` toggles inline sub-pages (`NetworkDetail.qml`, `BluetoothDetail.qml`) via `MatusDetailHost`.
- **Audio/Brightness Sliders:** Compact sliders with `suppressOsd()` integration to prevent redundant OSD popups.

### 6.2 Multi-View Dashboard (`quickshell/Modules/Bar/Popout/Dashboard/`)
- **Structure:** Tabbed navigation (`DashboardNav.qml`) as a vertical rail on the right of the active view: a subset in `DashboardContent.viewMap` order (Home, Weather, Music, Clock, Notes; Notifications/Battery/Control Center hidden). Home shows the full quick-actions column in both hosts; the island hides the rail (`showNav:false`).
  1. **Home:** `Home/HomeCalendar.qml`, `Home/HomeClock.qml`, `Home/HomeProfile.qml`, `Home/HomeVisualiser.qml`, `Home/HomeWeather.qml`.
  2. **Weather:** Extended forecast card (`Weather/Weather.qml`) with `MatusWavyDivider`.
  3. **Music:** `Music/DashboardMusic.qml` hosting `MusicTabCard.qml` above the shared tab strip (`quickshell/Modules/Bar/Popout/Dashboard/Components/TabStrip.qml` — segmented icon+label tabs with trailing pill glides, also used by Clock Tools) across three tabs: Visualiser (`MusicVisualiserTab.qml` — shared `quickshell/Modules/Bar/Popout/Dashboard/Components/VinylDisc.qml` vinyl + spoke-halo shader plus CAVA spectrum bars), Lyrics (`MusicLyricsTab.qml` — wraps `LyricsView`; the `MatusLyricsService` clock runs globally once lyrics are loaded, so tabs need no lifecycle syncing), and Settings (`MusicSettingsTab.qml` — MPRIS source list, PipeWire output routing, per-app vertical volume slider).
  4. **Clock Tools:** `Clock/AlarmTab.qml`, `Clock/TimerTab.qml`, `Clock/StopwatchTab.qml`, `Clock/PomodoroTab.qml` (live background services).
  5. **Notes:** Markdown `Notes/NoteEditor.qml`, `Notes/TodoList.qml`, `Notes/NoteCard.qml`.
- **Dynamic Size Morphing:** `BarPopout` animates `popupWidth` and `popupHeight` dynamically via `Behavior` (`enabled: root.isOpen || root.contentSpatialProgress > 0`) using `duration: MatusMotion.durationFastSpatial` and `easing.bezierCurve: MatusMotion.curveStandard`, continuously re-anchoring horizontally via `computeTargetX()`.

### 6.3 Media Player (`quickshell/Modules/Bar/Popout/MediaPlayer/`)
- **Features:** Track title, artist, album art, playback controls, and GPU wave slider seek bar (`waveslider.frag`). No lyrics here — lyrics live only in the Dashboard Music tab card (`Dashboard/Music/`, `LyricsView` + `MatusLyricsService`, whose clock runs globally once lyrics exist).

### 6.4 Notification Panel (`quickshell/Modules/Bar/Sidebar/Notifications/`)
- **Not a popout anymore:** the notification panel renders as the sidebar's second view (`SidebarNotification` wrapping the shared `NotificationView`, page index 1 in `SidebarContent`, with `SidebarPlaceholder` remaining page 2). `MatusOverlays.toggleNotifPanel` routes to `requestOverlay("controlCenter", "toggleToPage", [1])` — `Sidebar.toggleToPage()` opens the sidebar on that page, or closes it when it is already showing.
- **Features:** Dismissible notification card deck with swipe gestures, Do Not Disturb toggle, and clear-all action.
- **Shared domain:** the toast popup window `Notifications.qml` with its `NotificationPopupCard`, center view `NotificationView.qml`, `NotificationGroupedCard`, and `Components/` live in the root module `quickshell/Modules/Notifications/` — the toast surface is a standalone `matushell:notifpopup` PanelWindow, not a popout.

### 6.5 Power Profile (`quickshell/Modules/Bar/Popout/PowerProfile/`)
- **Features:** D-Bus Power Profiles switcher (`performance`, `balanced`, `power-saver`) and battery wave gauge shader (`wavegauge.frag`).
- **Anchoring:** Widget-anchored `SizeMode.Small` — `ShellOverlays` routes `togglePowerProfile(anchorWidget)` into `toggleWithAnchor(widget)` (the toggle widget passes itself; programmatic callers use the no-anchor `toggle()`). The anchor is cleared in `onCloseFinished` so a later open falls back to section anchoring if the widget is gone (e.g. hardware-guarded hidden).

### 6.6 System Monitor (`quickshell/Modules/Bar/Popout/SystemMonitor/`)
- **Features:** Real-time telemetry cards with liquid morphing shaders (`liquidshape.frag`), CPU core meters, RAM/Disk gauges, and GPU temperature monitors.

### 6.7 System Tray (`quickshell/Modules/Bar/Popout/SystemTray/`)
- **Features:** StatusNotifierItem (SNI) tray icon grid and context menu popups.

### 6.8 Active Window (`quickshell/Modules/Bar/Popout/ActiveWindow/`)
- **Features:** Focused-window info card behind the `activeWindow` bar widget (ii-p3drovfx inspired): desktop-entry app icon hero, app-class chip in `primaryContainer`, wrapped window title, metadata footer (monitor · workspace · Hyprland `0x` address via the `HyprlandToplevel` attached property), and window action buttons (maximize / fullscreen / close) driven by `Toplevel` state properties. Falls back to a "Workspace N" desktop state when nothing is focused; actions row hides in that case. Anchored to the clicked widget via `toggleWithAnchor`.
