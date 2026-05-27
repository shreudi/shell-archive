## Matushell - AI Coding Guide

### Project overview

Matushell is a custom Quickshell-based desktop shell for Hyprland. The core architecture (services, components, modules) is in place. The current phase focuses on refining structure, hardening patterns, and ensuring new features integrate smoothly into the established system.

### Core principles

- **Composability over complexity**: Build small, focused pieces that compose at higher levels. Avoid monolithic components that do too much.
- **Consistent patterns**: Follow existing conventions for naming, structure, animation, and data flow. When a pattern exists, use it — don't reinvent.
- **Respect inline comments**: Inline comments (`// ...`) encode the author's reasoning, constraints, or intent behind an implementation. Never remove them. Read and understand them before modifying the surrounding code — they explain *why* something is done a certain way, which the code alone cannot convey.
- **Read docs first**: Before implementing anything, read the relevant doc in `docs/`. The docs encode decisions that aren't obvious from code alone.
- **Tokens over hardcoded values**: Every visual property (font, spacing, radius, color, duration, easing) must use a `Theming.*` token. Never hardcode visual values.

### Implementation guidance

- Prefer small, composable QML components with clear prop/signal APIs.
- Favor explicit data flow and service singletons.
- Only introduce abstractions when a real need appears — but when 3+ places repeat a pattern, extract it.
- Read relevant docs in `docs/` before implementing new features or debugging existing ones.

### Architecture notes

- Name custom types with a `Matus` prefix **only** for global components (`Components/`) and services (`Services/`). Module-specific files (`Modules/`) use plain descriptive names (e.g. `ConnectivitySection`, `BluetoothDetail`, `AnimationSettings`).
- Keep modules scoped to a single feature; compose them at higher levels.
- Prefer explicit imports over implicit globals.
- All `PanelWindow` instances must set `WlrLayershell.namespace: "matushell:<component>"` via `Quickshell.Wayland`. This ensures Hyprland layer rules in `dots/hypr/conf/rules-matus.conf` apply consistently (no_anim, blur, ignore_alpha).

### Project structure

```
Matushell/
├── Core/               # Global singletons (Theming, MatusConfig, MatusLogger, MatusDebounce) — qs.Core
├── Services/           # System service singletons (Audio, Network, etc.) — qs.Services
├── Components/         # Shared reusable UI building blocks — qs.Components
│   ├── MatusBarWidget        # Base MouseArea + Tooltip for bar widgets
│   ├── MatusButton           # Icon + text button with active state
│   ├── MatusIconButton       # Icon-only button
│   ├── MatusToggleSwitch     # Animated toggle switch
│   ├── MatusSettingsRow      # Icon + title/subtitle + right content slot
│   ├── MatusControlRow       # Toggle + expandable detail row
│   ├── MatusSlider           # M3 Android-style slider primitive
│   ├── MatusSliderRow        # Label + slider + icon
│   ├── MatusResetButton      # Reset-to-default button
│   ├── MatusTooltip          # Hover/click tooltip popup
│   ├── MatusPanelAnimation   # Shared panel open/close animation state
│   ├── MatusDetailHost       # Animated detail panel host with retained state
│   ├── MatusOsdProgress      # Progress bar OSD overlay
│   └── MatusOsdText          # Text-only OSD overlay
├── docs/               # Best practices and implementation patterns
├── Shaders/            # GLSL fragment shaders (compiled to .qsb)
├── Modules/
│   ├── Bar/            # Status bar panel
│   │   └── Widgets/    # Bar-specific widgets (Clock, Date, Workspaces, etc.)
│   ├── ControlCenter/  # Control center panel
│   │   ├── Components/ # CC shared sub-components (ConfirmActionPopup, AudioDeviceList)
│   │   └── Widgets/    # CC detail panels (NetworkDetail, BluetoothDetail, AudioDetail)
│   ├── Notifications/  # Notification panel + popup system
│   │   └── Components/ # Notification sub-components (NotificationIcon, NotificationActions)
│   ├── Osd/            # On-screen display (volume, brightness)
│   ├── Lockscreen/     # Lock screen (WlSessionLock + PAM authentication)
│   ├── ScreenCorners/  # Screen corner rounding overlay (laptop bezel simulation)
│   └── Settings/       # Settings panel
├── dots/               # Hyprland config snippets (keybinds for Matushell)
├── scripts/            # Build/check/test scripts
└── shell.qml           # Entry point
```

### Component reuse and decomposition

- `Components/` holds reusable UI primitives (`MatusBarWidget`, `MatusToggleSwitch`, `MatusSettingsRow`, etc.). Import via `import qs.Components`. Components accept props and emit signals — they do not access services directly.
- When a repeated UI pattern appears in 3+ places, extract it to a shared component.
- Module main files handle only panel window management (positioning, animation) and compose section components. Each section is its own file registered in the module's `qmldir`.
- Module-specific detail panels live in `Widgets/` subdirectories, loaded via `source: "Widgets/..."` in Loaders.
- Module-specific sub-components (non-detail) live in `Components/` subdirectories.
- Bar widgets use `MatusBarWidget` as root for built-in `MouseArea` + `MatusTooltip` wiring.

