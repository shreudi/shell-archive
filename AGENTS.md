## Matushell - AI Coding Guide

### Project overview

Matushell is a custom Quickshell-based desktop shell for Hyprland. The core architecture (services, components, modules) is in place. The current phase focuses on refining structure, hardening patterns, and ensuring new features integrate smoothly into the established system.

### Core principles

- **Composability over complexity**: Build small, focused pieces that compose at higher levels. Avoid monolithic components that do too much.
- **Consistent patterns**: Follow existing conventions for naming, structure, animation, and data flow. When a pattern exists, use it — don't reinvent.
- **Never second-guess (ALWAYS use opensrc)**: When unsure if Quickshell supports something, or how other shell projects solved a problem, you MUST fetch the source using the `opensrc` tool (e.g. `npx opensrc fetch https://github.com/quickshell-mirror/quickshell`) and check. Don't assume limitations — the API surface is larger than it appears. Ask the user if still uncertain.
- **Reference before implementing**: Before building a component or pattern from scratch, check if a reference project already solved it. Fetch end4 for M3 components, DankMaterial for architecture, Caelestia for design patterns.
- **Respect local docs (CRITICAL DIRECTIVE: ACTUALLY READ LOCAL DOCS)**: `docs/` contains the author's design decisions and findings — they explain *why* things are done a certain way. You MUST read the relevant files in `docs/` *before* making any additions or changes to the codebase. **Crucially, `docs/constraints/performance.md` and `docs/constraints/gotchas.md` MUST ALWAYS BE READ on every coding task before modifying or writing code** — they contain hard compositor/Qt constraints, FBO leak traps, 8ms budget limits, and memory rules that prevent subtle bugs. Do not guess the architecture or visual tokens. Read the docs first. Inline comments (`//`) serve the same purpose in code — never remove them unless code is actually changed with user approval.
- **Hardcoded over token-soup**: Use a hardcoded base value times a scaling multiplier (e.g. `40 * Theming.paddingMultiplier`) — it's easier to read than tokens multiplied and added together. Use `Theming.*` tokens when it genuinely makes sense (colors, durations, curves); never hardcode a value without applying the relevant scaling multiplier.

### Research & Reference

Research priority ladder (always try higher first):

1. **opensrc** — Fetch and search GitHub repos for source code and implementation reference
2. **context7** — MCP doc queries for libraries/frameworks not in opensrc repos
3. **webfetch** — Final fallback for web-based research

#### opensrc tool

Clones repos into `~/.opensrc/repos/` for local source code access. After fetching, search the downloaded source to understand APIs, patterns, and implementations.

```bash
npx opensrc fetch <github-url>       # Fetch/update a repo
npx opensrc -h                        # Full usage help
```

Reference repositories:

| Repo | Fetch command | Purpose |
|------|--------------|---------|
| quickshell-mirror/quickshell | `npx opensrc fetch https://github.com/quickshell-mirror/quickshell` | **Primary source of truth** for all Quickshell APIs. Search before assuming a feature doesn't exist. Use for: understanding QS built-in services, checking API signatures, reading C++ source for exact behavior. |
| Axenide/Ambxst | `npx opensrc fetch https://github.com/Axenide/Ambxst` | **Unified Shell** — Use when building unified shell, docks, connected bar widgets. |
| pctrade/end4-pC | `npx opensrc fetch https://github.com/pctrade/end4-pC` | **M3 Expressive component reference** — chips, checkboxes, connected buttons, material shapes, and full M3 UI patterns. Use when building any M3-styled component. |
| AvengeMedia/DankMaterialShell | `npx opensrc fetch https://github.com/AvengeMedia/DankMaterialShell` | **Architecture & service best practices** — service structuring, process patterns, data flow. Use when designing new services or refactoring architecture. |
| caelestia-dots/shell | `npx opensrc fetch https://github.com/caelestia-dots/shell` | **Unique design patterns** — rounded-corner frag features, jelly-drop hugging panels, creative panel shapes. Use when building panels with curved screen-edge transitions. |
| zesis-shell/zesis | `npx opensrc fetch https://github.com/zesis-shell/zesis` | **High-performance patterns** — GPU procedural shaders (1D audio textures), 1x1 window VRAM downsizing, zero-allocation stream parsing, stationary cursor filtering, and native ellipse input masks. |

