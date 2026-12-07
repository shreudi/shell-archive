# Status Bar & Widget Architecture (`quickshell/Modules/Bar`)

<!--
Agent Navigation Card:
- Domain: Top Status Bar Layout, Dynamic Widget Engine, Grouping Chrome, and Auto-Hide
- Primary Surfaces: `matushell:shell` (BarContent at z2, BarBackground at z1)
- Primary Code Locations: `quickshell/Modules/Bar/BarContent.qml`, `quickshell/Modules/Bar/BarGeometry.qml`, `quickshell/Modules/Bar/BarState.qml`, `quickshell/Modules/Bar/Background/`, `quickshell/Modules/Bar/Hitboxes/`, `quickshell/Modules/Bar/Components/`, `quickshell/Modules/Bar/Widgets/`, `quickshell/Modules/Bar/Sidebar/`, `quickshell/Modules/Bar/Island/`
- Key Symbols: `BarContent`, `BarBackground`, `Sidebar`, `DynamicIsland`, `MatusBarGroup`, `MatusBarChrome`, `MatusBarPillWidget`, `MatusBarIconWidget`, `MatusBarSection`
- Related Docs: .agents/docs/architecture/bar-popouts.md, .agents/docs/architecture/unified-shell.md, .agents/docs/ui/components.md, .agents/docs/ui/advanced-masking.md, .agents/docs/plans/vertical-bar-refactor.md, .agents/docs/plans/vertical-bar-widget-orientation.md
- Relevant Skills: code-structure, frontend-design
-->

## 1. Overview & Geometry Modes

The Status Bar renders its interactive widgets, hover hitboxes, and layout sections on the unified shell surface (`matushell:shell`, `WlrLayer.Overlay`). Visual backgrounds are drawn inside `ShellBackgrounds.qml` via `Background/BarBackground.qml`: float-free pills and connected silhouettes feed the shared blob field, while float-isolated islands and non-field hugging capsules remain standalone shapes. The float-free pill is a single rounded blob-field shape so connected popouts can fuse to it; only the bar section at the popout's anchor deforms, not the pill silhouette. There is no separate corner silhouette. `Background/BarFieldShapes.qml` feeds the waterdrop and connected-isolated descriptors to the same SDF field. The union with the frame ring replaces the melt-clip containers and concave fillets; the clip-based components were deleted (see [../ui/shell-silhouettes.md](../ui/shell-silhouettes.md) and [../ui/advanced-masking.md](../ui/advanced-masking.md) Pattern 0).

