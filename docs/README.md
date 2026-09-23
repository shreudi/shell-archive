# Matushell Documentation Directory

This directory contains the developer documentation and design constraints for Matushell. It is structured hierarchically to serve as a fast context lookup for both humans and AI agents.

## Directory Map

### 1. Architecture

- **[unified-shell.md](architecture/unified-shell.md)**
  - _Keywords:_ unified shell, matushell:shell, ShellWindow, ShellMask, ShellBackgrounds, ShellOverlays, ShellShortcuts, ReservationWindows, MatusOverlays, BarPopout, BarPopoutBackground, z-stack, input mask, popout, caelestia.
  - _Focus:_ The single-surface architecture — file responsibilities (modeled after caelestia's drawers), the MatusOverlays coordination hub, the two-part popout render contract, and what deliberately stays outside the unified surface.
- **[system-services.md](architecture/system-services.md)**
  - _Keywords:_ services, API, Pipewire, Bluetooth, UPower, Battery, Network, Daemon, Go, socket, IPC, wallpaper, matugen, weather, lyrics, display, powerprofiles, cava, recorder, nightlight, screencopy, keyboard_locks, cliphist, colorpicker.
  - _Focus:_ Hybrid service architecture combining native Quickshell C++ APIs with the compiled Go backend daemon over socket (`matus.sock`).
- **[background-widgets.md](architecture/background-widgets.md)**
  - _Keywords:_ background widgets, desktop widgets, canvas, drag, grid snap, cookie clock, pixel clock, stacked clock, wrapper, visualiser, pickableRoles, roleColor, WlrLayer.Bottom, bgwidgets, input mask.
  - _Focus:_ The interactive bottom-layer widget canvas: imperative drag/snap/persist protocol, runtime-only lock, cookie/pixel/stacked clock styles, and embedded audio visualiser.
- **[bar-panels.md](architecture/bar-panels.md)**
  - _Keywords:_ bar, hugging mode, flat mode, PanelWindow, dynamic widgets, widgets, layout, anchoring, panel position, system tray.
  - _Focus:_ Status bar layout dynamics, widget loading, and window positioning rules.
- **[drawers.md](architecture/drawers.md)**
  - _Keywords:_ drawers, dock, launcher, PanelWindow, hugging shape, input mask, exclusive zone, Wayland.
  - _Focus:_ Unification of the Dock and Launcher into a fluid, bottom-anchored drawer.
- **[imports-and-vfs.md](architecture/imports-and-vfs.md)**
  - _Keywords:_ imports, VFS, scanner, qmldir, qmlls, module not installed, scanner anchor, dynamic loading, Loader, Repeater, VSCode, linting, qmlformat.
  - _Focus:_ How Quickshell's import-driven scanner resolves `qs.*` modules from directory paths, synthesizes qmldirs, and the anchor-import rule for dynamically-loaded modules.
- **[startup-and-boot.md](architecture/startup-and-boot.md)**
  - _Keywords:_ boot, startup, shellReady, configLoaded, reveal, fade-in, race condition, baked defaults, pre-registration, black frame.
  - _Focus:_ The `shellReady` readiness gate, baked color defaults, and the two visibility-gating patterns (opacity vs visible) that produce a single graceful fade-in instead of a default-config snap.
- **[zesis-optimizations.md](architecture/zesis-optimizations.md)**
  - _Keywords:_ zesis, performance, GPU shaders, 1D texture, ShaderEffectSource, scheduleUpdate, 1x1 window, wantsMinimalSize, VRAM, zero-allocation parser, athroisma, on-demand daemon, RegionShape.Ellipse, stationary cursor, mapToGlobal.
  - _Focus:_ Architectural patterns and optimizations from the Zesis shell: GPU 1D textures, VRAM downsizing on idle, zero-allocation parsers, stationary cursor filtering, and native ellipse input masks.

### 2. User Interface (UI)

- **[design-tokens.md](ui/design-tokens.md)**
  - _Keywords:_ tokens, fonts, spacing, padding, radius, sizes, colors, variable axes, scale multiplier, MatusConfig, Material 3, M3.
  - _Focus:_ Core design tokens, theme configurations, scales, and M3 Expressive specifications.
- **[components.md](ui/components.md)**
  - _Keywords:_ MatusButton, MatusSlider, MatusSliderRow, MatusDetailHost, MatusConfirmPopup, MatusBarPillWidget, BarPopout, MatusCenteredModal, MatusRowLayout, MatusOverlays, MatusWaveSlider, MatusSplitButton, RoundCorner, API.
  - _Focus:_ Shared component library documentation and usage parameters.
- **[motion-and-shapes.md](ui/motion-and-shapes.md)**
  - _Keywords:_ animation, spatial, effects, spring, overshoot, duration, easing, curves, height animation, swipe buffer, hugging shape, PathCubic, detail expand.
  - _Focus:_ Animation systems, transition timing, panel scaling, viewport clipping, and edge curves.
- **[advanced-masking.md](ui/advanced-masking.md)**
  - _Keywords:_ masking, MultiEffect, ShaderEffectSource, transparency, alpha blending, FBO, white edge artifact, drop shadow, shadow-flatten, hole-cutting mask, maskInverted, layer.enabled, unified shell.
  - _Focus:_ The two `MultiEffect` masking patterns (shadow-flatten and hole-cutting) used to build seamless transparent shell surfaces under Hyprland blur.
- **[font-rendering.md](ui/font-rendering.md)**
  - _Keywords:_ fonts, NativeTextRendering, fontconfig, variable axes, variableAxes, Google Sans Flex, Material Symbols, MatusIcon, hinting, hintslight, grayscale, renderType.
  - _Focus:_ Font rendering pipeline (native FreeType vs distance-field), fontconfig policy, variable-font axes, icon component, and tabular figures.

### 3. Constraints & Gotchas

- **[performance.md](constraints/performance.md)**
  - _Keywords:_ performance, budget, 8ms, layer.enabled, process spawn, FileView, SystemClock, JSON.parse, pragma library, ListModel, debounce, updateOnRelease.
  - _Focus:_ Strict rules and constraints to prevent main-thread jank and UI stuttering.
- **[gotchas.md](constraints/gotchas.md)**
  - _Keywords:_ gotchas, IdleMonitor, seat grab, dpms, session lock, FileView, JsonAdapter, Region, ScriptModel, binding loop.
  - _Focus:_ Silent failures, race conditions, and Wayland compositor limitations with their corresponding workarounds.

### 4. Plans

- Add temporary plans here, only use and add if user requests it specifically to be written in `docs/plans`.

---

## AI Agent Navigation Guide

When tasked with modifying, refactoring, or adding features to Matushell:

1.  **If adding system monitoring or network/audio logic:** Read `constraints/performance.md` first to understand polling and process constraints, then check `architecture/system-services.md` for patterns.
2.  **If animating heights or sliding panels:** Read `ui/motion-and-shapes.md` and check `constraints/performance.md` for `layer.enabled` restrictions.
3.  **If creating new UI components:** Check `ui/design-tokens.md` to ensure all properties use `Theming` tokens, then review existing API designs in `ui/components.md`.
4.  **If implementing idle, lock screen, or config persistence:** Read `constraints/gotchas.md` to avoid compositor-killing bugs.