Rules:
- **ALWAYS spawn subagents (the `explore` agent via the Task tool) when exploring `opensrc` repositories.** Do not clutter your main context window by reading massive external files. Delegate the grep/glob/read search tasks to an explore subagent and ask it to report back exact API signatures or component patterns.
- **ALWAYS refetch/update when using `opensrc` to ensure you are looking at the latest git history.** You can force a clean fetch by removing the repository folder from `~/.opensrc/repos/` and running the fetch again. Use `npx opensrc -h` to list available commands.
- Never second-guess a Quickshell feature — search the quickshell source first
- When the user points to a reference project for a feature, fetch it and study the relevant code
- The fetched source is static and local — search it with grep/read tools for exact API understanding

### Skills & Documentation

Agent skills (`.pi/skills/`) provide specialized workflows. Load the relevant skill before starting a task:

| Skill | When to load |
|-------|-------------|
| `code-structure` | Adding new services, refactoring shared logic, deciding where code belongs (Services vs Components vs Modules), extracting repeated patterns |
| `frontend-design` | Creating new UI components, choosing design tokens, implementing animations, building M3 Expressive layouts, using the component catalog |
| `docs-writer` | Solved a non-obvious problem, discovered a reusable pattern, or made a design decision worth capturing for future reference |
| `refactor-readability` | Writing or refactoring QML code — naming, comment style, section ordering, separation of concerns |

Local documentation (`docs/`) encodes design decisions and findings specific to Matushell. These are NOT suggestions — they are the author's documented choices. Read the relevant doc before modifying any code it covers:

| Doc | Read before |
|-----|------------|
| `docs/architecture/unified-shell.md` | Modifying the unified shell surface, z-stack, input mask, overlays hosting, popout render contract, or reservation windows. |
| `docs/architecture/system-services.md` | Adding or refactoring background services, process execution, or hardware integrations. |
| `docs/architecture/zesis-optimizations.md` | High-performance patterns: GPU 1D textures, 1x1 VRAM reduction, zero-allocation parsing, cursor filtering. |
| `docs/architecture/bar-panels.md` | Modifying bar layout, adding bar config, dynamic loading, or panel positioning. |
| `docs/architecture/imports-and-vfs.md` | Adding new modules/directories, fixing "module not installed" errors, or understanding how Quickshell's scanner resolves imports. |
| `docs/ui/design-tokens.md` | Creating any new UI, altering spacing/padding/radius/colors, or editing theme configuration. |
| `docs/ui/components.md` | Using or modifying existing shared elements (buttons, sliders, confirm popup, details host). |
| `docs/ui/motion-and-shapes.md` | Adding visual transitions, height animations, swipe buffers, or edge curves. |
| `docs/constraints/performance.md` | **ALWAYS READ (MANDATORY FOR ALL TASKS)**: 8ms frame budget, GPU layer/FBO rules, zero-FBO `ClippingRectangle`, timer throttling, JSON parsing, process costs. |
| `docs/constraints/gotchas.md` | **ALWAYS READ (MANDATORY FOR ALL TASKS)**: Critical Wayland, Qt Scene Graph, FBO shadow trapping, `activePopups` lifecycle, seat grabs, and idle gotchas. |

### Project structure