**Vertical bars (`bar.position: "left"|"right"`).** The same modes mirror across the horizontal axis: `BarGeometry` (`Modules/Bar/BarGeometry.qml`) is the single geometry source — it derives `orientation` (`Horizontal`/`Vertical`) and `edge` (`Start`/`End`) from `MatusConfig.bar.position` and exposes along/across sizes (`length`/`thickness`), positions (`startPos`/`endPos`/`padStart`/`padEnd`), `anchorFor(section, size, overshoot)` and `project(alongRect)`. `BarGeometry` is the single geometry source and also exposes the along/across spans (`startPos`/`endPos`, Dynamic Island far-edge and reservation measurements); `BarState` (`Modules/Bar/BarState.qml`) owns screen/monitor state, the reveal decision, and hide translates; `BarContent` is a thin host wiring `BarGeometry`/`BarState` to `BarHoverZones`, `BarSectionHitboxes`, and `BarDynamicIslandHitbox`. `bar.width` becomes % of screen height; `bar.height` is always the thickness. `MatusBarSection` uses `Column` (top/middle/bottom sections) via its `orientation` port, `MatusBarGroup` seam radii rotate (start=top, end=bottom), and `MatusBarPillWidget` transposes its inner layout. Dashboard and Island both anchor screen top-center and are mutually exclusive (`bar.island.enabled` picks the island; otherwise Dashboard opens as `BarPopout.PositionMode.EdgeAnchoredTop`). Connected silhouettes fuse into the frame ring and bar section shapes through blob-field `joins` — the concave flare look is the smooth-union fuse depth, not fillet primitives (see [../ui/shell-silhouettes.md](../ui/shell-silhouettes.md)). Position flips slide bottom-to-top (`orientationAnimY`, `durationDefaultSpatial`/`curveDefaultSpatial`); island hide is driven by its own setting — see [island-and-dashboard.md](island-and-dashboard.md) for the full contract.

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ Status Bar Layout Modes & Silhouettes                                       │
│                                                                             │
│ 1. Float Mode (bar.mode = "float"):                                         │
│    • Free: Continuous floating centered capsule spanning all sections      │
│      [   (Left Widgets)      (Middle Widgets)      (Right Widgets)   ]      │
│    • Isolated: 3 distinct floating islands separated by click-through gaps  │
│      [ Left Island ]            [ Middle ]            [ Right Island ]      │
│                                                                             │
│ 2. Connected Mode (bar.mode = "connected"):                                 │
│    • Waterdrop: Centered pill flush with top bezel + concave swoop fillets  │
│    • Hugging: Full-width bar merged seamlessly into the screen frame ring   │
│    • Isolated (M3-hug): 3 section islands flush with the top bezel, hanging │
│      off the frame ring with concave flare fillets (end4 material-hug look) │
│                                                                             │
│ 3. Transparent Mode (bar.mode = "transparent"):                             │
│    • Backgroundless bar: widget groups float directly over the wallpaper.   │
│    • Adaptive shadow: optional soft gradient shadow scrim behind the bar.   │
│                                                                             │
│ 4. Modular Dynamic Island Component (bar.island.enabled):                   │
│    • Supported on Isolated styles (Float Isolated, Connected Isolated,      │
│      and Transparent bar mode).                                             │
│    • Replaces the bar middle section with the Dynamic Island capsule.       │
│    • Pill: morphing capsule — OSD/media/clock face ↔ full Dashboard panel   │
│    • Notch (islandStyle = "notch"): fused flush to the top screen bezel     │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 1.1 Float Mode (`bar.mode = "float"`)

- **Free (`bar.floatStyle = "free"`):** Continuous floating capsule centered on screen, drawn as one blob-field shape so connected popouts join it; only the anchored bar section deforms. Edge margin (`floatEdgeMargin`, the gap to whichever screen edge the bar docks to) and corner radius (`floatRadius`).
- **Isolated (`bar.floatStyle = "isolated"`):** 3 independent floating islands. Left island anchors to screen left, middle island centers, right island anchors to screen right. Spaces between islands pass clicks through to desktop windows via `ShellMask`.

### 1.2 Connected Mode (`bar.mode = "connected"`)

- **Waterdrop (`bar.connectedShape = "waterdrop"`):** Centered pill flush with top screen bezel, fused into the frame by its `BlobField` shape.
- **Hugging (`bar.connectedShape = "hugging"`):** Full-width status bar merged into the top edge of the screen frame ring.
- **Isolated (`bar.connectedShape = "isolated"`):** Three section islands (left/middle/right, leveraging the same underlying layout engine as float-isolated) flush with the top bezel and fused to the screen frame ring.

#### Connected Isolated (M3-Hug) Architecture Details

1. **Geometry & Curvature Language:**
   - **Curvature synchronization:** the flare curvature at every bezel junction is user-configurable via `MatusConfig.bar.roundCornerSize` (default 22px), matching the `roundCornerSize` setting in the Dynamic Island. It feeds the field's corner tables and fuse depths — there are no fillet primitives to size.
   - **Corner Islands:** Outer edges hug the frame ring flush (`sectionIslandSideMargin = 0`). The screen-facing corner of each end island is squared (`_isolatedCorners` override on the shared `edgeCorners` table) so its selective frame join creates the quarter-curve into the adjacent frame edge; the other free-edge corners retain `cornerSize`.
   - **Middle Island:** Centered capsule — bezel-side corners `0`, free corners `cornerSize` (`BlobFieldShapes.edgeCorners`), melting into the frame by fuse depth.
2. **Frame union (`ShellBackgrounds.qml`):**
   - The frame ring is a blob-field member fed from the same single-source thickness bindings; islands carry `joins: "frame"`, so the union merges them into the ring without double-blending seams — no cutout/mask tree exists anymore.
