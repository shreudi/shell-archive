# Matushell Documentation Directory

<!--
Agent Navigation Card:
- Domain: Master Documentation Map & Agent Navigation Index
- Architecture: .agents/docs/architecture/ (Unified Shell, Bar & Popouts, Drawers & Dock, Settings Hub, Capture Tools, System Services, IPC & CLI, Desktop Widgets, Startup & Boot, Imports & VFS)
- Go Backend: .agents/docs/backend/ (Architecture, skwd Integration, IPC Protocol, CLI Reference)
- UI: .agents/docs/ui/ (Design Tokens, Colour Hierarchy, Shared Components, Motion & Shapes, Advanced Masking, Shell Silhouettes, Font Rendering)
- Constraints: .agents/docs/constraints/ (Performance Guidelines, Quickshell & Wayland Gotchas)
- Plans: .agents/docs/plans/README.md (How to write plans)
- Shaders: quickshell/Shaders/README.md
- Relevant Skills: docs-writer
-->

This directory contains the authoritative developer documentation, architecture specifications, API catalogs, and constraints for Matushell. It is structured for fast semantic navigation by AI coding agents and human developers.

---

## 1. Documentation Index

### 1.1 Architecture (`.agents/docs/architecture/`)

| Document | Primary Focus | Key Concepts & Symbols |
| :--- | :--- | :--- |
| **[unified-shell.md](architecture/unified-shell.md)** | Single-surface Wayland architecture (`matushell:shell`) | `ShellWindow`, `ShellMask`, `ShellBackgrounds`, `ShellOverlays`, `MatusOverlays`, z-stack, popout render contract |
| **[bar-panels.md](architecture/bar-panels.md)** | Top status bar layout, widget engine, grouping chrome, auto-hide | `BarContent`, `BarBackground`, `MatusBarGroup`, `MatusBarChrome`, `MatusBarPillWidget`, `MatusBarIconWidget`, auto-hide modes & hover zones |
| **[island-and-dashboard.md](architecture/island-and-dashboard.md)** | Dynamic Island dashboard, expanded state, and peripheral widgets | `IslandExpandedState`, `island-and-dashboard` dashboard grid, island auto-hide |
| **[bar-popouts.md](architecture/bar-popouts.md)** | Bar popout panel system, two-part render contract, lifecycle | `BarPopout`, `BarPopoutBackground`, `MatusOverlays.activeOverlay`, `isPendingBarReveal`, `MatusDetailHost`, popout modes (connected/float) |
| **[quick-toggles.md](architecture/quick-toggles.md)** | Control Center quick-toggles grid, toggle faces, state adapter | `QuickToggles/`, `ToggleFace`, `QuickToggleAdapter`, Control Center grid |
| **[drawers.md](architecture/drawers.md)** | Bottom dock and app launcher drawer container | `DrawersContent`, `DrawerBackground`, `Dock`, `DockPreview`, `Launcher`, `LauncherCommands`, `MatusTaskbarService` |
| **[settings-hub.md](architecture/settings-hub.md)** | Dedicated xdg toplevel Settings Hub window | `MatusFloatingWindow`, `HubState`, `PageRegistry`, `PageCompRegistry`, `HubPages`, settings rows |
| **[hub-tones.md](architecture/hub-tones.md)** | Hub color tones, chapter palettes, surface tiering, illustrator theming | `HubTones`, chapter palettes, row vs well vs frame surface tiering |
| **[capture-and-overlays.md](architecture/capture-and-overlays.md)** | Screen snip, screen recording, loupe color picker, Lockscreen, Polkit | `ScreenSnip`, `ScreenRecorder`, `ColorPicker`, `WlSessionLockSurface`, `PolkitDialog`, `MatusCenteredModal` |
| **[system-services.md](architecture/system-services.md)** | Hybrid service integration (Native C++ vs Go socket) | `MatusDaemonService`, `MatusAudioService`, `MatusNetworkService`, `MatusTaskbarService`, `MatusResourceService`, `quickshell/Core/` |
| **[sound-effects.md](architecture/sound-effects.md)** | Shell-wide low-latency audio feedback, voice pooling & 48 kHz asset pipeline | `MatusSoundService`, `SoundVoicePool`, `MediaDevices`, `MatusConfig.services.sound`, `quickshell/assets/sounds/` |
| **[ipc-and-cli.md](architecture/ipc-and-cli.md)** | Quickshell frontend IPC handlers & CLI routing | `Quickshell.IpcHandler`, `quickshell/Modules/Ipc/`, `WallpaperIpc`, `ThemeIpc`, `CavaIpc`, `DndIpc`, `LockIpc`, `OverviewIpc`, `matus shell` |
| **[edit-mode.md](architecture/edit-mode.md)** | Desktop right-click menu & background-widget edit mode | `MatusEditMode`, `MatusWidgetRegistry`, `EditModeLogic`, `matushell:desktopmenu`, `matushell:editmode`, shrink-card viewport, undo/redo closures, catalog drawer |
| **[background-widgets.md](architecture/background-widgets.md)** | Desktop wallpaper canvas & grid snapping | `matushell:bgwidgets`, `BackgroundWidgetWrapper`, `CookieClock`, `PixelClock`, `StackedClock`, `Weather`, `WeatherPill` |
| **[background-widget-styles.md](architecture/background-widget-styles.md)** | Styleable widgets (glass/material/blur) token state machine | `BackgroundWidgetStyles`, glass-only hairlines, shared content tree (Todo, Calendar, Timers, Notes, Media, UserCard) |
| **[startup-and-boot.md](architecture/startup-and-boot.md)** | Readiness gating, graceful boot, and service anchoring | `shellReady`, `revealOpacity`, baked defaults (`fallbackPalette`), `MatusStartService` |
| **[imports-and-vfs.md](architecture/imports-and-vfs.md)** | Quickshell VFS scanner, `qs.*` imports, qmlls resolution | Import-driven scanner, anchor imports (`as` alias), no `qmldir` rule, canonical import ordering |

