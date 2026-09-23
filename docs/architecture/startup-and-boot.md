# Startup & Graceful Loading Architecture
`Keywords: boot, startup, shellReady, configLoaded, reveal, fade-in, baked defaults, pre-registration, MatusOverlays, visibility gate, opacity gate, exclusive zone`

The shell boots into a single graceful fade-in from a true black frame. Every visible `PanelWindow` gates its reveal on one readiness flag so nothing paints with stale/default config. Sequence: black frame → config + content load → `shellReady` flips → content fades in over `MatusMotion.durationMedium1` (250ms).

---

## 1. The `shellReady` Gate

`Core/MatusOverlays.qml:14`:
```qml
readonly property bool shellReady: MatusConfig.configLoaded
    && barContent !== null
    && drawersContent !== null
```
Flips true once config is loaded and both content modules have completed `onCompleted`. Colors are NOT in the gate — they're valid from frame 1 via baked defaults (section 3), so there is never an unstyled frame to wait out.

---

## 2. Visibility Gating — Two Patterns

Pick by what the surface does.

### 2.1 Opacity-gate (surface must pre-register with compositor)
Use when the `PanelWindow` must stay mapped so the first user toggle is lag-free. Keep `visible: true`, gate content `opacity`:
```qml
property real revealOpacity: MatusOverlays.shellReady ? 1.0 : 0.0
Behavior on revealOpacity {
    NumberAnimation {
        duration: MatusMotion.durationMedium1
        easing.type: Easing.BezierSpline
        easing.bezierCurve: MatusMotion.curveEmphasizedDecel
    }
}
// each content child: opacity: <panel>.revealOpacity
```
Used by `ShellWindow` (`Modules/UnifiedShell/ShellWindow.qml`).

### 2.2 Visible-gate (surface only reserves exclusive zone)
Use for invisible space-reservation windows. A hidden layer surface reserves NO exclusive zone, so gating `visible` until ready prevents the compositor from reserving default-config space then jumping to saved space (visible tiling reflow). Additionally, unmapping empty reservation windows (`exclusiveZone <= 0`) avoids unnecessary layer-shell surfaces:
```qml
visible: MatusOverlays.shellReady && !screenScope.fullscreenDisabled && exclusiveZone > 0
```
Used by all 4 `ReservationWindows` (`ReservationWindows.qml`).

> **Rule:** opacity-gate if the surface must pre-register; visible-gate if it only reserves space.

---

## 3. Baked Theming Defaults

`Theming` starts pre-populated with a baked-in dark/light M3 fallback palette (`fallbackPalette` in `Theming.qml`) so every color token resolves from frame 1, before the internal palette file loads. `parseColors()` overwrites it on `colorFile` load (dark→dark delta, imperceptible). On parse failure, the baked defaults remain — the shell stays styled.

### 3.1 Wallpaper manager disable (`wallpaper.enabled`)

`MatusConfig.wallpaper.enabled` (default `true`) is the master switch for the wallpaper manager. When `false`:
- `Wallpaper {}` is instantiated unconditionally in `shell.qml` (`shell.qml:24`). A `LazyLoader` gated by `activeAsync: MatusConfig.configLoaded && MatusConfig.wallpaper.enabled` lives inside `Modules/Background/Wallpaper/Wallpaper.qml:10` — so no `matushell:wallpaper` surfaces register and `MatusWallpaperService` is never force-instantiated when disabled (its boot anchor, `wpServiceAnchor`, lives in `WallpaperContent.qml:17`). Setting `wallpaper.enabled` to `false` at runtime destroys the loaded component and reclaims its RAM.
- `MatusMatugenService.maybeStartupRecolor()` / `recolor()` / `runRecolor()` early-return — Matushell never spawns `matugen image`.
- The bar widget (`isWidgetVisible` case in `BarContent.qml`), the picker `GlobalShortcut` (Loader-gated), and dependent `ThemeSettings` rows are hidden.

**Color pipeline stays decoupled.** `Theming.colorFile` (the `FileView` watching `~/.cache/matushell/colors.json`) is independent of the service — it picks up palette writes from any matushell-initiated recolor (or a custom generator via `$output`). `setThemeMode()`/`toggleTheme()` skip `recolorRequested()` when disabled and rely on the already-set `currentTheme` to flip palettes from the baked defaults or cached output.

---

## 4. Black Boot Backdrop

The `Wallpaper` PanelWindow uses `color: "black"` (`WallpaperContent.qml:81`) for a true black first frame. The in-card `baseColor` Rectangle (`Theming.surface`) handles normal crossfade fallback only.

---

## 5. Service Boot Anchoring

Services are `pragma Singleton`, instantiated on first reference.
- **Daemon Socket Gateway:** `MatusDaemonService` establishes connection to `$XDG_RUNTIME_DIR/matus.sock` (fallback `/tmp/matus.sock`) on startup.
- **Naturally Loaded:** Audio/Display via `Osd.qml`, Weather/CPU/Memory via bar widgets.
- **Anchored via `MatusStartService.qml`:** Services whose hosting panels are destroy-on-close or warm loaders (Daemon, Matugen, Network, Bluetooth, Mpris, Battery, PowerProfile, Idle, NightLight, Display, Face, System, Gpu, Wallpaper) are force-referenced in `Services/MatusStartService.qml`, instantiated from `shell.qml:25`. Without it they'd load only on first panel open, too late for idle inhibition, battery polling, daemon socket streaming, or pre-warming GPU detection. Add new boot-critical services there, not as scattered property bindings on `ShellRoot`.

This does NOT conflict with the "no central boot coordinator" anti-pattern below — that concerns *surface reveal* gating, not service instantiation.

---

## 7. Anti-Patterns

*   **Don't map a visible `PanelWindow` ungated.** New always-on surfaces MUST gate their reveal on `MatusOverlays.shellReady` — opacity-gate (2.1) or visible-gate (2.2).
*   **No central boot coordinator.** Each surface gates itself. No `BootManager`, no phased state machine, no N-boolean aggregator.
*   **No `colorsLoaded` flag.** Baked defaults make it redundant — adding it would only lengthen the black-frame window without preventing any defect.
*   **No synchronous config rewrite.** Investigated and deferred; the gating makes it unnecessary. Revisit only if the ~10–50ms black-frame window becomes perceptible.