### Lazy loading

- Rarely accessed modules (Settings) use a `Loader` with `active: false`, a `_pendingToggle` flag, and a short `Timer` (100ms) to handle the async lifecycle — see `Bar.qml` for the reference pattern.
- Modules whose services must run at startup (ControlCenter: Network, Bluetooth, Display) are directly instantiated. Their `Component.onCompleted` briefly shows/hides `PanelWindow` surfaces to pre-register them with the compositor.

### Service startup

Services are `pragma Singleton` and only instantiated when first referenced. To ensure a service starts at boot, reference it from an always-loaded component:
- **Audio, Display**: referenced by `Osd.qml` (always loaded)
- **Weather, CPU, Memory**: referenced by bar widgets (always loaded)
- **NightLight**: referenced by `ThemeToggle.qml` (always in bar) via `property bool _nlActive: MatusNightLightService.nightLightEnabled`
- **Network, Bluetooth**: only load when ControlCenter is instantiated

When adding a new service that needs to run at startup, add a property binding to an always-loaded component (a bar widget or Core singleton).

### Logging

- Always use `MatusLogger` (imported via `qs.Core`) for all logging — never use raw `console.log/warn/error`.
- `MatusLogger.log(tag, msg)` for debug info, `warn(tag, msg)` for warnings, `error(tag, msg)` for errors.
- `debug` defaults to `false` in production. Set to `true` temporarily when debugging.
- Use a short uppercase tag identifying the module (e.g. `"Aud"`, `"Net"`, `"CC"`, `"Bri"`).
- Log meaningful state transitions: service refreshes, user actions, errors, and config changes.
- **Debugging:** When debugging animation timing, lifecycle issues, or unexpected behavior, set `MatusLogger.debug = true` and add `MatusLogger.log` calls at every step of the execution chain to trace the flow. Remove debug logs and reset `debug` to `false` after the issue is resolved — do not leave temporary debug logging in committed code.

### Linting and formatting

- Run `./scripts/check.sh` after meaningful QML changes and address warnings.
- NEVER run the Auto-fix formatting `./scripts/fix.sh`, this is because this formats but breaks lint conventions, only use when user asks.
- Two-stage pipeline: `qmlformat` (whitespace/indentation, runs first) → `qml-lint-conventions.py` (Qt coding conventions, runs second and has final authority on ordering).
- `check.sh` treats qmlformat differences as non-failing hints; only convention violations cause failure.
- Convention rules: file structure, import ordering, section ordering, section separators, blank lines around braces.
- Import group order: QtQuick > Qt* > Quickshell > qs.* > relative imports.

### Performance considerations

The QML thread is single-threaded (~8ms frame budget). Full guidelines in **`docs/performance.md`** — covering `layer.enabled` usage, Process spawn costs, `FileView` vs Process, JS engine limitations, JSON.parse patterns, lazy loading, incremental model updates, and more. Read before adding new services, animations, or frequently-updating components.

### Testing shortcuts and OSD

- Global shortcuts are triggered via Hyprland: `hyprctl dispatch global matushell:<name>`
- Test script: `./scripts/test-shortcuts.sh` — tests all registered GlobalShortcuts (shell toggles + OSD)
- Keybinds are defined in `dots/hypr/conf/binds-matus.conf` using `bind`/`bindel`
- When adding new GlobalShortcuts or OSD types: add the shortcut in the relevant module, add the keybind in `binds-matus.conf`, and add a test case in `test-shortcuts.sh`
- OSD architecture uses a split approach — see `docs/system-integration.md` section 5.8 for details:
  - **Audio**: XF86Audio Hyprland binds intentionally omitted (wireplumber handles natively, causes double-step). OSD reacts to Pipewire changes via `Connections` on `MatusAudioService`. PC users bind volume to non-XF86 keys (Super+up/down) via `GlobalShortcut`.
  - **Brightness**: GlobalShortcut-based (no double-fire issue on laptops). Both XF86 and fallback binds use GlobalShortcuts.
  - **CC sliders**: call `suppressOsd()` on the service before changing values to prevent redundant OSD when user is already interacting with a visible control.
  - **Startup**: `_suppressOsd` flag with 2s timer prevents false OSD from initial service reads.

### Wayland namespaces

All `PanelWindow` instances use a `matushell:<component>` namespace via `WlrLayershell.namespace`. This is required for consistent Hyprland layer rules.