3. **Reveal/hide (across-extent growth, anti-detachment):**
   - In connected mode, applying a Y-translation on auto-hide would visibly tear the islands away from the frame ring edge. The geometry stays fixed at `y = 0`, and `BarFieldShapes` grows/shrinks each island's across extent with `barRevealProgress` (`(thickness + cornerSize + 2) * progress`) — the union melts into the top bezel by shrinking, with no clip containers.
4. **Hitbox & Input Region Masking (`ShellMask.qml`):**
   - The continuous `contentArea` hitbox is disabled.
   - `ShellMask` exposes disjoint per-island regions (`leftHitbox`, `middleHitbox`, `rightHitbox`), allowing mouse clicks in the empty desktop space between islands to pass cleanly through to client windows underneath.
5. **Popout Decoupling & Floating Override (`BarPopout.qml`):**
   - Popouts are automatically forced to floating mode (`BarPopout.isConnected` evaluates to `false`), preventing connected popout cards from attempting to fuse into non-continuous concave island bodies.
   - `sideMargin` adds `Theming.barPadding` clearance so floating cards and their drop shadows never sit flush on or clip into the frame ring edges.
   - Hub settings (`BarLookSettings.qml`) lock the popout mode selector to `Float` and display an explanatory subtitle.

### 1.3 Transparent Mode (`bar.mode = "transparent"`) & Modular Dynamic Island

- **Transparent Mode:** The bar renders without a container capsule or connected background in `Background/BarBackground.qml`. Widget groups (`MatusBarGroup`) float directly over the wallpaper. It supports an optional top gradient scrim (`bar.adaptiveShadow` and `bar.shadowStrength`).
- **Modular Dynamic Island:** Rather than being an isolated bar mode, Dynamic Island is an enable-able component (`bar.island.enabled`) supported on all isolated styles:
  - **Float Isolated:** Replaces the middle floating island with the Dynamic Island capsule.
  - **Connected Isolated (M3-Hug):** Replaces the middle connected island with the Dynamic Island (automatically locked to notch style to match the flush-to-bezel connected silhouette).
  - **Transparent Mode:** Replaces the middle widget group with the Dynamic Island. Enabling both Island and Adaptive Shadow on a Transparent bar reproduces the legacy dynamic island look.
  - **Vertical bars (any mode):** `BarGeometry.isDynamicIslandActive` is `orientation == Vertical || isIsolated`, so a left/right bar supports the island in float, connected, and transparent modes alike — not just the isolated styles.

When active (`geometry.isDynamicIslandActive`):
- `BarContent` hides the middle section on horizontal bars only (`visible: !geometry.isDynamicIslandActive`), and `hasMiddleSection` evaluates to `false` (horizontal-only). On vertical bars the middle column stays visible — `BarContent.hasMiddleSection` is `(!geometry.isDynamicIslandActive || geometry.isVertical) && ...`, so an active island never hides the vertical middle column.
- In connected mode (M3-Hug), a notched island background is rendered inside `ShellBackgrounds.qml` via `IslandConnectedBackground` at z: 1, cleanly fusing into the frame ring with zero double-blend seams and shared shell blur. In float/transparent modes, `IslandBackground` renders a local SDF blob with its own synthetic edge strip; this keeps the island's opacity override independent of the shell background's global fade, with `bar.island.roundCornerSize` controlling notch corners and fuse.
- In float isolated mode, `middleIslandBg` is suppressed, and `Loader { active: geometry.isDynamicIslandActive }` mounts `DynamicIsland.qml`.

**Floating (pill) edge margin (`bar.island.edgeMargin`, 0–100 px).** In pill style the island positions from its own edge margin, independent of the bar edge margin (`bar.floatEdgeMargin`, 0–30 px) that moves the left/right sections — so the island can sit at a freely chosen gap from its screen edge while staying vertically centered on the bar row. `BarGeometry.dynamicIslandPad` (pill only; notch stays flush) and its single far-edge source `BarGeometry.dynamicIslandFarEdge` drive `BarState.dynamicIslandRevealTranslateY`, `BarGeometry.reservationZone`, and overlay clearances (`startPos`/`endPos` + `dynamicIslandFarEdge`, reused by OSD, Notifications, and SnipThumbnail). Tune in Hub → Panels → Dynamic Island Settings (visible only for floating pill style). Note: `reservationZone` is full-width (pre-existing), so a lowered island widens the exclusive zone for all windows, not just under the centered pill.