---

### 1.2 Go Backend (`.agents/docs/backend/`)

| Document | Primary Focus | Key Concepts & Symbols |
| :--- | :--- | :--- |
| **[architecture.md](backend/architecture.md)** | Go daemon lifecycle, supervisor, subsystems, Wayland client, skwd-walld delegation | `backend/cmd/matus/`, `backend/internal/`, `server`, `metrics`, `screenshot`, `cava`, `dux-go`, `skwd-walld`, `wlr-screencopy` |
| **[skwd-integration.md](backend/skwd-integration.md)** | skwd suite deep reference: deck/paper package map, video wallpaper delegation, Wallpaper Engine roadmap | `internal/skwd`, `skwd-walld`, `wall.sock`, `wall-proto`, `skwd-wall-vk`, `MatusWallpaperService`, `delegated()` |
| **[ipc-protocol.md](backend/ipc-protocol.md)** | Complete JSON wire protocol & message schema catalog | `$XDG_RUNTIME_DIR/matus.sock`, newline-delimited JSON (`ndjson`), inbound actions, outbound events, mutex write locks |
| **[cli-reference.md](backend/cli-reference.md)** | CLI commands, flags, environment variables, and IPC proxies | `matus run`, `matus restart`, `matus kill`, `matus doctor`, `matus logs`, `matus shell <target> <method>`, `matus screenshot`, `matus record`, `matus version` |

---

### 1.3 User Interface & Design System (`.agents/docs/ui/`)

| Document | Primary Focus | Key Concepts & Symbols |
| :--- | :--- | :--- |
| **[design-tokens.md](ui/design-tokens.md)** | Design tokens, multipliers, typography, radii, shadows | `Theming`, `fontMultiplier`, `paddingMultiplier`, `spacingMultiplier`, `radiusMultiplier`, variable axes |
| **[shadows.md](ui/shadows.md)** | Unified shell shadow system & selection guide | `MatusShellShadow`, `Theming.shellShadow*`, `BlobField` shader shadows, `MultiEffect` complex-shape fallback |
| **[colours-hierarchy.md](ui/colours-hierarchy.md)** | 6-tier Caelestia tonal surface hierarchy | `Theming.surface` (Tone 6), `surfaceContainer` (Tone 12), `surfaceContainerHighest` (Tone 22), `primary` |
| **[components.md](ui/components.md)** | Complete shared component catalog & API reference | `MatusButton`, `MatusIconButton`, `MatusSlider`, `MatusWaveSlider`, `MatusToggleRow`, `MatusConcavedRect` (static Hub chrome/illustrations), `MaterialShape` |
| **[motion-and-shapes.md](ui/motion-and-shapes.md)** | Material 3 motion taxonomy, duration tiers, curve signatures | `MatusMotion`, `MatusAnim`, `PopAnim`, `SlideAnim`, `FadeAnim`, `RevealAnim`, `ShapeSettleAnim`, spring physics |
| **[advanced-masking.md](ui/advanced-masking.md)** | GPU masking, shadow-flatten, and hole-cutting patterns | `MultiEffect`, `layer.enabled`, `ClippingRectangle`, single-pass FBO flattening, antialiasing seam fixes |
| **[shell-silhouettes.md](ui/shell-silhouettes.md)** | The two silhouette systems: animated blob field vs static concaved rect | `BlobField`, `BlobFieldShapes.edgeCorners`, `MatusConcavedRect`, material 0/1, capacity 12 |
| **[font-rendering.md](ui/font-rendering.md)** | Font rendering pipeline & native FreeType rasterization | `NativeTextRendering`, FreeType, fontconfig, Google Sans Flex variable axes, `MatusIcon` |

