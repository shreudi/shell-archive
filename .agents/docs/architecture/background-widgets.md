# Desktop Widgets Architecture (`quickshell/Modules/Background/BackgroundWidgets`)

<!--
Agent Navigation Card:
- Domain: Desktop Background Widgets, Canvas Drag Protocol, and Free-Form Placement & Alignment Grid
- Primary Surface: `matushell:bgwidgets` (WlrLayer.Background, Fullscreen, No Input Mask)
- Primary Code Locations: `quickshell/Modules/Background/BackgroundWidgets/`, `quickshell/Modules/Background/WindowBlur.qml`, `quickshell/Modules/Background/BackgroundWidgets/Clock/`, `quickshell/Modules/Background/BackgroundWidgets/Media/`, `quickshell/Modules/Background/BackgroundWidgets/CustomPersonal/`, `quickshell/Modules/Background/BackgroundWidgets/Calendar/`, `quickshell/Modules/Background/BackgroundWidgets/Productivity/`, `quickshell/Modules/Background/BackgroundWidgets/Images/`
- Key Symbols: `BackgroundWidgets`, `BackgroundWidgetWrapper`, `WindowBlur`, `WidgetGridLines`, `CookieClock`, `PixelClock`, `StackedClock`, `Weather`, `WeatherPill`, `AtAGlance`
- Related Docs: .agents/docs/architecture/background-widget-styles.md, .agents/docs/architecture/settings-hub.md, .agents/docs/ui/components.md, .agents/docs/constraints/gotchas.md
- Relevant Skills: code-structure, design-standard
-->

## 1. Overview & Canvas Architecture

The Desktop Widgets system renders interactive, draggable desktop elements directly on the desktop wallpaper canvas (`matushell:bgwidgets`, `WlrLayer.Background`).

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ matushell:bgwidgets (Fullscreen Layer Surface on WlrLayer.Background)       │
│                                                                             │
│ ┌──────────────────────┐  ┌──────────────────────┐  ┌────────────────────┐ │
│ │ Analog / CookieClock │  │ Pixel / StackedClock │  │ Weather Widget     │ │
│ │ (Morphing Shapes)    │  │ (Pixel Font Digits)  │  │ (1x1, 1x2, 1x3)    │ │
│ └──────────────────────┘  └──────────────────────┘  └────────────────────┘ │
│                                                                             │
│ ┌────────────────────────────────────────────────────────────────────────┐ │
│ │ Desktop Audio Visualizer (CAVA Stream Canvas / Shader Bars)            │ │
│ └────────────────────────────────────────────────────────────────────────┘ │
│                                                                             │
│ ┌────────────────────────────────────────────────────────────────────────┐ │
│ │ WidgetGridLines (GPU Guide: quickshell/Shaders/frag/grid.frag)         │ │
│ └────────────────────────────────────────────────────────────────────────┘ │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Canvas Drag Protocol & Imperative Coordinates

Widgets use `BackgroundWidgetWrapper.qml` to handle positioning, drag handles, and coordinate persistence:

### 2.1 Imperative Positioning (No Declarative Binding Loops)
- The wrapper applies positions **imperatively** via `applyConfigPosition()` on `Component.onCompleted`.
- The child `MouseArea` directly drives `drag.target: holder`, clamped within the screen bounds.
- **Why no declarative x/y binding?** Declarative bindings fight dragging operations and collapse to (0,0) when canvas dimensions resize. Imperative updates persist cleanly into `MatusConfig.backgroundWidgets.*`.

### 2.2 Free-Form Placement & Manual Alignment Tile Grid
- Widgets move freely with 1px precision (no grid snapping) clamped within screen bounds.
- While dragging, `WidgetGridLines.qml` displays GPU-rendered alignment tile cells (`quickshell/Shaders/qsb/grid.frag.qsb`) with 24px minor cell borders, 144px (6-cell) major division lines, intersection dots, and center crosshairs to assist manual alignment.
- **Runtime Lock:** Right-clicking any widget toggles the canvas lock state (`gridCanvas.locked`) to prevent accidental movement. Outside edit mode this toggle is unchanged; while edit mode is active the lock is overridden (widgets always draggable unless `pinned`) and right-click opens the per-widget edit menu instead — see [edit-mode.md](edit-mode.md).