```
Matushell/
├── backend/            # Go backend daemon & CLI (matus) — /tmp/matus.sock IPC & metrics
│   ├── cmd/matus/          # Entry point (run, shell, version, help)
│   └── internal/           # Daemon subsystems (server, supervisor, metrics, etc.)
├── Core/               # Global singletons (Theming, MatusConfig, MatusMotion, MatusState, MatusLogger, MatusDebounce, MatusOverlays, MatusAlerts, MatusTime) — qs.Core
├── Services/           # System service singletons (Audio, Network, Polkit, Daemon, etc.) + MatusStartService boot anchor — qs.Services
├── Components/         # Shared reusable UI building blocks — qs.Components.* (per-subfolder modules)
│   ├── Animations/           # Entrance animation presets (unprefixed) + MatusAnim/MatusColorAnim primitives
│   │   ├── PopAnim                # Opacity fade + scale settle pop-in
│   │   ├── SlideAnim              # Opacity fade + Translate slide-in
│   │   ├── ShapeSettleAnim        # Long expressive shape scale + rotate settle
│   │   ├── FadeAnim               # Opacity-only fade-in
│   │   └── RevealAnim             # Trigger-driven fade + slide reveal (auto replay on flip)
│   ├── Buttons/              # Clickable primitives
│   │   ├── MatusButton           # Icon + text button with active state
│   │   ├── MatusIconButton       # Icon-only button
│   │   ├── MatusResetButton      # Reset-to-default button
│   │   ├── MatusConnectedButton  # M3 connected segmented button group
│   │   ├── MatusSplitButton      # M3 split button (action half + flyout menu half)
│   │   └── MatusToggleSwitch     # Animated toggle switch
│   ├── Inputs/               # StyledTextInput — styled text input with border-on-focus
│   ├── Sliders/              # Slider primitives
│   │   ├── MatusSlider           # M3 Android-style slider primitive
│   │   └── MatusWaveSlider       # Wave-shaped media player seek bar
│   ├── Rows/                 # Row-layout primitives + settings rows
│   │   ├── MatusRowLayout        # Shared icon-circle + title/subtitle + right-slot row primitive
│   │   ├── MatusConnectedRow     # Clickable connected card row button (base of toggle/stepper/text-input rows)
│   │   ├── MatusSliderRow        # Hub settings row: label + slider + reset (connected-group style)
│   │   ├── MatusToggleRow        # Connected card row with a toggle switch
│   │   ├── MatusStepperRow       # Connected card row with a value stepper
│   │   └── MatusTextInputRow     # Settings row with styled text input + reset button
│   ├── Overlays/             # Overlay hosts & animators
│   │   ├── MatusCenteredModal    # Own-PanelWindow centered modal (confirm popup, power menu)
│   │   ├── MatusConfirmPopup     # Unified, highly configurable modal dialog (lazy body, destroyed after close)
│   │   ├── MatusDestroyableLoader # Loader with toggle/pending/timer pattern + retainOnClose modes
│   │   ├── MatusDetailHost       # Warm detail viewport host (warm loader, flushes on holder close)
│   │   └── MatusFloatingWindow   # Styled xdg toplevel window (Hub) with focus-restore handling
│   ├── Shapes/              # M3 Expressive shape library
│   │   ├── MaterialShape         # Wrapper exposing 35 shape presets (M3Shapes plugin, AUR qt6-m3shapes-git)
│   │   ├── MaterialStateCookie   # State morphing cookie shape
│   │   ├── MaterialLoadingIndicator # Morphing M3 shape loading
│   │   └── MaterialWatermark     # Decorative empty-state shape cluster
│   └── Visual/               # Decorators & indicators
│       ├── MatusCircularProgress   # M3-style circular progress indicator
│       ├── MatusConcavedRect       # Single-silhouette concaved card (ClippingRectangle body + RoundCorner fillets)
│       ├── MatusDivider            # Thin visual divider line
│       ├── MatusIcon               # Material Symbols icon text with variable-font axes
│       ├── MatusLoadingIndicator   # Indeterminate M3 disjoint linear loading
│       ├── MatusProgressIndicator  # Determinate M3 linear progress (gap + stop dot)
│       ├── MatusRipple             # Shared ripple overlay component
│       ├── MatusMaskedImage        # Image clipped to a rounded shape (native ClippingRectangle + fallback icon)
│       ├── MatusScrollBar          # Styled scrollbar
│       ├── MatusSpinner            # Rotating sync-icon spinner for loading/scanning states
│       └── RoundCorner             # Quarter-circle corner decorator for panels
├── docs/               # Best practices and implementation patterns
├── Shaders/            # GLSL fragment shaders (compiled to .qsb)
├── Modules/
│   ├── Background/     # Background surfaces (bottom layers, separate windows)
│   │   ├── Wallpaper/          # Wallpaper manager (Wallpaper host + WallpaperContent)
│   │   └── BackgroundWidgets/  # BackgroundWidgets canvas (host + Components/ + Visualiser/ + Clock/)
│   ├── Bar/            # Status bar
│   │   ├── BarContent.qml      # Bar host: widgets, sections, auto-hide (z2 in unified shell)
│   │   ├── BarAutoHideEvents.qml # Hyprland event handlers for the bar (smart auto-hide debounce)
│   │   ├── BarBackground.qml   # All bar-mode backgrounds (float/waterdrop/hugging), rendered inside ShellBackgrounds
│   │   ├── Components/         # Bar widget shells (MatusBarChrome, MatusBarGroup, MatusBarPillWidget, MatusBarIconWidget, MatusBarSection, MatusBarColorAnimation)
│   │   ├── Modal/              # Centered-modal panels (PowerMenu: hold-to-confirm power options)
│   │   ├── Popout/             # Bar popout system
│   │   │   ├── BarPopout.qml           # Popout host: content part of bar-widget panels (z3 in unified shell)
│   │   │   ├── BarPopoutBackground.qml # Connected-mode background of the active popout (rendered inside ShellBackgrounds)
│   │   │   ├── ControlCenter/  # Control center (ControlRow/SliderRow rows, detail rows + detail panels)
│   │   │   ├── MediaPlayer/    # Media player controller and lyrics viewer
│   │   │   ├── Notifications/  # Notification toasts (own popup window) + notification panel
│   │   │   ├── PowerProfile/   # CPU governor and power profiles manager
│   │   │   ├── SystemMonitor/  # Resource monitor popout (liquid + ring metric cards)
│   │   │   └── SystemTray/     # System tray popup
│   │   └── Widgets/            # Bar-specific widgets (Clock, Date, Workspaces, etc.)
│   ├── Drawers/        # Dock + launcher drawer
│   │   ├── DrawersContent.qml  # Drawer host: reveal geometry + hitboxes (z4 in unified shell)
│   │   ├── DrawerBackground.qml # Drawer background shape, rendered inside ShellBackgrounds
│   │   └── Widgets/            # Drawer widgets (each is a self-contained content module)
│   │       ├── Dock/                # Dock widget (app pins, running apps, reveal logic)
│   │       └── Launcher/            # Launcher widget (app search + commands)
│   │           ├── Components/      # Launcher sub-components (LauncherList)
│   │           └── Views/           # Dedicated view modes (App, Calculator, Clipboard, Emojis)
│   ├── Hub/            # Settings hub (regular xdg toplevel window; Pages/<Page>/{Home + Subpages/} + Components/)
│   ├── Lockscreen/     # Lock screen (WlSessionLock + PAM authentication)
│   ├── Osd/            # On-screen display (volume, brightness)
│   │   └── Components/     # OSD content cards (OsdProgress, OsdText)
│   ├── Polkit/         # Polkit authentication dialog (wraps Quickshell PolkitAgent)
│   ├── ScreenCorners/  # Screen corner rounding overlay (laptop bezel simulation)
│   ├── AreaPicker/     # Area selection & capture tools
│   │   ├── Common/         # Shared area selection overlay, mode picker, and visual indicators
│   │   ├── ScreenSnip/     # Screen snipper (freeze-frame region/window/fullscreen picker + preview thumbnail)
│   │   └── ScreenRecorder/ # Screen recorder (live region/window/fullscreen picker + gpu-screen-recorder)
│   └── UnifiedShell/   # Single matushell:shell surface (caelestia-style: one window, everything else is an Item)
│       ├── UnifiedShell.qml       # Thin entry: Variants over screens → ShellWindow
│       ├── ShellWindow.qml        # The ONE PanelWindow (namespace/layer/focus/mask + z-stack)
│       ├── ShellMask.qml          # Input Region tree over bar/drawers hitboxes
│       ├── ShellBackgrounds.qml   # Frame ring + hosts BarBackground/DrawerBackground/BarPopoutBackground (one blur layer)
│       ├── ShellOverlays.qml      # Hosted overlay panels (CC, notifications, media, tray, power menu, Hub)
│       ├── ShellShortcuts.qml     # All global shortcuts
│       └── ReservationWindows.qml # Invisible edge-space reservation windows
├── dots/               # Hyprland config snippets (keybinds for Matushell)
├── scripts/            # Shell backend & dev scripts
│   ├── internal/             # Shell runtime backend scripts (compile-shaders)
│   └── dev/                  # Development & CI tooling (check, fix, qmlformat, qml-lint-conventions, test-shortcuts)
└── shell.qml           # Entry point
```

