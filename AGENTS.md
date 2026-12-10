## Matushell - AI Coding Guide

### Project overview

Matushell is a custom Quickshell-based desktop shell for Hyprland. The core architecture (services, components, modules) is in place. The current phase focuses on refining structure, hardening patterns, and ensuring new features integrate smoothly into the established system.

### Start here — before writing any code

Work through these three steps on every task:

1. **Load the relevant skill** (`.agents/skills/<name>/SKILL.md`) — see the Skills table below.
2. **Read the relevant `.agents/docs/` files** — always `.agents/docs/constraints/performance.md` and `.agents/docs/constraints/gotchas.md`, plus any doc whose domain you touch (see the Local docs table below).
3. **Research external references** via `opensrc` when unsure about Quickshell APIs or how other shells solved the problem — see the Research section below.

Do not guess the architecture, visual tokens, or motion system. Everything is documented — read first, then write.

### Skills

Agent skills (`.agents/skills/`) provide specialized workflows. Load the relevant skill before starting a task:

| Skill                  | When to load                                                                                                                                                                                  |
| ---------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `code-structure`       | Adding new services, refactoring shared logic, deciding where code belongs (Core vs Services vs Components vs Modules vs Backend), boot anchoring, extracting repeated patterns            |
| `frontend-design`      | Creating new UI components, choosing design tokens & multipliers, Material 3 Expressive aesthetics (ii-p3drovfx, end4-pC, Caelestia), component catalog reuse, M3 motion ladder              |
| `backend-dev`          | Developing or refactoring Go daemon subsystems in `backend/`, Unix socket IPC (`matus.sock`), dux-shell/dux-go Wayland proto patterns, skwd-walld delegation (client/supervision/reconciliation), POSIX shm screencopy, process supervision    |
| `code-review`          | Reviewing code quality against Qt conventions, token multipliers, strict 8ms performance budget, Wayland gotchas, bar widget chrome rules, and Go backend standards         |
| `docs-writer`          | Solved a non-obvious problem, discovered a reusable pattern, or made a design decision worth capturing for future reference in `.agents/docs/` (with Agent Navigation Cards)                        |
| `code-convention`       | Writing or refactoring QML code — naming, clean building-block comments, section ordering, separation of concerns. Its rules are **authoritative** for new and refactored code (see Code write styling below) |
| `prime`                | Initializing context for a new agent session by reviewing codebase structure, master docs index, backend architecture, and core constraints                                                  |

### Local docs

`.agents/docs/` encodes the author's design decisions and findings specific to Matushell — they explain _why_ things are done a certain way. These are NOT suggestions. Read the relevant doc before modifying any code it covers; never remove inline comments (`//`) that carry this rationale unless the code is actually changed with user approval.

| Doc                                         | Read before                                                                                                                                               |
| ------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `.agents/docs/constraints/performance.md`           | **ALWAYS (mandatory for every task)**: 8ms frame budget, GPU layer/FBO rules, single-FBO `ClippingRectangle`, timer throttling, JSON parsing, process costs |
| `.agents/docs/constraints/gotchas.md`               | **ALWAYS (mandatory for every task)**: Critical Wayland, Qt Scene Graph, FBO shadow trapping, `activePopups` lifecycle, seat grabs, and idle gotchas      |
| `.agents/docs/backend/architecture.md`              | Modifying or adding Go daemon subsystems, process supervisor lifecycle, or native Wayland (`dux-go` / `wlr-screencopy`) integrations                      |
| `.agents/docs/backend/ipc-protocol.md`              | Adding or changing daemon IPC JSON actions, outbound events, parameter schemas, or socket message framing                                                 |
| `.agents/docs/backend/skwd-integration.md`          | Modifying the skwd-walld integration (all-types wallpaper delegation, supervision/reconciliation), touching the walld contract, or planning Wallpaper Engine support |
| `.agents/docs/backend/cli-reference.md`             | Modifying CLI commands, flags, environment variables, or Quickshell IPC forwarding                                                                        |
| `.agents/docs/architecture/unified-shell.md`        | Modifying the unified shell surface, z-stack, input mask, overlays hosting, popout render contract, or reservation windows                                |
| `.agents/docs/architecture/bar-panels.md`           | Modifying status bar layout, widget engine, grouping chrome (`MatusBarGroup`/`MatusBarChrome`), or auto-hide                                              |
| `.agents/docs/architecture/bar-popouts.md`          | Modifying or adding bar popouts (Dashboard, Media, Tray), two-part render contract, or anchoring math                                                      |
| `.agents/docs/architecture/island-and-dashboard.md` | Modifying the Dynamic Island (rest/expanded faces, morph), dashboard top-edge hosting, or island backgrounds                                               |
| `.agents/docs/architecture/quick-toggles.md`        | Modifying the Control Center quick-toggles grid (`Sidebar/ControlCenter/QuickToggles/`), toggle faces, or the state adapter                                |
| `.agents/docs/architecture/drawers.md`              | Modifying Dock, app launcher, launcher views, taskbar tracking (`MatusTaskbarService`), command registry, or drawer morph transitions                     |
| `.agents/docs/architecture/settings-hub.md`         | Modifying Settings Hub window, page/component registries, subpages navigation, or settings rows                                                           |
| `.agents/docs/architecture/hub-tones.md`            | Understanding or creating Hub color tones, chapter palettes, surface tiering (row vs well vs frame), and illustrator theming                               |
| `.agents/docs/architecture/capture-and-overlays.md` | Modifying Screen Snipper, Screen Recorder, Loupe Color Picker, Lockscreen (`WlSessionLock`), Polkit agent, or centered modals                             |
| `.agents/docs/architecture/system-services.md`      | Adding or refactoring background services, process execution, hardware integrations, or the OSD split architecture (section 3)                            |
| `.agents/docs/architecture/ipc-and-cli.md`          | Adding or modifying Quickshell IPC handlers (`quickshell/Modules/Ipc/`) callable via `matus shell`                                                                   |
| `.agents/docs/architecture/background-widgets.md`   | Modifying desktop canvas widgets (`bgwidgets`), imperative drag/snap protocol, clocks, weather, or background visualiser                                  |
| `.agents/docs/architecture/background-widget-styles.md` | Creating or refactoring styleable widgets (glass/material/blur — Todo, Calendar, Timers, Notes, Media, UserCard): style token state machine, shared content tree, glass-only hairlines |
| `.agents/docs/architecture/startup-and-boot.md`     | Modifying startup readiness gate (`shellReady`), opacity/visible gating, or service boot anchoring (`MatusStartService`)                                  |
| `.agents/docs/architecture/imports-and-vfs.md`      | Adding new modules/directories, fixing "module not installed" errors, or understanding how Quickshell's scanner resolves imports                          |
| `.agents/docs/ui/design-tokens.md`                  | Creating any new UI, altering spacing/padding/radius/colors, or editing theme configuration                                                               |
| `.agents/docs/ui/colours-hierarchy.md`              | Choosing surface colors — the Caelestia-aligned tonal hierarchy (which tier a surface belongs to)                                                         |
| `.agents/docs/ui/components.md`                     | Using or modifying existing shared elements (text/icon primitives, buttons, sliders, confirm popup, details host)                                        |
| `.agents/docs/ui/font-rendering.md`                 | Adding text or icon elements, choosing weights/axes, or handling scaled/animated text (Native vs Qt rendering)                                          |
| `.agents/docs/ui/motion-and-shapes.md`              | Adding visual transitions, height animations, swipe buffers, or edge curves                                                                               |
| `.agents/docs/ui/advanced-masking.md`               | Fixing seams/white-fringing on layered transparent surfaces, or using MultiEffect shadow-flatten / hole-cut masking                                       |
| `.agents/docs/ui/shell-silhouettes.md`              | Understanding or extending shell silhouettes — blob field feeders/descriptors, corner tables, or the static MatusConcavedRect Hub card                     |