### 2.3 Shared Widget Root (`Components/BackgroundWidgetRoot.qml`)
- Every scalable widget root inherits `BackgroundWidgetRoot` (an `Item`) instead of re-declaring scale plumbing: `widgetScale` (bind from `MatusConfig.backgroundWidgets.<widget>.scale ?? 1.0` or leave default when bound externally), `effectiveScale`, clamped `renderScale` (1–3×), `visualMarginX/Y` (grown around `marginBaseX/Y`, override when the visual footprint is not `width`/`height`), and the four-level parent-walk `canvasX/Y` + `visualCanvasX/Y` used for real-time blur wallpaper alignment.
- Do NOT copy-paste these properties into a new widget — inherit the root so the scaling contract stays in one place. Widgets without supersampled content simply don't consume `renderScale`; LyricsWidget and AtAGlance keep no scale at all (see §4.4 scaling exception).
- **No `Theming.*Multiplier` in background widgets:** exempt from the global scaling rule ([design-tokens.md](../ui/design-tokens.md) §1), because this canvas already applies `widgetScale`/`renderScale` — use raw base numbers outside `MatusSupersampled` holders and `base * root.renderScale` inside them, never both (double scaling).

---

## 3. Clock Widget Catalog (`Clock/`)

| Widget | Component File | Description |
| :--- | :--- | :--- |
| **Cookie Clock** | `CookieClock.qml` | M3 Expressive morphing cookie shape (`MaterialShape`) with animated rotation on state changes. |
| **Pixel Clock** | `PixelClock.qml` | Google Pixel-style overlapping large digits rendered in heavyweight display typography. |
| **Stacked Clock** | `StackedClock.qml` | Vertical two-row digital clock (Hours on top, Minutes on bottom) with accent pill highlights. |
| **Smooth Clock** | `SmoothClock.qml` | Lockscreen-style oversized digital clock with date and live weather information. |

---

## 4. Weather, At a Glance & Audio Visualizer

### 4.1 At a Glance (`CustomPersonal/AtAGlance.qml`)
- **`AtAGlance.qml`:** Desktop headline widget displaying time-contextual greeting, active date, and rotating status lines (battery, now playing, weather alerts, custom quotes).

### 4.2 Weather Card & Weather Pill (`Weather/`)
- **Weather Card (`Weather.qml`):** Supports three responsive size presets:
  - `1x1` (Compact temperature + glyph),
  - `1x2` (Temperature, condition text, sunrise/sunset, high/low),
  - `1x3` (Full 6-metric weather grid with humidity, UV index, wind speed, precipitation, pressure, cloud cover).
- **Weather Pill (`WeatherPill.qml`):** Vertical stadium-shaped weather pill with 9-sided cookie shape condition icon.

### 4.3 Background Visualizer (`Media/BackgroundVisualiser.qml`)
- Renders live audio frequency waveforms directly on the desktop canvas backed by `MatusCavaService`.
- Four styles selected via `MatusConfig.visualiser.style`: `bars`, `wave_outlined`, `wave` (shared `cava.frag`), plus `glow` (ambient bottom-edge reactive glow, `cava_glow.frag`, ported from vacuited with options baked at vacuited defaults).
- The animated `glow` style is driven by a `FrameAnimation` time uniform throttled to `visualiser.fps`; bar styles stay idle between cava frames. The animated style additionally runs a vacuited-faithful per-frame smoothing pass (attack/decay exponential, gamma 0.92, sub-bass beat-energy detection) before the data texture upload — raw cava bars flicker instead of flowing. Its output brightness scales via `visualiser.brightness` (0.0–2.0, default 1.0).
- Supports wave interpolation, mirror reflection modes, and dynamic Material You theme tints.