### Architecture conventions

- Name global types with `Matus` prefix (Components/, Services/). Module files use plain descriptive names (e.g. `ConnectivitySection`, `BluetoothDetail`).
- Components accept props and emit signals — they do not access services directly.
- When a pattern repeats in 3+ places, extract it. See `code-structure` skill for the full four-tier component hierarchy and extraction decision flowchart.
- Keep modules scoped to a single feature; compose them at higher levels.
- All `PanelWindow` instances must set `WlrLayershell.namespace: "matushell:<component>"` via `Quickshell.Wayland`.
- Import group order: QtQuick > Qt* > Quickshell > M3Shapes > qs.Core > qs.Services > qs.Components.* > qs.Modules.* > relative imports (`.js` files only). Within each group, less-nested modules come first (e.g. `qs.Modules.Bar` before `qs.Modules.Bar.Components`).
- No `qmldir` files — Quickshell synthesizes module names from directory paths (`Core/` → `qs.Core`, `Components/Buttons/` → `qs.Components.Buttons`). Never create qmldir files; they break qmlls VFS resolution.
- All imports are absolute dotted `qs.*` paths. Relative imports (`import "../.."`) are only for `.js` files. See Ambxst shell convention.
- `.qmlls.ini` is gitignored and auto-generated by Quickshell on first run. It enables qmlls (VSCode QML language server) to resolve `qs.*` imports.
- **Scanner anchor imports** — Quickshell's VFS scanner is import-driven (follows `import` statements, NOT Loader source strings or Repeater models). Directories loaded dynamically are invisible to the scanner and get no synthesized qmldir, causing "module not installed" errors at runtime. Fix: add an `import qs.Modules.X.Y as XY` to the parent file that loads them dynamically. The `as` alias is mandatory to prevent type name conflicts (e.g. `qs.Modules.Bar.Widgets` exports `MediaPlayer` which shadows `qs.Modules.Bar.Popout.MediaPlayer`). See `docs/architecture/imports-and-vfs.md` for full details.

