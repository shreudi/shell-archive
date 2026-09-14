# Desktop Widgets (BackgroundWidgets)

Interactive widgets on a click-through bottom-layer canvas (`matushell:bgwidgets`), ported from end4's widget system but simplified.

## Drag mechanism — imperative position, canvas protocol (end4 AbstractWidget style)

The wrapper applies position **imperatively** (`applyConfigPosition()` in `Component.onCompleted`, snap+commit on release) and the child MouseArea drags the holder directly (`drag.target: holder`, clamped via `drag.minimum/maximumX/Y`). There is deliberately **no declarative x/y binding** on the wrapper — early ports had `x: clampX(initialX)` and drag-proxy `Binding { when: dragging }` machinery, and x silently never moved.

Gotchas that caused this design, all verified via MatusLogger traces:

- **An anchored `Loader` force-stretches its loaded root item** (`anchors.fill` on the Loader wrote the wrapper's width to the full canvas, sometimes sticking, destroying declarative bindings). The widget Loader must stay unanchored — it sizes to the widget's implicit size, so wrapper coords equal canvas coords.
- Clamping uses the host canvas, not `parent` (a proxied parent can't be trusted for bounds).
- Positions are imperative, so they are only clamped at creation and drag end — the wrapper re-runs `applyConfigPosition()` on canvas width/height changes, or a resolution shrink leaves the widget permanently off-screen and ungrabbable.
- Never divide a `Theming.*Multiplier` token by the raw config scale — the multipliers are already normalized to ~1.0 at default (`0.6 + scale * 0.08`). The first CookieClock port rendered at 46px instead of 230px this way.

## Canvas protocol (end4 WidgetCanvas-lite)

`gridCanvas` exposes `isWidgetCanvas: true` plus `setDragging(active)` / `setCenterActive(xActive, yActive)`. Wrappers find it by walking up parents (`findCanvas`), report drag state (drives grid-line visibility) and center-snap proximity (drives the guide highlight). Position persistence flows through `positionCommitted` → `MatusConfig.backgroundWidgets.clock.analog.x/y`, `clock.digital.x/y`, or `atAGlance.x/y` — end4's `leastBusy`/placementStrategy wallpaper-analysis machinery is intentionally not ported.

Lock state is **runtime-only** on the canvas (`gridCanvas.locked`, default unlocked; right-click a widget toggles it for all widgets) — deliberately not in config; grid snapping size is single-sourced on `gridCanvas.gridSize` (default 24px) and consumed by both `BackgroundWidgetWrapper` and `WidgetGridLines`. Widget configuration and styling are managed via the Hub's Style subpages (`AnalogClockSettings`, `DigitalClockSettings`, `AtAGlanceSettings`, `VisualiserSettings`). Cookie rotation is runtime-only: disabling continuous rotation settles the cookie back to upright, so no separate reset action exists.

## Input — no mask, ever

The window is fullscreen on `WlrLayer.Bottom` with **no input mask**. The first port invented a `Region`-tree mask (passthrough everywhere except the active widget) — it never delivered a single pointer event to the surface (widget completely inert: no drag, no right-click unlock), while logging zero errors. end4 and notchshell both ship the same layer with fullscreen input and no mask; windows above this layer get clicks first, so the only swallowed clicks are on the empty desktop, which has no handler in Hyprland anyway.

Grid lines are visible only mid-drag (`gridCanvas.dragging`), never as a persistent "edit mode" — a permanent grid overlay reads as a broken desktop.

## Widget position sentinel

`MatusConfig.backgroundWidgets.clock.analog.x/y` defaults to a fixed top-left placement (`194`/`144`), while `clock.digital.x/y` defaults to `0`/`0`. The host's `x > 0` check treats 0/negative as "unset" and centers instead — a self-heal path for stale garbage values or unpositioned widgets. Known quirk: parking a widget at exactly snapped (0,0) re-centers it on reload — accepted, not worth config surgery.

## Port gotcha — double-scaled sizes

`Theming.*Multiplier` tokens are **normalized to ~1.0 at default** (`0.6 + scale * 0.08`, config scale default 5). The first CookieClock port divided by the raw scale again (`230 * Theming.paddingMultiplier / 5` → 46px instead of 230px, `/ 5` on every font size). Correct form is always `base * Theming.multiplier` with no normalization division.

## Weather card + pill (end4-pC / pedro ports)

`Weather/Weather.qml` (card) ports end4-pC's `modules/ii/background/widgets/weather/WeatherWidget.qml`: a primary-container card with size modes 1x1/1x2/1x3 (widths 132/276/420, 12px gap, 120px card height) plus an expanded 2x3 six-tile metric grid on 1x3 (`weather.card.expanded`). Port decisions:

- **Data**: end4 reads OpenWeather via a hardcoded-key service; here everything comes from the shared `MatusWeatherService` (Open-Meteo), extended with `is_day,precipitation,cloud_cover,surface_pressure` + `daily=sunrise,sunset` (all additive — bar widget/AtAGlance unaffected). The service also swaps `clear_day`/`partly_cloudy_day` to their `_night` variants at night (end4-style day/night glyphs).
- **Visibility metric dropped**: Open-Meteo only exposes `visibility` in the hourly block, not `current`; the 1x3 metric row uses cloud cover + pressure instead, and the 2x3 grid's sixth tile is cloud cover (keeps the 3x2 grid even).
- **Resize**: the wrapper's horizontal handle emits `widthResized`; the host snaps the width to the nearest mode at midpoints 204/348. end4's vertical drag-to-expand gesture needs dy tracking the wrapper doesn't provide, so expand lives in the Hub settings row (`WeatherSettings`) instead.
- **Geometry/typography unscaled** like the other desktop widgets (port constants preserved: radius 30 card / 20 tiles, 40px header temp).
- **Colors**: each mode exposes `backgroundColor` + `accentColor` picked from `Theming.singleRoles` (primary / primaryContainer / surface / inverseSurface) via `ColorPaletteGrid`; on-colors are derived with `Theming.roleOnColor` (M3 pairing — text always contrasts its container), and tile tints re-derive from the picked roles.
- Mode contents are direct children toggled by `visible`, NOT a `Loader` with `sourceComponent:` — inline `component` declarations are types, not referencable objects, so bare identifiers in a `sourceComponent` binding throw `ReferenceError` at runtime (only `Component { id: ... }` works there).

`Weather/WeatherPill.qml` (pill) ports pedro's default `WeatherWidget.qml` (240x240 vertical stadium, black-weight temperature top-right with the unit sign stripped, condition glyph bottom-left) but replaces pedro's PNG icon with the DashboardWeather treatment: a Cookie9Sided primary shape with `ShapeSettleAnim` settle beneath a static `MatusIcon`, on `surfaceContainerHigh` instead of the card's `primaryContainer`.