| Panel | Namespace |
|-------|-----------|
| Bar | `matushell:bar` |
| Control Center (background) | `matushell:cc:bg` |
| Control Center (content) | `matushell:cc` |
| Notifications (popups) | `matushell:notifpopup` |
| Notifications (panel bg) | `matushell:notifpanel:bg` |
| Notifications (panel) | `matushell:notifpanel` |
| OSD | `matushell:osd` |
| Lockscreen | `matushell:lockscreen` |
| Screen Corners | `matushell:screencorners` |
| Settings | `matushell:settings` |
| Launcher | `matushell:launcher` |
| Tooltip | `matushell:tooltip` |

Layer rules are defined in `dots/hypr/conf/rules-matus.conf` and target the `^matushell:.*` regex pattern. When adding a new `PanelWindow`, always:
1. Import `Quickshell.Wayland`
2. Set `WlrLayershell.namespace: "matushell:<name>"`
3. The layer rules will apply automatically via the regex match

### Design tokens

All visual properties must use tokens from `Core/Theming.qml`. Never hardcode visual values in components or modules. See `docs/design-tokens.md` for the complete token reference.

- **Font sizes**: Use `Theming.fontSize*` / `Theming.iconSize*` tokens. Minimum is `fontSizeSm` (12px). All sizes step by 2.
- **Spacing**: Use `Theming.spacing*` tokens. Tight layouts (0-2px) are allowed inline for sub-element columns.
- **Radius**: Use `Theming.radius*` tokens. `radiusPill` is always 999 regardless of scale.
- **Dimensions**: Use `Theming.rowHeight*`, `Theming.iconCircleSize`, `Theming.toggleWidth/Height`, `Theming.bar*` tokens.
- **Opacity**: Use `Theming.opacity*` tokens. Only add a new token if the value semantically differs from existing ones.
- **Animation**: Use `Theming.motionCurve*` / `Theming.motionDuration*` tokens for scheme-aware motion (expressive vs standard), `Theming.plainDuration*` for non-spring durations, and `Theming.plainEasing*` for non-spring easing curves. See `docs/global-animation.md` for the full system.
- **Colors**: Use `Theming.*` color tokens. Colors come from `matugen` and are not scaled. Use `Theming.withAlpha(color, opacity)` for semi-transparent colors.
- **Adding tokens**: New tokens go in `Core/Theming.qml` with a clear name in the correct section. Scale-appropriate tokens must use the correct multiplier (`fontMultiplier`, `paddingMultiplier`, `spacingMultiplier`, `radiusMultiplier`). Document in `docs/design-tokens.md`.

### Documentation and best practices

The `docs/` folder contains best-practice guides for common implementation patterns. Read the relevant doc before implementing new features or debugging existing ones:

- **`docs/design-tokens.md`** — Token system reference (fonts, spacing, radius, dimensions, opacity, color, rules for adding tokens). Read before creating any new UI or modifying visual properties.
- **`docs/global-animation.md`** — Animation token system in three parts: token reference (motion curves, plain durations, plain easings, overshoot), implementation patterns (panel open/close, detail expansion, container transform, scrims), and guidelines (choosing tokens, expand/collapse rules, small-range motion, user configuration). Read before adding any animation or transition.
- **`docs/bar.md`** — Bar shape modes (flat/hugging), configuration properties, layout positioning, `RoundCorner` usage, and how to add new bar settings. Read before modifying bar layout or adding bar configuration.
- **`docs/panel-height-animation.md`** — PanelWindow height management, animated content resize, clipping with padding, retained state for Loaders, and circular dependency avoidance. Read before working on any panel that animates its content height, uses detail expansion, or combines clipping with animations.
- **`docs/system-integration.md`** — Integration priority ladder (QS API → Process → JS → C++), Quickshell built-in services, Process-based patterns, feature implementation guides. Read before adding new services, integrating external tools, or deciding which approach to use for system interaction.
- **`docs/performance.md`** — Performance best practices covering `layer.enabled` usage, Process spawn costs, `FileView` vs Process, JS engine limitations, `JSON.parse` patterns, lazy loading, incremental model updates, and more. Read before adding new services, animations, or frequently-updating components.
- **`docs/components.md`** — Shared component catalog, API reference, and usage patterns for all `Components/` building blocks. Read before creating new UI elements or using existing components.
- **`docs/m3-specs.md`** — Raw M3 (Material Design 3) specification reference (spring curves, durations, easing, transitions, shapes). Read when you need the authoritative M3 spec values.
- **`docs/panel-swipe-buffer.md`** — Surface padding patterns for overshoot and swipeable popups. Read when building panels that scale past 1.0 or support drag-to-dismiss.
- **`docs/hugging-shape.md`** — Hugging shape path pattern for panels with jelly-drop bezier curves at screen edges. Covers container sizing, CurveRenderer, bounce offset compensation, path anatomy, and configurable strength. Read before building any panel/drawer that curves into a screen edge.