### Code write styling

QML code MUST follow the `refactor-readability` skill (`.pi/skills/refactor-readability/SKILL.md`) — its rules are authoritative for new and refactored code:

- **Separation of concerns**: Layout components focus purely on layout and presentation — keep logic out of them. Do not inline popup/overlay instantiations, their toggle connections, complex input masks, or `GlobalShortcut`/event bindings inside layout files. Centralize each concern in a dedicated sibling file (e.g. a `<Module>Overlays`, `<Module>Shortcuts`, or `<Module>Mask` file) — pick the split that matches the module's shape.
- **No underscore prefix**: NEVER prefix properties or functions with `_`, public or private. Distinguish private vs public API through grouping and comments (`// --- Local State ---`), not naming conventions.
- **Simplicity over verbosity**: Do not comment obvious code — only comment *why*, never *what*. Do not create properties that merely mirror another property or signal. Don't set both `implicitWidth` and `Layout.preferredWidth` to the same value — Layout wins, so the `implicit*` declaration is dead; pick one. Prefer a component's preset API (e.g. `MatusButton.Size.M`) over overriding internal sizing properties with arbitrary numbers.
- **Property grouping & documentation**: Reusable components (instantiated in multiple files, or intended as library types) must declare a `// --- Public API ---` header above their public properties and signals; single-use files don't need it. Group properties logically with structured header comments (`// --- Public API ---`, `// --- Layout & Geometry ---`, `// --- Local State ---` — whichever fit the file). `// --- Name ---` decorator style marks formal API groupings; plain `// Name` comments mark UI section navigation above layouts. Every major UI layout/container gets exactly ONE comment on the line above it describing what it does — never multi-line per property, never zero on a non-trivial layout block.
- **Code & section ordering** (every QML file): `id` → `property` declarations (API → internal → animations) → `signal` declarations → JavaScript `functions` → object properties (bindings) → child objects → inline `component` declarations (at the end). Inside `Connections` blocks, place signal handler functions BEFORE properties/bindings like `target` or `enabled`.
- **Flat module hierarchies**: Prefer flat, shallow module structures over deep folder nesting (`Modules/Bar`, `Modules/Drawers` rather than `Modules/Foo/Bar/Baz`).
- Comments may be edited, restructured, and simplified during refactors, provided critical architectural rationale is preserved.