---

### 1.4 Constraints & Gotchas (`.agents/docs/constraints/`)

| Document | Primary Focus | Key Constraints & Rules |
| :--- | :--- | :--- |
| **[performance.md](constraints/performance.md)** | Strict 8ms frame budget, GPU layer/FBO rules, process costs | 8ms frame budget, single-FBO `ClippingRectangle`, timer throttling, retain/release lifecycle, process limits |
| **[gotchas.md](constraints/gotchas.md)** | Always-check gotchas index & domain routing table | Top rules summary, links to the 33 numbered failure modes by domain |
| **[gotchas-wayland.md](constraints/gotchas-wayland.md)** | Wayland, Hyprland & input gotchas (§1, §2, §4, §8–§10, §12, §14, §29, §32) | `IdleMonitor`, seat grabs, `mask: Region` & `Translate`, `ExclusionMode.Ignore`, `HoverHandler`, `j/clients` |
| **[gotchas-qt-ui.md](constraints/gotchas-qt-ui.md)** | Qt Scene Graph, layouts & UI lifecycle (§5–§7, §11, §13, §18–§19, §21, §23, §25–§27, §30–§31) | FBO/`MultiEffect`/blur, `ScriptModel`/`FolderListModel`, `Variants`, anchors, `Loader`/`LazyLoader`, `activePopups` |
| **[gotchas-services-backend.md](constraints/gotchas-services-backend.md)** | Services, persistence, timers & Go daemon (§3, §15–§17, §20, §22, §24, §28, §33) | `FileView` + `JsonAdapter` races, `wifiEnabled`, `matugen`, monotonic timers, `retain()`, `image://qsimage`, `dbus` |

---

### 1.5 GPU Fragment Shaders (`quickshell/Shaders/`)

- **[quickshell/Shaders/README.md](../../quickshell/Shaders/README.md)**: GLSL fragment shaders (`frag/*.frag`), compilation pipeline via Qt Shader Baker (`qsb/*.frag.qsb`), uniform conventions, premultiplied alpha rules.

---

### 1.6 Plans (`.agents/docs/plans/`)

- **[plans/README.md](plans/README.md)**: How to structure, name, and maintain implementation plans in `.agents/docs/plans/`.

---

## 2. AI Agent Task Routing Matrix

When starting any task, consult this table to find the required reading:

| If your task involves... | Mandatory Docs to Read First |
| :--- | :--- |
| **Modifying or adding a Go backend subsystem or CLI command** | `.agents/docs/backend/architecture.md`, `.agents/docs/backend/ipc-protocol.md`, `.agents/docs/backend/cli-reference.md` |
| **Adding or modifying a QML service or hardware listener** | `.agents/docs/constraints/performance.md`, `.agents/docs/architecture/system-services.md`, `.agents/docs/backend/ipc-protocol.md` |
| **Adding or modifying desktop sound effects or audio feedback** | `.agents/docs/architecture/sound-effects.md`, `.agents/docs/constraints/performance.md` |
| **Creating or styling UI components or buttons** | `.agents/docs/ui/design-tokens.md`, `.agents/docs/ui/colours-hierarchy.md`, `.agents/docs/ui/components.md`, `.agents/docs/ui/shadows.md` |
| **Implementing animations, transitions, or size morphs** | `.agents/docs/ui/motion-and-shapes.md`, `.agents/docs/constraints/performance.md` |
| **Modifying status bar, dock, popouts, or unified layer window** | `.agents/docs/architecture/unified-shell.md`, `.agents/docs/architecture/bar-panels.md`, `.agents/docs/architecture/drawers.md` |
| **Working on Settings Hub, subpages, or settings rows** | `.agents/docs/architecture/settings-hub.md`, `.agents/docs/architecture/hub-tones.md`, `.agents/docs/ui/components.md` |
| **Working on Control Center quick toggles** | `.agents/docs/architecture/quick-toggles.md`, `.agents/docs/ui/components.md` |
| **Working on desktop background widgets or widget styles** | `.agents/docs/architecture/background-widgets.md`, `.agents/docs/architecture/background-widget-styles.md`, `.agents/docs/architecture/edit-mode.md` |
| **Working on Snipping, Recording, Color Picker, Lockscreen, Polkit**| `.agents/docs/architecture/capture-and-overlays.md`, `.agents/docs/backend/architecture.md` |
| **Dealing with Wayland idle monitors, seat grabs, or input masks** | `.agents/docs/constraints/gotchas.md`, `.agents/docs/architecture/unified-shell.md` |
| **Adding a new dynamic QML folder or resolving import errors** | `.agents/docs/architecture/imports-and-vfs.md` |