### Research & reference

Research priority ladder (always try higher first):

1. **opensrc** — Fetch and search GitHub repos for source code and implementation reference
2. **context7** — MCP doc queries for libraries/frameworks not in opensrc repos
3. **webfetch** — Final fallback for web-based research

**Never second-guess a Quickshell feature** — search the quickshell source first. Don't assume limitations; the API surface is larger than it appears. If still uncertain, ask the user.

#### opensrc tool

Clones repos into `~/.opensrc/repos/` for local source code access. The fetched source is static and local — search it with grep/read tools for exact API understanding.

```bash
npx opensrc fetch <github-url>       # Fetch/update a repo
npx opensrc -h                        # Full usage help
```

Reference repositories:

| Repo                                                                              | Purpose                                                                                                                                  |
| --------------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------- |
| [P3DROVFX/ii-p3drovfx](https://github.com/P3DROVFX/ii-p3drovfx)                   | **Material designs inspiration** — illogical-impulse based Hyprland shell with M3 Expressive patterns                                    |
| [pctrade/end4-pC](https://github.com/pctrade/end4-pC)                             | **Material designs inspiration & M3 Expressive components** — chips, checkboxes, connected buttons, material shapes, full M3 UI patterns |
| [quickshell-mirror/quickshell](https://github.com/quickshell-mirror/quickshell)   | **Primary source of truth** for all Quickshell APIs: built-in services, API signatures, C++ source for exact behavior                    |
| [duxlabs-dev/dux-shell](https://github.com/duxlabs-dev/dux-shell)                 | **Go backend** reference — daemon architecture, service structuring, IPC patterns                                                        |
| [liixini/skwd-deck](https://github.com/liixini/skwd-deck)                         | **Wallpaper delegation runtime** — `skwd-walld` source of truth: `wall-proto` wire protocol, RPC catalog, playback watchers, config model  |
| [liixini/skwd-paper](https://github.com/liixini/skwd-paper)                       | **Wallpaper renderer** — the wgpu layer-shell renderer `skwd-walld` supervises; rendering/composition behavior beneath the shell          |
| [caelestia-dots/shell](https://github.com/caelestia-dots/shell)                   | **Unified shell & best code practices** — one-surface architecture, rounded-corner frag features, jelly-drop hugging panels              |

Rules:

- **ALWAYS refetch before using** to ensure you see the latest git history. Force a clean fetch by removing the repo folder from `~/.opensrc/repos/` first.
- **ALWAYS spawn explore subagents when exploring opensrc repositories** — never grep/read massive external files in your main context. Delegate the search and ask for exact API signatures or component patterns back.
- **Reference before implementing**: before building a component or pattern from scratch, check if a reference project already solved it (ii/end4 for M3 designs and components, dux-shell for the Go backend, Caelestia for the unified shell and code practices, skwd-deck/skwd-paper for the wallpaper delegation wire contract and rendering behavior). When the user points to a reference project, fetch it and study the relevant code.

### Core principles

- **Composability over complexity**: Build small, focused pieces that compose at higher levels. Avoid monolithic components that do too much.
- **MatusText for text, MatusIcon for icons**: Every UI label uses `MatusText` (`quickshell/Components/Visual/MatusText.qml`) — never a bare `Text`. Every Material Symbols glyph uses `MatusIcon` — never bare text with `fontFamilyIcon`. Intentional bare-`Text` survivors (Titan One display fonts, TextArea font-passthrough placeholders) carry a `// matus-text-keep: <reason>` marker. See `.agents/docs/ui/components.md` §6.0 and `.agents/docs/ui/font-rendering.md`.
- **Consistent patterns**: Follow existing conventions for naming, structure, animation, and data flow. When a pattern exists, use it — don't reinvent.
- **Hardcoded over token-soup**: Use a hardcoded base value times a scaling multiplier (e.g. `40 * Theming.paddingMultiplier`) — easier to read than tokens multiplied and added together. Use `Theming.*`/`MatusMotion.*` tokens when it genuinely makes sense (colors, durations, curves); never hardcode a value without applying the relevant scaling multiplier.

### Project structure

```
Matushell/
├── backend/            # Go backend daemon & CLI (matus) — $XDG_RUNTIME_DIR/matus.sock IPC & metrics (see "Go backend" section)
│   ├── cmd/matus/          # Entry point (run, shell, version, help)
│   └── internal/           # Daemon subsystems (server, supervisor, metrics, etc.)
├── quickshell/         # Shell surface — entry shell.qml, qs.* import root
│   ├── assets/               # Fonts, wallpapers, emoji DB (referenced via relative QML paths)
│   ├── Core/                 # Global singletons (Theming, MatusConfig, MatusMotion, MatusState, MatusLogger, MatusDebounce, MatusOverlays, MatusTime, MatusEditMode, EditModeLogic, EditModeMath.js, MatusWidgetRegistry) — qs.Core
│   ├── Services/             # System service singletons (Audio, Network, Polkit, Daemon, etc.) + MatusStartService boot anchor — qs.Services
│   ├── Components/           # Shared reusable UI building blocks — qs.Components.* (per-subfolder modules)
│   │   ├── Animations/           # Entrance animation presets (unprefixed) + MatusAnim/MatusColorAnim primitives
│   │   │   ├── PopAnim                # Opacity fade + scale settle pop-in
│   │   │   ├── SlideAnim              # Opacity fade + Translate slide-in
│   │   │   ├── ShapeSettleAnim        # Long expressive shape scale + rotate settle
│   │   │   ├── FadeAnim               # Opacity-only fade-in
│   │   │   ├── RevealAnim             # Trigger-driven fade + slide reveal (auto replay on flip)
│   │   │   ├── MatusJelly             # Velocity-driven squash/stretch spring for blob feeders (close-biased)
│   │   │   ├── MatusJellySurface      # Blob + optional dent spring pair driving one closing surface's outputs
│   │   │   ├── MatusSlapJelly         # Slap-class MatusJelly preset for frame-band close slaps
│   │   │   ├── MatusNotchJelly        # Notch-reveal MatusSlapJelly preset (reduced speed — shared blob reveal recipe)
│   │   │   └── BlobJelly.js           # Shared blob-field jelly motion math (extents, rects, dents, matrices)
│   │   ├── Buttons/              # Clickable primitives
│   │   │   ├── MatusButton           # Icon + text button with active state
│   │   │   ├── MatusChip             # Compact pill chip (preserves stadium pill when active, morphs on press)
│   │   │   ├── MatusIconButton       # Icon-only button
│   │   │   ├── MatusResetButton      # Reset-to-default button
│   │   │   ├── MatusConnectedButton  # M3 connected segmented button group
│   │   │   ├── MatusSplitButton      # M3 split button (action half + flyout menu half)
│   │   │   └── MatusToggleSwitch     # Animated toggle switch
│   │   ├── Inputs/               # StyledTextInput — styled text input with border-on-focus
│   │   ├── Sliders/              # Slider primitives
│   │   │   ├── MatusSlider           # M3 Android-style slider primitive
│   │   │   └── MatusWaveSlider       # Wave-shaped media player seek bar
│   │   ├── Rows/                 # Row-layout primitives + settings rows
│   │   │   ├── MatusRowLayout        # Shared icon-circle + title/subtitle + right-slot row primitive
│   │   │   ├── MatusConnectedRow     # Clickable connected card row button (base of toggle/stepper/text-input rows)
│   │   │   ├── MatusSliderRow        # Hub settings row: label + slider + reset (connected-group style)
│   │   │   ├── MatusToggleRow        # Connected card row with a toggle switch
│   │   │   ├── MatusStepperRow       # Connected card row with a value stepper
│   │   │   └── MatusTextInputRow     # Settings row with styled text input + reset button
│   │   ├── Overlays/             # Overlay hosts & animators
│   │   │   ├── MatusCenteredModal    # Own-PanelWindow centered modal (confirm popup, power menu)
│   │   │   ├── MatusConfirmPopup     # Unified, highly configurable modal dialog (lazy body, destroyed after close)
│   │   │   ├── MatusDetailHost       # Warm detail viewport host (native loader, flushes on holder close / 5m idle)
│   │   │   └── MatusFloatingWindow   # Styled xdg toplevel window (Hub) with focus-restore handling
│   │   ├── Shapes/              # M3 Expressive shape library
│   │   │   ├── MaterialShape         # Wrapper exposing 35 shape presets (M3Shapes plugin, AUR qt6-m3shapes-git)
│   │   │   ├── MaterialStateCookie   # State morphing cookie shape
│   │   │   ├── MaterialLoadingIndicator # Morphing M3 shape loading
│   │   │   └── MaterialWatermark     # Decorative empty-state shape cluster
│   │   └── Visual/               # Decorators & indicators
│   │       ├── MatusCircularProgress   # M3-style circular progress indicator
│   │       ├── MatusConcavedRect       # Static one-path concave card for Hub chrome/illustrations; animated shell silhouettes use BlobField
│   │       ├── MatusDivider            # Thin visual divider line
│   │       ├── MatusIcon               # Material Symbols icon text with variable-font axes
│   │       ├── MatusLoadingIndicator   # Indeterminate M3 disjoint linear loading
│   │       ├── MatusProgressIndicator  # Determinate M3 linear progress (gap + stop dot)
│   │       ├── MatusRipple             # Shared ripple overlay component
│   │       ├── MatusSlotRipple         # Bar-widget slot ripple (seam-aware corners)
│   │       ├── MatusMaskedImage        # Image clipped to a rounded shape (native ClippingRectangle + fallback icon)
│   │       ├── MatusScrollBar          # Styled scrollbar
│   │       ├── MatusSpinner            # Rotating sync-icon spinner for loading/scanning states
│   │       ├── MatusText               # Standard text primitive (variable-axis weights, axes override) — use for ALL text
│   │       └── RoundCorner             # Quarter-circle corner decorator for panels
│   ├── Shaders/              # GLSL fragment shaders (compiled to .qsb)
│   ├── Modules/
│   │   ├── Background/       # Background surfaces (bottom layers, separate windows)
│   │   │   ├── Wallpaper/          # Wallpaper manager (Wallpaper host + WallpaperContent + WallpaperLayerLifecycle)
│   │   │   ├── DesktopMenu/        # Desktop right-click menu (per-screen window + card)
│   │   │   ├── EditMode/           # Background widget edit mode (chrome, toolbar, catalog drawer, widget menu/options)
│   │   │   └── BackgroundWidgets/  # BackgroundWidgets canvas (host + Components/ + Visualiser/ + Clock/)
│   │   ├── Bar/              # Status bar
│   │   │   ├── BarContent.qml      # Bar host: widgets, sections, auto-hide (z2 in unified shell)
│   │   │   ├── BarAutoHideEvents.qml # Hyprland event handlers for the bar (smart auto-hide debounce)
│   │   │   ├── BarGeometry.qml       # Single bar geometry source (orientation/edge, startPos/endPos, anchorFor)
│   │   │   ├── BarState.qml          # Bar reveal/auto-hide state owner
│   │   │   ├── Background/           # All bar-mode backgrounds (float/waterdrop/hugging), rendered inside ShellBackgrounds; BarFieldShapes feeds connected silhouettes to the blob field
│   │   │   ├── Hitboxes/             # Bar hover zones + section/island input hitboxes
│   │   │   ├── Components/         # Bar widget shells (MatusBarChrome, MatusBarGroup, MatusBarPillWidget, MatusBarIconWidget, MatusBarSection, MatusBarColorAnimation)
│   │   │   ├── Modal/              # Centered-modal panels (PowerMenu: hold-to-confirm power options)
│   │   │   ├── Sidebar/            # Edge-docked sidebar host: multi-view pages (ControlCenter/ with QuickToggles, Notifications/, placeholder), detail dialogs (Dialogs/), background
│   │   │   ├── Popout/             # Bar popout system
│   │   │   │   ├── BarPopout.qml           # Popout host: content part of bar-widget panels (z3 in unified shell)
│   │   │   │   ├── BarPopoutBackground.qml # Connected-mode background of the active popout (rendered inside ShellBackgrounds)
│   │   │   │   ├── ActiveWindow/   # Active window details popout
│   │   │   │   ├── Dashboard/      # Dashboard popout (home, clock/timer, music, notes, weather views)
│   │   │   │   ├── MediaPlayer/    # Media player controller and lyrics viewer
│   │   │   │   ├── PowerProfile/   # CPU governor and power profiles manager
│   │   │   │   ├── SystemMonitor/  # Resource monitor popout (liquid + ring metric cards)
│   │   │   │   └── SystemTray/     # System tray popup
│   │   │   ├── Island/             # Dynamic Island capsule (rest/expanded faces, workspaces flash, power menu, polkit card, backgrounds)
│   │   │   └── Widgets/            # Bar-specific widgets (Clock, Date, Workspaces, etc.)
│   │   ├── Drawers/          # Dock + launcher drawer
│   │   │   ├── DrawersContent.qml  # Drawer host: reveal geometry + hitboxes (z4 in unified shell)
│   │   │   ├── DrawerBackground.qml # Drawer background shape, rendered inside ShellBackgrounds
│   │   │   ├── Dock/                # Dock widget (app pins, running apps, reveal logic)
│   │   │   └── Launcher/            # Launcher widget (app search + commands)
│   │   │       ├── Components/      # Launcher sub-components (LauncherList)
│   │   │       └── Views/           # Dedicated view modes (App, Calculator, Clipboard, Emojis)
│   │   ├── Hub/              # Settings hub (regular xdg toplevel window; Pages/<Page>/{Home + Subpages/} + Components/)
│   │   ├── Notifications/    # Notification domain root module: toast popup window (matushell:notifpopup) + shared cards/view/components
│   │   ├── Lockscreen/       # Lock screen (WlSessionLock + PAM authentication)
│   │   ├── Osd/              # On-screen display (volume, brightness)
│   │   │   └── Components/         # OSD content cards (OsdProgress, OsdText)
│   │   ├── Polkit/           # Polkit authentication dialog (wraps Quickshell PolkitAgent)
│   │   ├── ScreenCorners/    # Screen corner rounding overlay (laptop bezel simulation)
│   │   ├── Overview/         # Workspace overview (overview window + workspace grid + thumbnails)
│   │   ├── AreaPicker/       # Area selection & capture tools
│   │   │   ├── Common/         # Shared area selection overlay, mode picker, and visual indicators
│   │   │   ├── ScreenSnip/     # Screen snipper (freeze-frame region/window/fullscreen picker + preview thumbnail)
│   │   │   └── ScreenRecorder/ # Screen recorder (live region/window/fullscreen picker + gpu-screen-recorder)
│   │   └── UnifiedShell/     # Single matushell:shell surface (caelestia-style: one window, everything else is an Item)
│   │       ├── UnifiedShell.qml       # Thin entry: Variants over screens → ShellWindow
│   │       ├── ShellWindow.qml        # The ONE PanelWindow (namespace/layer/focus/mask + z-stack)
│   │       ├── ShellMask.qml          # Input Region tree over bar/drawers hitboxes
│   │       ├── ShellBackgrounds.qml   # Frame ring + hosts BarBackground/DrawerBackground/BarPopoutBackground (one blur layer)
│   │       ├── BlobField.qml          # SDF blob field: one-pass smooth-union silhouette shader (frame ring + all connected chrome)
│   │       ├── BlobFieldShapes.js     # Shared field descriptor helpers (edgeCorners dock-edge corner table, edgeShape strips)
│   │       ├── ShellOverlays.qml      # Hosted overlay panels (sidebar CC/notifications, media, tray, power menu, Hub)
│   │       ├── ShellShortcuts.qml     # All global shortcuts
│   │       └── ReservationWindows.qml # Invisible edge-space reservation windows
│   └── shell.qml             # Entry point (run via `qs -p <repo>/quickshell/shell.qml`)
├── .agents/            # Agent context (skills + project docs)
│   ├── skills/         # Specialized agent workflows (SKILL.md per skill)
│   └── docs/           # Best practices and implementation patterns
├── dots/               # Hyprland config snippets (keybinds for Matushell)
└── scripts/            # Shell backend & dev scripts
    ├── internal/             # Shell runtime backend scripts (compile-shaders)
    └── dev/                  # Development & CI tooling (check, fix, qmlformat, qml-lint-conventions, test-shortcuts)
```

### Go backend (`matus` daemon & CLI)

The Go side lives entirely under `backend/` — entry point `cmd/matus/main.go`, subsystems in `internal/`. The daemon owns everything that must outlive or offload from the QML thread, and QML talks to it only via `quickshell/Services/MatusDaemonService` (Unix socket, newline-delimited JSON).

**CLI commands** (`matus <command>`): `run` (start daemon + supervise Quickshell; `-d` detach, `--no-qs` daemon-only), `kill`, `logs` (`-f` follow, `-o` previous session), `shell <target> <method>` (invoke QML IPC handlers directly from the CLI), `wallpaper`, `theme`, `skwd` (`status|pause|resume|apply|stop|start` for the walld wallpaper daemon), and toggles `dnd`/`gamemode`/`keepawake`/`cava` (`enable|disable|toggle|status`), `version`.

**Runtime**: socket at `$XDG_RUNTIME_DIR/matus.sock` (fallback `/tmp/matus.sock`); pid file, logs, and cache in `~/.cache/matushell/`. The server broadcasts metrics/events to all connected clients and dispatches inbound actions; per-connection write mutexes keep the JSON framing intact.

**Subsystems** (`internal/`, one package per concern, types in `types.go`):

| Package      | Responsibility                                                              |
| ------------ | --------------------------------------------------------------------------- |
| `server`     | Socket server: client lifecycle, broadcast fan-out, action dispatch         |
| `supervisor` | Runs and supervises the Quickshell child process (clean env & signal forwarding) |
| `metrics`    | System metrics collectors (CPU, disk, GPU, memory, network)                 |
| `matugen`    | Material You theme generation, wallpaper thumbnails, scheme hashing         |
| `skwd`       | skwd-walld integration (animated wallpaper delegation, supervision, reconciliation) |
| `cava`       | Cava audio visualiser data                                                  |
| `clipboard`  | Clipboard history                                                           |
| `display`    | Display/brightness control (ddcutil)                                        |
| `keyboard`   | Keyboard state/layout                                                       |
| `lyrics`     | Lyrics fetching + LRC parsing                                               |
| `nightlight` | Night light / color temperature                                             |
| `power`      | Power profiles / state                                                      |
| `recorder`   | Screen recording (gpu-screen-recorder)                                      |
| `screenshot` | Screen capture (wlr-screencopy + shared memory buffers)                     |
| `weather`    | Weather data fetching                                                       |
| `proto`      | Wayland protocol code generation (`make generate`)                          |
| `logger`     | Daemon logging                                                              |

**Rules**: keep subsystems self-contained — no cross-package reach-ins except through `server` action handlers; every subsystem gets table-driven tests (`make test`); log via `internal/logger`, never raw `fmt.Println`.

### Architecture conventions

- Name global types with `Matus` prefix (quickshell/Components/, quickshell/Services/). Module files use plain descriptive names (e.g. `ConnectivitySection`, `BluetoothDetail`).
- Components accept props and emit signals — they do not access services directly.
- When a pattern repeats in 3+ places, extract it. See `code-structure` skill for the full four-tier component hierarchy and extraction decision flowchart.
- Keep modules scoped to a single feature; compose them at higher levels. Prefer flat, shallow module structures over deep folder nesting (`quickshell/Modules/Bar`, `quickshell/Modules/Drawers` rather than `quickshell/Modules/Foo/Bar/Baz`).
- All `PanelWindow` instances must set `WlrLayershell.namespace: "matushell:<component>"` via `Quickshell.Wayland` (see Wayland namespaces below).
- Import group order: QtQuick > Qt* > Quickshell > M3Shapes > qs.Core > qs.Services > qs.Components.* > qs.Modules.* > relative imports (`.js` files only). Within each group, less-nested modules come first (e.g. `qs.Modules.Bar` before `qs.Modules.Bar.Components`).
- No `qmldir` files — Quickshell synthesizes module names from directory paths (`quickshell/Core/` → `qs.Core`, `quickshell/Components/Buttons/` → `qs.Components.Buttons`). Never create qmldir files; they break qmlls VFS resolution. All imports are absolute dotted `qs.*` paths; relative imports are only for `.js` files.
- `.qmlls.ini` is gitignored and auto-generated by Quickshell on first run. It enables qmlls (VSCode QML language server) to resolve `qs.*` imports.
- **Scanner anchor imports** — Quickshell's VFS scanner is import-driven (follows `import` statements, NOT Loader source strings or Repeater models). Directories loaded dynamically are invisible to the scanner and get no synthesized qmldir, causing "module not installed" errors at runtime. Fix: add an `import qs.Modules.X.Y as XY` to the parent file that loads them dynamically. The `as` alias is mandatory to prevent type name conflicts (e.g. `qs.Modules.Bar.Widgets` exports `MediaPlayer` which shadows `qs.Modules.Bar.Popout.MediaPlayer`). See `.agents/docs/architecture/imports-and-vfs.md` for full details.

### Code write styling

QML code MUST follow the `code-convention` skill (`.agents/skills/code-convention/SKILL.md`) — its rules are authoritative for new and refactored code:

- **Separation of concerns**: Layout components focus purely on layout and presentation — keep logic out of them. Do not inline popup/overlay instantiations, their toggle connections, complex input masks, or `GlobalShortcut`/event bindings inside layout files. Centralize each concern in a dedicated sibling file (e.g. a `<Module>Overlays`, `<Module>Shortcuts`, or `<Module>Mask` file) — pick the split that matches the module's shape.
- **Clean property naming (`_` for internal state)**: Prefix private or internal properties, helper functions, and throwaway bindings with `_` (e.g. `property bool _updatingFromUser: false`, `readonly property var _: { ... }`). This follows Caelestia shell best practices and provides clean visual distinction without requiring artificial comment banners.
- **Simplicity over verbosity & no AI essay headers**: Never place multi-line descriptive summaries, AI architecture essays, or verbose headers at the top of files. At most, include a single 1-line description of purpose/usage for shared/reusable components; omit top comments entirely for single-use or self-explanatory files. Do not comment obvious code. Do not create properties that merely mirror another property or signal. Don't set both `implicitWidth` and `Layout.preferredWidth` to the same value — Layout wins, so the `implicit*` declaration is dead; pick one. Prefer a component's preset API (e.g. `MatusButton.Size.M`) over overriding internal sizing properties with arbitrary numbers.
- **Building-block UI comments (human, greppable)**: No artificial decorative banners (`// --- Public API ---`, `// --- Local State ---`, `// --- Layout & Geometry ---`, `// --- Functions ---`). Structure files naturally using standard Qt ordering. Inside the UI tree, use simple, human building-block comments directly above major containers or key actionable controls (e.g. `// Left column for clock visualiser`, `// Clear button`, `// Search bar`) so the file is fast to skim and easily greppable. Never write wordy comments per property.
- **Code & section ordering** (every QML file): Standard Qt convention ordering: `id` → `property` declarations (public API first, then internal `_` properties, then animations) → `signal` declarations → JavaScript `functions` → object properties (bindings) → child objects → inline `component` declarations (at the end). Inside `Connections` blocks, place signal handler functions BEFORE properties/bindings like `target` or `enabled`.

### Design tokens

Visual properties use tokens from `quickshell/Core/Theming.qml` or hardcoded base values scaled by the relevant `Theming.*Multiplier` — never raw unscaled values. See `frontend-design` skill and `.agents/docs/ui/design-tokens.md` / `.agents/docs/ui/colours-hierarchy.md` for the complete reference.

- **Adding tokens**: New tokens go in `quickshell/Core/Theming.qml` with correct multiplier, documented in `.agents/docs/ui/design-tokens.md`
- **Scale multipliers**: `fontMultiplier`, `paddingMultiplier`, `spacingMultiplier`, `radiusMultiplier` (all 0–10, default 5)
- **Colors**: from `matugen`, not scaled. Use `Theming.withAlpha(color, opacity)` for transparency
- **Specific values (preferred over token decomposition)**: When a dimension is highly context-specific (e.g., a row base of `50 * Theming.paddingMultiplier`, a detail viewport height like `228 * Theming.paddingMultiplier`), use a hardcoded base number multiplied by the relevant `Theming.*Multiplier` — do NOT decompose it into a sum of individual tokens. The multiplier must always be applied so the value still scales with the user's config.

### Motion & animation (Material 3)

Animations speak M3 motion language — spatial (position/size, may overshoot in the Expressive scheme) vs effects (opacity/color/blur, never overshoot), standard vs emphasized easing. Every animation must resolve to tokens from `quickshell/Core/MatusMotion.qml` — never a raw millisecond value or an `Easing.*` type. Climb this ladder in order:

1. **Entrance presets** (`quickshell/Components/Animations/`, always first choice): `PopAnim` (fade + scale settle), `SlideAnim` (fade + slide-in), `FadeAnim` (opacity only), `RevealAnim` (trigger-driven fade + slide, auto-replays on flip), `ShapeSettleAnim` (long expressive shape settle). If an entrance matches a preset, use it — don't rebuild it.
2. **`MatusAnim`** (`quickshell/Components/Animations/MatusAnim.qml`) for transitions that are individually different from the presets: a `NumberAnimation` with M3 preset `type:` (`Standard*`, `Emphasized*`, `FastSpatial`…`SlowEffects`) that maps to the right `MatusMotion` duration + curve pair. Pick the semantic preset, not arbitrary numbers.
3. **`MatusColorAnim`** for animating colors.
4. **Direct `MatusMotion.duration*`/`curve*` tokens** only when `MatusAnim`'s preset grid genuinely doesn't fit (e.g., chained/sequenced timelines). Use the semantic tokens (`durationFastSpatial`, `curveEmphasizedDecel`, …) over the raw ladder (`durationShort1`–`durationExtraLong4` + `curveStandard*`/`curveEmphasized*`).

Curve signatures and duration tiers: `.agents/docs/ui/motion-and-shapes.md` and `.agents/docs/ui/design-tokens.md`.

### Lazy loading & lifecycle registry

- Native `Loader` / `LazyLoader` instances are used across all overlays and registered into the centralized lifecycle registry in `MatusOverlays` (`MatusOverlays.registerOverlay(key, loader, warm)`).
- **Async Pending Dispatch:** Cold asynchronous loaders receive toggle requests through `MatusOverlays.requestOverlay(key, method, args)`. If unloaded, the loader activates and queues the method/args until `onLoaded` fires `MatusOverlays.notifyLoaded(key)`. Subsequent toggles on warm panels dispatch synchronously with 0ms delay.
- **Warm Overlays:** Control Center is registered as `warm: true` — retained in RAM after closing for instant re-opening. It is automatically evicted by a shared 5-minute idle eviction timer in `MatusOverlays` and flushed immediately on macro transitions (system sleep, session lock, screen-off, or status bar position changes).
- **Destroy-on-Close Overlays:** Popout and dialog surfaces (MediaPlayer, Dashboard, PowerProfile, Settings Hub, SystemMonitor, ActiveWindow, SystemTray, PowerMenu, Polkit, AreaPicker tools) reset `active = false` on `closeFinished` or hide to minimize steady-state memory footprint.
- **Notification Toasts:** A single persistent `PanelWindow` (`matushell:notifpopup`) created with the shell and never destroyed — it unmaps while empty (`visible` bound to active popups, so zero buffers/input when idle). Deliberate exception to the destroy-on-close lifecycle: recreating the window per notification burst churned Wayland surfaces (created/destroyed round-trips cost more than an idle unmapped surface).
- **Detail Viewports:** `MatusDetailHost` manages expandable sub-views (CC row details) using a native `Loader` with local warmth and a 5-minute inactivity flush timer.

### Service startup & refcounting

Services are `pragma Singleton` and only instantiated when first referenced. Services that must run in the background (even when their UI panels are closed or destroy-on-close) are anchored inside `quickshell/Services/MatusStartService.qml`, referenced from `quickshell/shell.qml`:

- **Daemon**: `MatusDaemonService` connects to the Go daemon Unix socket and dispatches broadcast metrics/events.
- **Audio**: referenced by `Osd.qml` (always loaded — a `Connections { target: ... }` binding; JS-only references do NOT instantiate singletons).
- **Weather, Resources**: referenced by bar widgets (always loaded).
- **Network, Bluetooth, Mpris, Battery, PowerProfile, Idle, Display, Face, System, Gpu, Wallpaper, Lyrics, Notification**: anchored by `MatusStartService.qml` (Display's ddcutil detection chain and Face/System reads eagerly hide first-open stalls; Gpu and Network/Bluetooth maintain device state; Notification runs the DBus server).
- **Refcount-gated Services**: Non-anchored services implement `retain()`/`release()` and track `retainedCount`. Consumers declare a `MatusServiceRef { service: ... }` (qs.Core) to hold the service active only while visible or needed. Exception: `MatusNightLightService`'s `retain()`/`release()` are documented no-ops — its schedule timer runs whenever night light is enabled (headless transitions).
- **Alarm, Timer, Stopwatch, Pomodoro**: anchored by `MatusStartService.qml` — they must run with their Dashboard popout closed: alarms fire at boot without the clock view ever being opened, and running timers/stopwatch/pomodoro keep counting while closed (tabs rehydrate from service bindings on reopen). `MatusNetworkUsageService` is dormant and NOT anchored.

When adding a new service that needs to run at startup, add a reference to it in `quickshell/Services/MatusStartService.qml`.

### Logging

- Always use `MatusLogger` (imported via `qs.Core`) for all logging — never use raw `console.log/warn/error`.
- `MatusLogger.log(tag, msg)` for debug info, `warn(tag, msg)` for warnings, `error(tag, msg)` for errors. Use a short uppercase tag identifying the module (e.g. `"Aud"`, `"Net"`, `"CC"`, `"Bri"`).
- Log meaningful state transitions: service refreshes, user actions, errors, and config changes.
- `debug` defaults to `false` in production. When debugging animation timing, lifecycle issues, or unexpected behavior, set `MatusLogger.debug = true` and add `MatusLogger.log` calls at every step of the execution chain to trace the flow. Remove debug logs and reset `debug` to `false` after — do not leave temporary debug logging in committed code.

### Performance considerations

The QML thread is single-threaded (~8ms frame budget). Full guidelines in **`.agents/docs/constraints/performance.md`** — covering `layer.enabled` usage, Process spawn costs, `FileView` vs Process, JS engine limitations, JSON.parse patterns, lazy loading, incremental model updates, and more. Read before adding new services, animations, or frequently-updating components.

### Linting, formatting & build (root Makefile)

Everything goes through the root `Makefile` — never invoke `scripts/dev/*.sh` directly; the make targets are the stable interface.

**QML frontend:**

- Run `make qml-lint` (alias `make qml-check`) after meaningful QML changes; it fails on formatting or convention violations.
- Run `make qml-fmt` to auto-format. Safe to use: it formats via `qmlformat.py`, which drives the same qmlls binary as the VS Code Qt/QML extension, so CLI and format-on-save always agree.
- Never use the system `qmlformat` binary (Qt 6.11): it chokes on `pragma ComponentBehavior` files and emits buggy output (`return ;`, float rewrites, member reordering).
- Two-stage pipeline (inside `make qml-fmt`/`qml-lint`): `qmlformat.py` (whitespace/indentation, runs first) → `qml-lint-conventions.py` (Qt coding conventions, runs second and has final authority on ordering).
- Files that crash qmlls are reported as `SKIPPED` and left untouched.
- Convention rules: file structure, import ordering, section ordering, section separators, blank lines around braces.

**Go backend:**

- `make` (or `make build`) compiles `backend/bin/matus`; `make run` builds and launches the daemon + shell against this config dir.
- `make generate` regenerates Wayland protocols (`backend/internal/proto`); run after changing `.xml` protocol definitions.
- `make fmt` formats all Go source; `make vet` runs the static analyzer; `make lint` runs `fmt`, `vet`, and `golangci-lint` (if installed).
- `make test` runs all Go tests; `make clean` removes build artifacts.

### Testing shortcuts

- Global shortcuts are triggered via Hyprland using Lua expression dispatch:
  - In QML: `Hyprland.dispatch("hl.dsp.global('matushell:<name>')")` (requires `import Quickshell.Hyprland`)
  - In shell scripts: `hyprctl dispatch "hl.dsp.global('matushell:<name>')"`
- Keybinds are defined in Lua:
  - Core window-management binds: `dots/hypr/hyprland/keybinds.lua` (always loaded, shell-agnostic)
  - Shell-specific binds (matushell globals): `dots/hypr/shell/matus.lua` (always loaded — it is the only shell module)
  - User overrides: `dots/hypr/user/variables.lua` (variable overrides merged over `variables.lua`) and `dots/hypr/user/hyprland.lua` (free-form config — monitors, extra binds/rules)
  - Syntax: `hl.bind("<keyspec>", hl.dsp.global("matushell:<name>"))` or `hl.bind("<keyspec>", hl.dsp.exec_cmd("<cmd>"), { locked = true })`
- When adding new GlobalShortcuts or OSD types: add the shortcut in the relevant module, add the keybind in the appropriate `.lua` file, and add a test case in `scripts/dev/test-shortcuts.sh`, but DO NOT RUN THEM LET USER MANUALLY RUN AND TEST AND NEVER RUN THIS YOURSELF.
- OSD architecture uses a split approach — see `.agents/docs/architecture/system-services.md` section 3 for details:
  - **Audio**: XF86Audio Hyprland binds intentionally omitted (wireplumber handles natively, causes double-step). OSD reacts to Pipewire changes via `Connections` on `MatusAudioService`. PC users bind volume to non-XF86 keys (Super+up/down) via `GlobalShortcut`.
  - **Brightness**: GlobalShortcut-based (no double-fire issue on laptops). Both XF86 and fallback binds use GlobalShortcuts.
  - **CC sliders**: call `suppressOsd()` on the service before changing values to prevent redundant OSD when user is already interacting with a visible control.
  - **Startup**: `suppressOsd` flag with 2s timer prevents false OSD from initial service reads.

### Wayland namespaces

All `PanelWindow` instances use a `matushell:<component>` namespace via `WlrLayershell.namespace`. This is required for consistent Hyprland layer rules.

| Panel                                                           | Namespace                                                         |
| --------------------------------------------------------------- | ----------------------------------------------------------------- |
| Unified Shell (bar + dock + frame ring + all overlay content)   | `matushell:shell`                                                 |
| Space reservation (bar top + dock bottom)                       | `matushell:reservation`                                           |
| Adaptive contrast scrim (island bar gradient shadow)            | `matushell:adaptiveshadow`                                        |
| Confirm popup (CC detail panels, Dock)                          | `matushell:cc:popup`                                              |
| Power Menu                                                      | `matushell:powermenu`                                             |
| Notifications (popups)                                          | `matushell:notifpopup`                                            |
| Notification image cache grabber (invisible)                    | `matushell:notifimagecache`                                       |
| OSD                                                             | `matushell:osd`                                                   |
| Lockscreen                                                      | `n/a — WlSessionLockSurface, not PanelWindow`                     |
| Screen Corners                                                  | `matushell:screencorners`                                         |
| Screen Snipper (picker overlay, mode picker, preview thumbnail) | `matushell:snip`, `matushell:snippreview`                         |
| Color Picker (loupe overlay)                                    | `matushell:colorpicker`                                           |
| Wallpaper                                                       | `matushell:wallpaper`                                             |
| Frost scrim (delegated-wallpaper compositor blur)               | `matushell:frost`                                                 |
| Background Widgets & Visualiser                                 | `matushell:bgwidgets`                                             |
| Desktop right-click menu                                        | `matushell:desktopmenu`                                           |
| Background widget edit mode chrome                              | `matushell:editmode`                                              |

> Control Center and the notification panel render as `Item` children inside the unified `matushell:shell` surface via `Sidebar` (`quickshell/Modules/Bar/Sidebar/`, CC = page 0, notifications = page 1). Media Player, Dashboard, Power Profile, System Monitor, System Tray, and Active Window render via `BarPopout` (`quickshell/Modules/Bar/Popout/`). Only `MatusCenteredModal` (Confirm popup, Power Menu) still creates its own `PanelWindow` and consumes a `windowNamespace`. Hub is a regular toplevel window matched by Hyprland window rules (class + title), not a layer surface.

Layer rules are defined in `dots/hypr/shell/matus.lua` (static rules) and dynamically injected by `MatusConfig.updateHyprlandLayerRules` (blur/ignore_alpha per user config, plus `no_anim` pins for the skwd wallpaper renderers — walld remaps their layers on every wallpaper change). Both target the `^matushell:.*` pattern plus explicit `^skwd-paper.*`/`^skwd-wall.*` pins for the skwd renderers. When adding a new `PanelWindow`, always:

1. Import `Quickshell.Wayland`
2. Set `WlrLayershell.namespace: "matushell:<name>"`
3. The `no_anim` rule applies automatically via `^matushell:.*`. Add an explicit `blur = false` rule if the surface has no visual content.