> Note: existing code predates these rules (underscore prefixes, token-heavy expressions) and has NOT been migrated — do not rename existing identifiers unless explicitly asked.

### Lazy loading

- Rarely accessed modules (Hub) use a `Loader` with `active: false`, a `pendingToggle` flag, and a short `Timer` (100ms) to handle the async lifecycle — see `Components/Overlays/MatusDestroyableLoader.qml` for the reference pattern.
- Notification toasts are preloaded asynchronously during idle frames at startup using Quickshell `LazyLoader` with `loading: true` (they must catch incoming events on boot). Frequently-toggled panels (ControlCenter, NotificationPanel, MediaPlayer, PowerProfile) use warm `MatusDestroyableLoader { retainOnClose: true }` — loaded on first toggle, retained on close, flushed on sleep/screen-off. The ControlCenter loader sets `asynchronous: true` (it is the known slow case) so incubation spreads across frames instead of blocking one.

### Service startup

Services are `pragma Singleton` and only instantiated when first referenced. Boot-critical services (those whose hosting panels are destroy-on-close) are force-instantiated in one place — `Services/MatusStartService.qml` — referenced from `shell.qml`:
- **Daemon**: `MatusDaemonService` connects to the Go daemon Unix socket (`/tmp/matus.sock`) and dispatches broadcast metrics/events.
- **Audio**: referenced by `Osd.qml` (always loaded — a `Connections { target: ... }` binding; JS-only references do NOT instantiate singletons)
- **Weather, Resources**: referenced by bar widgets (always loaded)
- **Network, Bluetooth, Mpris, Battery, PowerProfile, Idle, NightLight, Display, Face, System, Gpu**: anchored by `MatusStartService.qml` (their panels — ControlCenter, MediaPlayer, PowerProfile, SystemMonitor — are warm/destroy-on-close, so they'd otherwise construct mid-open: Display's ddcutil detection chain and Face/System reads were visibly stalling CC's first open; Gpu also pre-warms its detection and history buffers before the monitor popout's first open).
- **Alarm, Timer, Stopwatch, Pomodoro**: anchored by `MatusStartService.qml` — they must run with their Dashboard popout closed: alarms fire at boot without the clock view ever being opened, and running timers/stopwatch/pomodoro keep counting while it's closed (tabs rehydrate from service bindings on reopen). `MatusNetworkUsageService` is currently dormant (no UI consumer since the SystemMonitor revamp) and therefore NOT anchored.

When adding a new service that needs to run at startup, add a reference to it in `Services/MatusStartService.qml`.

### Logging

