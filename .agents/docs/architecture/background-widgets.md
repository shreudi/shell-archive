# Desktop Widgets Architecture (`quickshell/Modules/Background/BackgroundWidgets`)

<!--
Agent Navigation Card:
- Domain: Desktop Background Widgets, Canvas Drag Protocol, and Free-Form Placement & Alignment Grid
- Primary Surface: `matushell:bgwidgets` (WlrLayer.Background, Fullscreen, No Input Mask)
- Primary Code Locations: `quickshell/Modules/Background/BackgroundWidgets/`, `quickshell/Modules/Background/BackgroundWidgets/Clock/`, `quickshell/Modules/Background/BackgroundWidgets/Visualiser/`, `quickshell/Modules/Background/BackgroundWidgets/AtAGlance/`
- Key Symbols: `BackgroundWidgets`, `BackgroundWidgetWrapper`, `WidgetGridLines`, `CookieClock`, `PixelClock`, `StackedClock`, `Weather`, `WeatherPill`, `AtAGlance`
- Related Docs: .agents/docs/architecture/background-widget-styles.md, .agents/docs/architecture/settings-hub.md, .agents/docs/ui/components.md, .agents/docs/constraints/gotchas.md
- Relevant Skills: code-structure, frontend-design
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
- **Runtime Lock:** Right-clicking any widget toggles the canvas lock state (`gridCanvas.locked`) to prevent accidental movement.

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

### 4.1 At a Glance (`AtAGlance/`)
- **`AtAGlance.qml`:** Desktop headline widget displaying time-contextual greeting, active date, and rotating status lines (battery, now playing, weather alerts, custom quotes).

### 4.2 Weather Card & Weather Pill (`Weather/`)
- **Weather Card (`Weather.qml`):** Supports three responsive size presets:
  - `1x1` (Compact temperature + glyph),
  - `1x2` (Temperature, condition text, sunrise/sunset, high/low),
  - `1x3` (Full 6-metric weather grid with humidity, UV index, wind speed, precipitation, pressure, cloud cover).
- **Weather Pill (`WeatherPill.qml`):** Vertical stadium-shaped weather pill with 9-sided cookie shape condition icon.

### 4.3 Background Visualizer (`Visualiser/`)
- Renders live audio frequency waveforms directly on the desktop canvas backed by `MatusCavaService`.
- Four styles selected via `MatusConfig.visualiser.style`: `bars`, `wave_outlined`, `wave` (shared `cava.frag`), plus `glow` (ambient bottom-edge reactive glow, `cava_glow.frag`, ported from vacuited with options baked at vacuited defaults).
- The animated `glow` style is driven by a `FrameAnimation` time uniform throttled to `visualiser.fps`; bar styles stay idle between cava frames. The animated style additionally runs a vacuited-faithful per-frame smoothing pass (attack/decay exponential, gamma 0.92, sub-bass beat-energy detection) before the data texture upload — raw cava bars flicker instead of flowing. Its output brightness scales via `visualiser.brightness` (0.0–2.0, default 1.0).
- Supports wave interpolation, mirror reflection modes, and dynamic Material You theme tints.

### 4.4 Lyrics Widget (`Misc/LyricsWidget.qml`)
- Renders live synced/unsynced lyrics on the desktop canvas backed by `MatusLyricsService` and `LyricsView.qml`.
- Supports background toggle (transparent floating or card backdrop), backdrop styles (blurred album artwork or live wallpaper bokeh dither blur), and configurable text alignment (middle/center, left, right).
- Footprint sizing driven by widget size presets (Small, Medium [default], Large) and native font size (14–32px, default 20px).
- **Scaling Exception**: LyricsWidget is an explicit exception to GPU `scale` percentage transforms (`resizable: false` in `BackgroundWidgetWrapper`). GPU matrix scaling stretches offscreen `ShaderEffectSource` FBO textures used by the GLSL karaoke sweep, blurring font glyphs. It uses native font size and display size presets instead for 100% razor-sharp vector text rendering.

---

## 5. Input Masking Contract

- The `matushell:bgwidgets` window is fullscreen on `WlrLayer.Background` with **no input mask** (`mask: null`).
- Because it lives on the background layer, standard desktop windows, the status bar, and dock receive pointer events before they can reach the widget layer.
- Empty desktop clicks interact directly with the widget canvas (allowing drag and right-click lock toggling).

---

## 6. Multi-Style Widgets (Glass / Material / Blur)

Styleable widgets (`TodoWidget`, `CalendarWidget`, `TimersWidget`, `NotesWidget`, `MediaWidget`, `UserCardWidget`, `ImageConverterWidget` read `MatusConfig.backgroundWidgets.<widget>.style`) must follow the shared-content + style-token state machine pattern — one content tree per size mode, per-style differences resolved in a single token block, glass-only hairline borders. See [background-widget-styles.md](background-widget-styles.md) before creating or refactoring any of them.