### 4.4 Lyrics Widget (`Media/LyricsWidget.qml`)
- Renders live synced/unsynced lyrics on the desktop canvas backed by `MatusLyricsService` and `LyricsView.qml`.
- Supports background toggle (transparent floating or card backdrop), backdrop styles (`default` [flat `surfaceContainer` card with `primary`/`tertiary` accent shapes peeking from the top/bottom edges, clipped to the card radius], blurred album artwork, live wallpaper bokeh dither blur, or shadow scrim), and configurable text alignment (middle/center, left, right).
- Footprint sizing driven by widget size presets (Small, Medium [default], Large) and native font size (14–32px, default 20px); the canvas resize grip adjusts the font size (see Scaling Exception below).
- **Scaling Exception**: LyricsWidget is an explicit exception to GPU `scale` percentage transforms. GPU matrix scaling stretches offscreen `ShaderEffectSource` FBO textures used by the GLSL karaoke sweep, blurring font glyphs, so the widget never renders transformed: `BackgroundWidgetEntry.scaleToFontSize` forces `widgetScale` to 1.0 and maps the resize grip onto `lyrics.fontSize` (14–32px, default 20px, clamped; persisted on the config node, undoable in edit mode). The grip still shows a live GPU-scaled preview while dragging; the committed state is native font sizing only, keeping text razor-sharp. Size presets (Small/Medium/Large) independently control how many lines are visible.

---

## 5. Input Masking Contract

- The `matushell:bgwidgets` window is fullscreen on `WlrLayer.Background` with **no input mask** (`mask: null`).
- Because it lives on the background layer, standard desktop windows, the status bar, and dock receive pointer events before they can reach the widget layer.
- Empty desktop clicks interact directly with the widget canvas (allowing drag and right-click lock toggling). The canvas window is created for every screen once config loads (independent of `anyWidgetEnabled`) so it always serves as the desktop right-click surface; empty-canvas clicks reach the desktop-menu / edit-mode-clear capture areas. See [edit-mode.md](edit-mode.md).

---

## 6. Window Frost Overlay (`WindowBlur.qml` — blur when windows open)

Frost selection, gating, ramp/dim math, the `matushell:frost` namespace, and the Hyprland layerrule are owned by the single `Services/MatusWindowFrost.qml` singleton (one module, two adapters). `usesCompositorFrost` (`MatusWallpaperService.walldRendering`) selects the path — `MatusWindowFrost.shellFrostActive(monitor)` for the in-shell adapters, `MatusWindowFrost.compositorFrostActive(monitor)` for the compositor scrim; both compute fullscreen internally via `MatusHyprlandState.isMonitorFullscreen(monitor)`, so callers pass only the monitor. `MatusConfig.updateHyprlandLayerRules()` emits `MatusWindowFrost.hyprlandLayerRuleLua()` as the single source of truth for the frost rule (no static copy in `matus.lua`).

Both background surfaces (wallpaper `matushell:wallpaper`, widgets `matushell:bgwidgets`) host a shared `Modules/Background/WindowBlur.qml` frost overlay that blurs their own content whenever windows are visible on that monitor's workspace (ported from ii-p3drovfx):