The island face is `quickshell/Modules/Bar/Island/DynamicIsland.qml` (+ `IslandBackground`, `IslandRestState`, `IslandExpandedState`, `IslandWorkspaces`, `IslandPowerMenu`), hosted by `BarContent` behind `Loader { active: geometry.isDynamicIslandActive }` — the dashboard grid, service Connections, and shadow layer must not construct when the island is disabled. It renders on the primary screen only (`ShellWindow` gates non-primary bar loaders).

**Island widgets & add-ons (`bar.island.*`).** Media, weather+clock, and the dashboard are internal faces — always on, no config apart from the media face's `media` opt-out and `mediaLyrics` lyric toggle (below). Five add-on widgets are opt-out via `bar.island` (Hub → Panels → Dynamic Island Settings): `osd` (off → standalone OSD windows stop being suppressed), `power` (off → `MatusOverlays.togglePowerMenu` falls through to the centered modal), `polkit` (off → `PolkitDialog` floating window stops being loader-gated; the `MatusPolkitService.isActive` guards in BarPopout/DrawersContent stay active regardless — the auth keyboard grab owns input either way), `workspaces` (off → silent switches, `announce()` early-returns), and `mediaLyrics` (off → the media face shows the track title only; requires `media`). The bar-reveal-on-OSD rule in `BarContent` respects `osd` too.

**Rest ↔ expanded morph.** The dedicated rest state (`IslandRestState.qml`) cycles across compact resting modes: transient workspace switcher announcements (`IslandWorkspaces.qml`), OSD (from the shared `MatusOsdModel` watcher — see [system-services.md](system-services.md) §3), the playing-media face (rounded album art, mini cava visualiser, karaoke lyric line with word-by-word highlight — falling back to the elided track title when no synced lyrics or `mediaLyrics` is off — cava refcounted only while playing), and an ii-style resting clock with weather and battery glances. Mode transitions within the rest state use fast-effects opacity crossfades and spatial width morphs without whole-viewport frost blur. Expanding morphs into the dedicated expanded state (`IslandExpandedState.qml`: Dashboard panel, session Power Menu grid, or Polkit authentication prompt), leveraging `FrostMorph` to provide seamless blur transitions between rest and expanded states. The `IslandBackground` shadow layer renders at a **fixed max-bounding-box** (expanded footprint + `shellShadowBlurMax` margin, shape centered inside) — never put the layer on the size-animating island itself (per-frame FBO reallocation; perf.md §1). The adaptive contrast scrim (`bar.adaptiveShadow` / `bar.shadowStrength`) is lazy-loaded in `ShellOverlays` and renders in its own Top-layer PanelWindow (`AdaptiveShadow.qml`, namespace `matushell:adaptiveshadow`, listed in both `blur = false` nonblur rules) — below the Overlay-layer shell, above the wallpaper — because on the shared shell surface Hyprland's `ignore_alpha` frost line (`baseTransparency - 0.03`) would cap any scrim pixel above it.