- Always use `MatusLogger` (imported via `qs.Core`) for all logging — never use raw `console.log/warn/error`.
- `MatusLogger.log(tag, msg)` for debug info, `warn(tag, msg)` for warnings, `error(tag, msg)` for errors.
- `debug` defaults to `false` in production. Set to `true` temporarily when debugging.
- Use a short uppercase tag identifying the module (e.g. `"Aud"`, `"Net"`, `"CC"`, `"Bri"`).
- Log meaningful state transitions: service refreshes, user actions, errors, and config changes.
- **Debugging:** When debugging animation timing, lifecycle issues, or unexpected behavior, set `MatusLogger.debug = true` and add `MatusLogger.log` calls at every step of the execution chain to trace the flow. Remove debug logs and reset `debug` to `false` after the issue is resolved — do not leave temporary debug logging in committed code.

### Linting and formatting

#### QML Frontend (`scripts/dev/`):
- Run `./scripts/dev/check.sh` after meaningful QML changes; it fails on formatting or convention violations.
- Run `./scripts/dev/fix.sh` to auto-format. Safe to use: it formats via `qmlformat.py`, which drives the same qmlls binary as the VS Code Qt/QML extension, so CLI and format-on-save always agree.
- Never use the system `qmlformat` binary (Qt 6.11): it chokes on `pragma ComponentBehavior` files and emits buggy output (`return ;`, float rewrites, member reordering).
- Two-stage pipeline: `qmlformat.py` (whitespace/indentation, runs first) → `qml-lint-conventions.py` (Qt coding conventions, runs second and has final authority on ordering).
- Files that crash qmlls are reported as `SKIPPED` and left untouched.
- Convention rules: file structure, import ordering, section ordering, section separators, blank lines around braces.

#### Build & lint (root Makefile):
- Run `make` (or `make build`) to compile `backend/bin/matus`.
- Run `make fmt` to format all Go source files with `go fmt ./...`.
- Run `make vet` to run Go static analyzer.
- Run `make lint` to run `fmt`, `vet`, and `golangci-lint` (if installed).
- Run `make test` to run all Go tests.
- Run `make clean` to remove build artifacts.
- Run `make qml-fmt` to format QML, `make qml-check` to check formatting/conventions, `make qml-all` to do both.

### Performance considerations

The QML thread is single-threaded (~8ms frame budget). Full guidelines in **`docs/constraints/performance.md`** — covering `layer.enabled` usage, Process spawn costs, `FileView` vs Process, JS engine limitations, JSON.parse patterns, lazy loading, incremental model updates, and more. Read before adding new services, animations, or frequently-updating components.

### Testing shortcuts and OSD

- Global shortcuts are triggered via Hyprland using Lua expression dispatch:
  - In QML: `Hyprland.dispatch("hl.dsp.global('matushell:<name>')")` (requires `import Quickshell.Hyprland`)
  - In shell scripts: `hyprctl dispatch "hl.dsp.global('matushell:<name>')"`
- Keybinds are defined in Lua:
  - Core window-management binds: `dots/hypr/hyprland/keybinds.lua` (always loaded, shell-agnostic)
  - Shell-specific binds (matushell globals, gestures): `dots/hypr/shell/matus.lua` (loaded only when `current-shell == "matus"`)
  - Syntax: `hl.bind("<keyspec>", hl.dsp.global("matushell:<name>"))` or `hl.bind("<keyspec>", hl.dsp.exec_cmd("<cmd>"), { locked = true })`
- When adding new GlobalShortcuts or OSD types: add the shortcut in the relevant module, add the keybind in the appropriate `.lua` file, and add a test case in `scripts/dev/test-shortcuts.sh`, but DO NOT RUN THEM LET USER MANUALLY RUN AND TEST AND NEVER RUN THIS YOURSELF.
- OSD architecture uses a split approach — see `docs/architecture/system-services.md` section 3 for details:
  - **Audio**: XF86Audio Hyprland binds intentionally omitted (wireplumber handles natively, causes double-step). OSD reacts to Pipewire changes via `Connections` on `MatusAudioService`. PC users bind volume to non-XF86 keys (Super+up/down) via `GlobalShortcut`.
  - **Brightness**: GlobalShortcut-based (no double-fire issue on laptops). Both XF86 and fallback binds use GlobalShortcuts.
  - **CC sliders**: call `suppressOsd()` on the service before changing values to prevent redundant OSD when user is already interacting with a visible control.
  - **Startup**: `suppressOsd` flag with 2s timer prevents false OSD from initial service reads.