- **Why inside each surface, not a dedicated layer:** a `ShaderEffectSource` can only capture QML items in its **own window's scene** — a separate fullscreen blur layer surface physically cannot blur the wallpaper beneath it. Each surface therefore captures itself: the wallpaper window captures `staticWallpaperContainer` (with `sourceRect` mapped to the visible region of the oversized parallax plane), and `matushell:bgwidgets` captures its `desktopStack` wrapper (visualiser + widgets; the drag grid lines stay outside the stack, above the frost).
- **Trigger:** `MatusWindowFrost.shellFrostActive(monitor)` / `compositorFrostActive(monitor)` per screen — config loaded, `MatusConfig.wallpaper.windowBlur.enabled`, `MatusHyprlandState.monitorHasWindows(monitor)`, `!MatusLockService.locked`, path match (`walldRendering` selects compositor vs shell), and not-fullscreen (invisible under a fullscreen toplevel — pure GPU waste). Non-primary widget canvases only frost while their visualiser is active.
- **Pipeline (QML path, Quickshell-rendered wallpapers):** half-resolution `textureSize` live capture → `MultiEffect { blurMax: 64, blur: radius/100 }` + a `Theming.surface` dim tint at `0.6 × dimStrength%` (Hub slider, 0% = pure frost), all behind a `Loader` gated on the active state (zero idle GPU cost, per [performance.md](../constraints/performance.md)). `autoPaddingEnabled: true` grows the blur quad past the item bounds so the kernel-spread fringe falls outside the window while the frost stays 1:1 — do NOT replace with manual capture/item overscan (shifts the frost) or ii's ×1.03 output zoom (misaligns frost and sharp content during the fade).
- **Pipeline (compositor scrim path, skwd-walld wallpapers):** `WalldScrim.qml` (`matushell:frost`, `WlrLayer.Bottom`, hosted in `Wallpaper.qml`) — the delegated renderer's surface cannot be captured from QML, so blur comes from Hyprland's layerrule. The compositor blends the blurred backdrop at weight `(1 − pixel_alpha)` (`surface.frag`), so frost intensity is complementary to scrim coverage: a smooth clean→frost fade is impossible — any visible alpha lands near-full frost. Instead the scrim carries a vertical alpha ramp — top/bottom `MatusWindowFrost.frostTopAlpha()/frostBottomAlpha()` (`0.02+0.58s / 0.016+0.464s` of `dimStrength` s, 0% = pure frost via the carrier floor) — and the frost layerrule pins `ignore_alpha = MatusWindowFrost.frostIgnoreAlpha()` (`0.95 × bottom alpha`), re-injected on dimStrength change (debounced): the top crosses the discard threshold before the bottom, so the frost **sweeps down** over the fade (a hard-edged wipe — the only animation the discard semantics allow). Sweep length scales with the ramp spread; the 2% carrier floor exists because a fully transparent surface gives the compositor no pixels to blur behind, silently killing the frost (its 8-bit quantization also collapses the sweep to ~instant at 0% dim, acceptable for pure frost). The frost rule carries its own `blur` flag tied to `windowBlur.enabled` (overriding the chrome `matushell-blur` rule), so chrome transparency edges (baseTransparency 0/1, OLED, global blur toggle) never degrade the frost to dim-only. The widget QML frost is gated off during `walldRendering` so widgets frost exactly once. Map-order caveat: if bgwidgets remaps (e.g. fullscreen exit) it can land above the scrim until the next frost toggle — widgets show crisp over the frosted wallpaper, self-healing.
- **Fade (scrim path): compositor-owned.** The scrim carries no QML animation — map/unmap is animated by Hyprland's layer fade: the dynamic frost rule from `MatusWindowFrost.hyprlandLayerRuleLua()` pins `no_anim = false, animation = "fade"` for `MatusWindowFrost.frostNamespace` (the `fadeLayers` leaf, already enabled by the shell animation themes; there is no static frost rule in `matus.lua`). The fade animates the surface's rendered alpha, which ramps both the tint and the blur mix, and gives animated fade-out on hide for free. `fadeMs` does not apply to this path (Hyprland's `fadeLayers` speed/bezier owns the clock).
- **Fade (QML path):** `wallpaper.windowBlur.fadeMs` (Hub slider, 0–500ms, scaled by `MatusMotion.scaledMs` so the global animation speed still applies; 0 snaps instantly) drives the opacity fade. Hide stays instant on this path — fading out would keep the fullscreen effect chain alive on every workspace switch.

## 7. Multi-Style Widgets (Glass / Material / Blur)

Styleable widgets (`TodoWidget`, `CalendarWidget`, `TimersWidget`, `NotesWidget`, `MediaWidget`, `UserCardWidget` read `MatusConfig.backgroundWidgets.<widget>.style`) must follow the shared-content + style-token state machine pattern — one content tree per size mode, per-style differences resolved in a single token block, glass-only hairline borders. See [background-widget-styles.md](background-widget-styles.md) before creating or refactoring any of them.