**Workspace flash.** `IslandWorkspaces` edge-detects `Hyprland.focusedWorkspace` switches (previous vs current `id`, seeded on completion; `-1`/same-id and `special:*` names ignored) and flashes the user's configured `Widgets/Workspaces.qml` pager (material/gnome style, reused as-is) for a 2s TTL — ii-p3drovfx's transient-announcement pattern. It is declared **above** the rest pill inside the FrostMorph viewport so pager cells stay clickable (the rest pill's own click-to-open MouseArea would otherwise swallow them), hides the rest state while active, and owns `compactWidth` while up so the island morphs exactly to the pager's width and back (fast spatial morph on flash, default settle on expiry). It self-frosts via its own subtle `FrostMorph` (`blurMax: 8`, clock = its opacity) instead of the island-wide viewport frost — rest-mode swaps never frost the whole island. Suppressed while the dashboard or polkit auth owns the face. Additive by design — a bar-section Workspaces widget can coexist; the flash is only switch feedback.

**Polkit auth state.** When `MatusPolkitService.isActive` turns true, the island auto-morphs into the shared `PolkitAuthCard` password prompt (fixed width `400 × paddingMultiplier`, height content-driven) — taking priority over rest and dashboard states (an open dashboard is closed first). It registers as a popup (drops the shell input mask, engages `keyboardFocus: OnDemand`) and grabs keyboard immediately — unlike dashboard expansion, a password prompt must be typeable without a click. Outside clicks deliberately do NOT cancel auth (the `HyprlandFocusGrab.onCleared` close is suppressed); only Cancel/Esc (which calls `cancelAuthenticationRequest`) ends it. When the island is disabled or unsupported, the floating `PolkitDialog` window remains the fallback (`PolkitDialog` gates its loader on `!geometry.isDynamicIslandActive`).

**Input contract.** `ShellMask` routes a centered `islandHitbox` (owned by `BarDynamicIslandHitbox`) sized to the _target_ (pre-animation) footprint, so the Wayland input region commits once per morph rather than per frame; while expanded, the fullscreen outside-click catcher (`BarDynamicIslandHitbox.outsideCatcher`) closes on empty-space clicks and sits below the island/dock/launcher regions in z-order. In notch style on float or transparent bars, the island rect's Y subtracts `BarGeometry.padStart` (or `padEnd` when bottom-docked) because `contentArea` applies that pad while the visual notch renders flush against the screen bezel at `y = 0` / screen bottom. Disjoint isolated section hitboxes (owned by `BarSectionHitboxes`) mirror `contentLayout` with reveal offsets baked into their `x`/`y` bindings (never `transform: Translate` — see gotchas §32) so input areas remain in lockstep during auto-hide reveal animations and orientation shifts.

**Lifecycle, Sizing & Background Synchronization.** Sibling background renderers (`IslandConnectedBackground.qml` and `ShellBackgrounds.qml`'s frame cutout) bind their width via a fallback contract:
```qml
readonly property real islandWidth: dynamicIsland ? (dynamicIsland.width > 0 ? dynamicIsland.width : dynamicIsland.currentWidth) : 0
```
During initial `dynamicIslandLoader` incubation, mode switching, or unmount, `dynamicIsland.width` is momentarily 0 before the item view hierarchy finishes its first layout cycle. The fallback to `currentWidth` guarantees that the background and frame mask never collapse to a 0-width body (which would cause the two concave `RoundCorner` fillets to touch in the center, `><`). Sizing is content-driven: `dynamicIslandLoader` avoids explicit `width`/`height` overrides and child-to-parent horizontal anchors to prevent circular layout deadlocks. Behaviors on `DynamicIsland.width` and `height` are gated with `enabled: MatusOverlays.shellReady` so the capsule initializes immediately at its resting footprint on boot rather than animating up from zero.

**Keyboard focus.** The `HyprlandFocusGrab` engages only after a click (island pill or widget toggle). Hover-open deliberately does not grab — a pointer crossing the top-center must not silently steal keyboard focus from the focused app.

**Chrome coupling.** Popouts always float (`BarPopout.isConnected` excludes isolated and transparent bars; connected popout mode is disabled in the Hub). In notch style the island keeps its standalone silhouette — `ShellBackgrounds.frameRingVisible` stays connected-only, so the notch renders flush _without_ a frame ring (accepted standalone-notch look; extend `frameRingVisible` if a fused ring is ever wanted). In OLED mode the notch, like every surface, goes pure black through the shell surface gate (§1.4). `Theming.dockConnected` is also connected-only: transparent/isolated modes never draw a bottom frame ring, so a connected dock follows float sizing there (full height, centered icons, no dot-strip overhang).

### 1.4 Chrome Fade & Shell Surface Gate (`BarBackground` + `Theming`)

The connected bar, drawer, popouts, dock previews, sidebar, island notch, and frame ring form **one visual silhouette** in the shared `BlobField` SDF union. Field members meet at their exact geometry; no connect bleeds or pixel tucks are needed because the shader unions their distances before applying one anti-aliasing pass. The user fade is applied exactly once to the whole `shellBackground` layer.

| Chrome                                                              | Opacity binding                   | Why                                                                 |
| :------------------------------------------------------------------ | :-------------------------------- | :------------------------------------------------------------------ |
| `shellBackground` layer (`ShellBackgrounds.qml`) | `Theming.shellSurfaceOpacity` | The ONE fade for the whole silhouette (opaque in OLED mode).        |
| `BlobField` connected + float materials        | Local alpha `1`                   | The group fade applies once after the SDF union is rendered.        |
| `floatBarBg`, `isolatedBarBg`                  | `1` (layer fade applies)          | Inside the `shellBackground` layer — never self-fade.               |

> ### ⚠️ MANDATORY RULE: Never fade chrome containers individually
>
> A translucent shape drawn over another translucent shape always double-blends (alpha `1-(1-α)²`), so per-container fades produce a darker 1–2px band at every junction (the PR #201 regression: the fade moved from the `shellBackground` layer onto each background container and every connection point grew a 1px dark line). Masks are unaffected by the layer-level fade: `ShaderEffectSource` captures local opacity, so children stay at local `1` and `MultiEffect` still cuts clean silhouettes. Full pattern: [advanced-masking.md](../ui/advanced-masking.md) Pattern 1, [gotchas.md](../constraints/gotchas.md) §7.

**The shell surface gate (`Theming.shellSurface` / `Theming.shellSurfaceOpacity`):** every shell root surface composes from exactly two ingredients — the themed `surface` role and the user's `baseTransparency` — gated through one token pair in `Theming`:

- `shellSurfaceOpacity` (`1` in OLED mode, else `baseTransparency`): Item-opacity form, consumed ONCE by the shared `shellBackground` layer. Kept as Item opacity, not color alpha, so Hyprland `blur`/`ignore_alpha` rules keep working.
- `shellSurface` (`surface` at `shellSurfaceOpacity` alpha): color-alpha form for surfaces painted outside that layer — OSD cards, centered modals, the Hub window, the transparent island, popout content chrome (media/music backdrops).

**OLED mode (`appearance.oledMode`) — replaced the removed bezel mode:** `Theming.surface` is forced `#000000` shell-side, `shellSurfaceOpacity` forces `1` (no transparency; `MatusConfig.updateHyprlandLayerRules` drops the blur/ignore_alpha rules to match), and the shell is dark-locked (`Theming.effectiveMode`, `updateAutoTheme`, and the `setThemeMode`/`toggleTheme` guards). No per-chrome branching remains — OLED surfaces are just the normal surfaces with a black, opaque token. The surface override also reaches the matugen generation when `appearance.oledScope = "matugen"` (default): the daemon merges `"colors": {"surface": {"#000000" per mode}}` into the generated scheme (`--import-json-string`), so `colors.json` itself carries black; scope `"shell"` skips the daemon entirely (instant, palette stays true to the wallpaper).

---

## 2. Widget Engine & Grouping Chrome Rules

> ### ⚠️ MANDATORY RULE: Bar Widgets Hold NO Chrome of Their Own
>
> When creating or modifying a bar widget:
>
> 1. **Widgets must NEVER draw their own background pill, borders, or hover layers.**
> 2. **All slot chrome is owned exclusively by `MatusBarGroup` and `MatusBarChrome`** (the end4 grouping model).
> 3. Widget primitives MUST inherit either `MatusBarPillWidget` (for pill buttons with text/icons) or `MatusBarIconWidget` (for circular cookie icon buttons).
> 4. `MatusBarSection` automatically wraps every widget slot inside a position-aware `MatusBarGroup`.

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ MatusBarSection (Repeater over layout array)                                │
│                                                                             │
│ ┌─────────────────────────────────────────────────────────────────────────┐ │
│ │ MatusBarGroup (Owns Background Pill, Hover Tint & Corner Seams)         │ │
│ │ ┌─────────────────────────────────────────────────────────────────────┐ │ │
│ │ │ Widget Instance (MatusBarPillWidget or MatusBarIconWidget)          │ │ │
│ │ │ • Interactive content only (Text, Icons, Sliders, Ripples)          │ │ │
│ │ └─────────────────────────────────────────────────────────────────────┘ │ │
│ └─────────────────────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 2.1 Grouping Modes (`MatusConfig.bar.groupStyle`)

- **`"pills"` (default):** Every widget slot renders as a standalone rounded pill (`height/2`).
- **`"segmented"`:** ChromeOS-style fused pill group; inner meeting edges flatten while outer corners retain full radius.
- **`"none"`:** Unstyled slot with minimal spacing.

**Per-section styles:** `bar.unifyGroupStyle` (default `true`) masters every section with `groupStyle`; when `false`, `bar.leftGroupStyle` / `bar.middleGroupStyle` / `bar.rightGroupStyle` override per section (mirroring the group-color trio). `MatusBarSection.groupStyle` resolves the effective mode — it drives `groupSpacing`, is set on each slot's `MatusBarGroup`, and is reactively pushed (`Qt.binding` in the slot `Loader.onLoaded`, duck-typed on a `groupStyle` property) into style-aware widgets (`MatusBarIconWidget`, `OsIcon`) so their own chrome flattening stays correct in mixed configs.

**Icon button style (`bar.iconStyle`):** `"material"` (default) renders `MatusBarIconWidget` as expressive Cookie9Sided shapes with the spring-leap engage; `"simple"` renders plain circles with a pure shape-morph engage, and drops the icon background entirely in `groupStyle "none"` setups (bare icons). Toggled in the Hub (Panels → Bar Settings → "Icon button style"); see [components.md §1.4](../ui/components.md).

---

## 3. Dynamic Widget Catalog (`quickshell/Modules/Bar/Widgets/`)

Widgets are represented by ID strings stored in layout arrays in `MatusConfig.bar` (`leftLayout`, `middleLayout`, `rightLayout`):

```qml
// Dynamic resolution in quickshell/Modules/Bar/BarContent.qml
function getWidgetUrl(widgetId) {
    const formatted = widgetId.charAt(0).toUpperCase() + widgetId.slice(1);
    return Qt.resolvedUrl("Widgets/" + formatted + ".qml");
}
```

| Widget ID               | Component File                    | Description                                                                                        |
| :---------------------- | :-------------------------------- | :------------------------------------------------------------------------------------------------- |
| `"activeWindow"`        | `Widgets/ActiveWindow.qml`        | Two-line active-window pill: app class + window title with animated text swap (`MatusSwapText`)    |
| `"workspaces"`          | `Widgets/Workspaces.qml`          | Workspace pager supporting `"gnome"` dots and `"material"` morphing shapes                         |
| `"materialWorkspaces"`  | `Widgets/MaterialWorkspaces.qml`  | Standalone M3 shape morphing workspace pager                                                       |
| `"clock"`               | `Widgets/Clock.qml`               | Clock with date, 12h/24h formats, material pill or Google Pixel digits (triggers Dashboard)        |
| `"clockTools"`          | `Widgets/ClockTools.qml`          | Quick status & trigger buttons for Active Alarms, Timers, and Stopwatch (triggers Dashboard tools) |
| `"controlCenterToggle"` | `Widgets/ControlCenterToggle.qml` | Control Center toggle button with quick status indicators                                          |
| `"mediaPlayer"`         | `Widgets/MediaPlayer.qml`         | Track title, artist, playback controls, and wave progress                                          |
| `"monitors"`            | `Widgets/SystemMonitor.qml`       | CPU, RAM, GPU, and temperature meters (ring or liquid meters)                                      |
| `"notes"`               | `Widgets/Notes.qml`               | Quick notes toggle button (triggers Dashboard notes view)                                          |
| `"powerProfileToggle"`  | `Widgets/PowerProfileToggle.qml`  | Power profile toggle (performance, balanced, power-saver)                                          |
| `"powerMenuToggle"`     | `Widgets/PowerMenuToggle.qml`     | Centered power modal toggle                                                                        |
| `"notificationToggle"`  | `Widgets/NotificationToggle.qml`  | Notification panel toggle with DND badge and unread counter                                        |
| `"systemTray"`          | `Widgets/SystemTray.qml`          | SNI system tray icons with compact collapse/expand                                                 |
| `"weather"`             | `Widgets/Weather.qml`             | Temperature pill with Open-Meteo weather condition icon (triggers Dashboard weather)               |
| `"audioVisualiser"`     | `Widgets/AudioVisualiser.qml`     | Compact status bar CAVA frequency visualizer pill                                                  |
| `"colorPicker"`         | `Widgets/ColorPicker.qml`         | Quick-trigger button for Loupe Color Picker overlay                                                |
| `"idleToggle"`          | `Widgets/IdleToggle.qml`          | Keep-awake / Wayland idle inhibitor toggle button                                                  |
| `"osIcon"`              | `Widgets/OsIcon.qml`              | Distro logo pill button (quick launcher or menu trigger)                                           |
| `"settingsToggle"`      | `Widgets/SettingsToggle.qml`      | Settings Hub window launcher                                                                       |
| `"themeToggle"`         | `Widgets/ThemeToggle.qml`         | Dark/light theme mode and wallpaper picker toggle                                                  |
| `"wallpaperToggle"`     | `Widgets/WallpaperToggle.qml`     | Wallpaper switcher quick action                                                                    |
| `"dotSpacer"`           | `Widgets/DotSpacer.qml`           | Decorative dot separator                                                                           |
| `"verticalSpacer"`      | `Widgets/VerticalSpacer.qml`      | Flexible expanding spacer                                                                          |

> _Note on Dashboard:_ The multi-view Dashboard popout is toggled with view arguments from `Clock.qml`, `ClockTools.qml`, `Notes.qml`, and `Weather.qml` via `MatusOverlays.toggleDashboard(tab)`.

---

## 4. Bar Popout Integration

All drop-down panels anchored to the status bar are governed by the **Bar Popout Architecture**. The Control Center and notification panel are the exception: since the sidebar revamp (#273) they render as the **edge-docked sidebar's** multi-view pages (`quickshell/Modules/Bar/Sidebar/` — `Sidebar.qml` host, `SidebarContent.qml` pages: ControlCenter = page 0, `SidebarNotification` = page 1, `SidebarPlaceholder` = page 2; `SidebarBackground.qml` feeds the blob field; `Dialogs/SidebarDialogHost.qml` hosts the expandable detail dialogs). They share the same two-part render contract (content z3 / background z1) but with their own mode/reveal math (`float`/`waterdrop`/`hugging` sidebar modes in `Sidebar.qml`), not `BarPopout` geometry.

**For the complete Bar Popout specification, see [bar-popouts.md](bar-popouts.md)** covering:

- The two-part render contract (Content at z3 vs Background Blur at z1).
- Connected vs Float popout modes and concave flare fillets.
- Horizontal anchoring mathematics (`computeTargetX()`, section alignment, safe margins).
- Pending-bar-reveal parking when auto-hide is active.
- Sub-panel lifecycle tiers and `MatusDetailHost` warm detail viewports.

---

## 5. Auto-Hide & Hover Zones

The bar supports three auto-hide modes (`MatusConfig.bar.autoHide`):

- `"off"`: Always visible, reserves exclusive tiling space.
- `"always"`: Slides up to retract; reveals when cursor enters hover zone.
- `"smart"`: Stays visible on empty workspaces; slides up when application windows or special workspaces are present.

The vertical Island hides on its own `bar.island.autoHide` (`"off" | "always" | "smart"`, default `"off"`), not the bar's mode: `BarState.dynamicIslandEffectiveAutoHide`/`dynamicIslandReveal`/`dynamicIslandRevealProgress` plus a full-width top-edge trigger that reveals at rest and grows down to the island bottom on reveal. Horizontal islands still follow the bar. Dashboard without an island reuses the same top-edge idea (`dashboardTopHoverArea`, open-only on enter). See [island-and-dashboard.md](island-and-dashboard.md) §3–4.

### Three Non-Overlapping Hover Zones

1. **`topHoverArea` (z: 9999):** Thin top bezel strip catching cursor entry without overlapping widgets.
2. **`contentHoverZone`:** Covers active widget area; tracks sliding translateY.
3. **`bottomHoverArea`:** Buffer zone below bar preventing accidental retraction during click interactions.