### Wayland namespaces

All `PanelWindow` instances use a `matushell:<component>` namespace via `WlrLayershell.namespace`. This is required for consistent Hyprland layer rules.

| Panel | Namespace |
|-------|-----------|
| Unified Shell (bar + dock + frame ring + all overlay content) | `matushell:shell` |
| Space reservation (bar top + dock bottom) | `matushell:reservation` |
| Confirm popup (CC detail panels, Dock) | `matushell:cc:popup` |
| Power Menu | `matushell:powermenu` |
| Notifications (popups) | `matushell:notifpopup` |
| OSD | `matushell:osd` |
| Lockscreen | `n/a — WlSessionLockSurface, not PanelWindow` |
| Screen Corners | `matushell:screencorners` |
| Screen Snipper (picker overlay, mode picker, preview thumbnail) | `matushell:snip`, `matushell:snippicker`, `matushell:snippreview` |
| Color Picker (loupe overlay) | `matushell:colorpicker` |
| Wallpaper | `matushell:wallpaper` |
| Background Widgets & Visualiser | `matushell:bgwidgets` |

> Control Center, Media Player, Notification Panel, Power Profile, and System Tray are no longer separate `PanelWindow` surfaces — they render as `Item` children inside the unified `matushell:shell` surface via `BarPopout` (`Modules/Bar/Popout/`). Only `MatusCenteredModal` (Confirm popup, Power Menu) still creates its own `PanelWindow` and consumes a `windowNamespace`. Hub is a regular toplevel window matched by Hyprland window rules (class + title), not a layer surface.

Layer rules are defined in `dots/hypr/shell/matus.lua` (static rules) and dynamically injected by `MatusConfig.updateHyprlandIgnoreAlpha` (blur/ignore_alpha based on user config). Both target the `^matushell:.*` regex pattern. When adding a new `PanelWindow`, always:
1. Import `Quickshell.Wayland`
2. Set `WlrLayershell.namespace: "matushell:<name>"`
3. The `no_anim` rule applies automatically via `^matushell:.*`. Add an explicit `blur = false` rule if the surface has no visual content.

### Design tokens

Visual properties use tokens from `Core/Theming.qml` or hardcoded base values scaled by the relevant `Theming.*Multiplier` — never raw unscaled values. See `frontend-design` skill for the complete token reference and usage patterns.

- **Adding tokens**: New tokens go in `Core/Theming.qml` with correct multiplier, documented in `docs/ui/design-tokens.md`
- **Scale multipliers**: `fontMultiplier`, `paddingMultiplier`, `spacingMultiplier`, `radiusMultiplier` (all 0–10, default 5)
- **Colors**: from `matugen`, not scaled. Use `Theming.withAlpha(color, opacity)` for transparency
- **Animation**: `MatusMotion.duration*`/`MatusMotion.curve*` for scheme-aware motion (spatial curves overshoot in the Expressive scheme; effects curves never do). Non-spring motion uses the plain duration ladder (`durationShort1`–`durationExtraLong4`) with the `curveStandard*`/`curveEmphasized*` easing family
- **Specific values (preferred over token decomposition)**: When a dimension is highly context-specific (e.g., a row base of `50 * Theming.paddingMultiplier`, a detail viewport height like `228 * Theming.paddingMultiplier`), use a hardcoded base number multiplied by the relevant `Theming.*Multiplier` — do NOT decompose it into a sum of individual tokens. This keeps specific layout math readable, traceable, and easy to adjust. The multiplier must always be applied so the value still scales with the user's config.
