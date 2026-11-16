# Startup & Graceful Loading Architecture

<!--
Agent Navigation Card:
- Domain: Shell Boot Sequence, Readiness Gating, and Service Anchoring
- Primary Code Locations: `quickshell/shell.qml`, `quickshell/Core/MatusOverlays.qml`, `quickshell/Services/MatusStartService.qml`, `quickshell/Modules/UnifiedShell/ShellWindow.qml`
- Key Symbols: `shellReady`, `revealOpacity`, `MatusStartService`, `fallbackPalette`, `fullscreenDisabled`
- Related Docs: .agents/docs/architecture/unified-shell.md, .agents/docs/architecture/system-services.md, .agents/docs/backend/architecture.md
- Relevant Skills: code-structure, backend-dev
-->

## 1. The `shellReady` Gate

Matushell boots into a single graceful fade-in from a true black frame. Every visible surface gates its visual presentation on the `shellReady` readiness flag in `quickshell/Core/MatusOverlays.qml`:

```qml
readonly property bool shellReady: MatusConfig.configLoaded
    && barContent !== null
    && drawersContent !== null
```

- Flips `true` once configuration is fully parsed from disk and both `BarContent` and `DrawersContent` have completed instantiation.
- Theme colors are **not** part of the gate because `Theming.qml` provides immediate baked fallback colors (`fallbackPalette`), guaranteeing zero unstyled frames.

---

## 2. Surface Visibility Gating Strategies

| Surface Type | Gating Strategy | Implementation | Purpose |
| :--- | :--- | :--- | :--- |
| **Unified Shell Window** (`ShellWindow.qml`) | **Opacity Gate** | `property real revealOpacity: MatusOverlays.shellReady && !fullscreenDisabled ? 1.0 : 0.0` with `Behavior on revealOpacity` | Maps the Wayland surface immediately on frame 1 so the compositor pre-allocates layer resources, then fades content in over 250ms (`MatusMotion.durationMedium1`). Gated on `!fullscreenDisabled` for direct scanout when fullscreen windows occupy the display. |
| **Content loaders** (`barContentLoader`, `overlaysLoader`, `drawersContentLoader`) | **Creation Gate** | `active: isPrimary && MatusConfig.configLoaded` | `BarContent`/`DrawersContent` must be born with the **real** config: created earlier they evaluate `reveal` against default config (bar visible, dock enabled), then visibly retract right after the fade-in (the always-hide bar / disabled dock boot flash). Their `revealProgress` Behaviors are additionally held until `shellReady` so the first reveal application lands instantly — visible bars never slide in on boot. |
| **Reservation Windows** (`ReservationWindows.qml`) | **Visible Gate** | `visible: MatusOverlays.shellReady && exclusiveZone > 0` | Keeps reservation strips unmapped until ready, preventing jarring window tiling jumps during boot. |

---

## 3. Baked Theming Defaults

`quickshell/Core/Theming.qml` contains a pre-compiled M3 dark/light palette (`fallbackPalette`). Every color role resolves synchronously on frame 1.
- `Theming.colorFile` (inotify `FileView`) asynchronously watches `~/.cache/matushell/colors.json`.
- When custom Matugen colors load, properties rebind seamlessly with zero visual pop or layout shift.

---

## 4. Boot-Anchored Singletons (`quickshell/Services/MatusStartService.qml`)

In QML, `pragma Singleton` objects are only instantiated when first referenced. Services that must run in the background (even when their UI panels are closed or destroy-on-close) are anchored inside `quickshell/Services/MatusStartService.qml`, which is instantiated in `quickshell/shell.qml`:

### Anchored Services List
1. **Core Gateway:** `MatusDaemonService` (maintains `$XDG_RUNTIME_DIR/matus.sock` socket connection).
2. **Connectivity:** `MatusNetworkService`, `MatusBluetoothService`.
3. **Hardware & Power:** `MatusBatteryService`, `MatusPowerProfileService`, `MatusIdleService`, `MatusDisplayService`, `MatusGpuService`, `MatusGamemodeService`.
4. **Media & System:** `MatusMprisService`, `MatusFaceService`, `MatusSystemService`, `MatusWallpaperService`, `MatusMatugenService`, `MatusLyricsService`, `MatusNotificationService`.
5. **Productivity Timers:** `MatusAlarmService`, `MatusTimerService`, `MatusStopwatchService`, `MatusPomodoroService` (ensures alarms, timers, and stopwatches continue ticking while Dashboard popout is closed).

Non-anchored services (such as `MatusNightLightService`) are consumer-gated via `MatusServiceRef` (`qs.Core`).

---

## 5. Anti-Patterns & Best Practices

- **Never map an interactive layer surface ungated:** Always bind `opacity: revealOpacity` or `visible: shellReady`.
- **Never execute hardware or external daemon control logic ungated on `MatusConfig.configLoaded`:** Singletons instantiated at frame 1 evaluate properties against QML fallback defaults before config is loaded from disk. External orchestration (e.g. `MatusWallpaperService.syncWalldUnload`) must guard on `MatusConfig.configLoaded` to prevent spurious boot unload commands.
- **No monolithic state machines:** Avoid complex multi-phased boot orchestrators; let individual components reactively bind to `shellReady`.
- **Zero synchronous filesystem stalls:** Do not block UI thread startup with synchronous file I/O or CLI commands.
