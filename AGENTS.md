## Matushell - AI Coding Guide

### Project overview
Matushell is a custom Quickshell-based desktop shell for Hyprland. The structure is bottom-up: build small, reliable pieces first, then layer features gradually. Keep the system simple early, but ensure each piece can scale once the minimal feature set is complete.

### Core principles
- Bottom-up structure: start with primitives and services, then compose modules and UI.
- Add features one by one, slowly and deliberately.
- Keep the initial implementation minimal and easy to reason about.
- Design for scalability after the minimal features are done.

### Implementation guidance
- Prefer small, composable QML components.
- Favor explicit data flow and service singletons.
- Avoid premature complexity; only introduce abstractions when a real need appears.

### Architecture notes
- Name custom types with a `Matus` prefix (components, widgets, services).
- Keep modules scoped to a single feature; compose them at higher levels.
- Prefer explicit imports over implicit globals.
- All `PanelWindow` instances must set `WlrLayershell.namespace: "matushell:<component>"` via `Quickshell.Wayland`. This ensures Hyprland layer rules in `dots/hypr/conf/rules-matus.conf` apply consistently (no_anim, blur, ignore_alpha).

### Project structure
```
Matushell/
├── Core/            # Global singletons (Theming, MatusLogger) — qs.Core
├── Services/        # System service singletons (Audio, Network, etc.)
├── Components/      # Shared reusable UI building blocks — qs.Components
├── Shaders/         # GLSL fragment shaders (compiled to .qsb)
├── Modules/
│   ├── Bar/         # Status bar panel
│   │   └── Widgets/ # Bar-specific widgets (Clock, Date, Systemvitals, etc.)
│   ├── ControlCenter/  # Control center panel
│   ├── Osd/         # On-screen display (volume, brightness)
│   └── Settings/    # Settings panel
├── dots/            # Hyprland config snippets (keybinds for Matushell)
├── scripts/         # Build/check/test scripts
└── shell.qml        # Entry point
```

- `Components/` holds reusable UI primitives used across modules (MatusIconButton, MatusSliderRow, MatusControlRow). Import via `import qs.Components`.
- `modules/*/Widgets/` holds widgets specific to that module's UI. These are imported locally via `import "Widgets"`.
- If a module widget becomes shared across modules, promote it to `Components/`.

### Logging
- Always use `MatusLogger` (imported via `qs.Core`) for all logging — never use raw `console.log/warn/error`.
- `MatusLogger.log(tag, msg)` for debug info, `warn(tag, msg)` for warnings, `error(tag, msg)` for errors.
- Use a short uppercase tag identifying the module (e.g. `"Aud"`, `"Net"`, `"CC"`, `"Bri"`).
- Log meaningful state transitions: service refreshes, user actions, errors, and config changes.

### Linting and formatting
- Run `./scripts/check.sh` after meaningful QML changes and address warnings.
- Auto-fix formatting and convention violations with `./scripts/fix.sh`.
- Two-stage pipeline: `qmlformat` (formatting) + `qml-lint-conventions.py` (Qt coding conventions).
- Convention rules: file structure, import ordering, section ordering, section separators, blank lines around braces.
- Import group order: QtQuick > Qt* > Quickshell > qs.* > relative imports.

### Testing shortcuts and OSD
- Global shortcuts are triggered via Hyprland: `hyprctl dispatch global matushell:<name>`
- Test script: `./scripts/test-shortcuts.sh` — tests all registered GlobalShortcuts (shell toggles + OSD)
- Keybinds are defined in `dots/hypr/conf/binds-matus.conf` using `bind`/`bindel`
- When adding new GlobalShortcuts or OSD types: add the shortcut in the relevant module, add the keybind in `binds-matus.conf`, and add a test case in `test-shortcuts.sh`
- OSD is triggered only by GlobalShortcut keybinds, not by service poll changes

### Wayland namespaces
All `PanelWindow` instances use a `matushell:<component>` namespace via `WlrLayershell.namespace`. This is required for consistent Hyprland layer rules.

| Panel | Namespace |
|-------|-----------|
| Bar | `matushell:bar` |
| Control Center (background) | `matushell:cc:bg` |
| Control Center (content) | `matushell:cc` |
| OSD | `matushell:osd` |
| Settings | `matushell:settings` |
| Tooltip | `matushell:tooltip` |

Layer rules are defined in `dots/hypr/conf/rules-matus.conf` and target the `^matushell:.*` regex pattern. When adding a new `PanelWindow`, always:
1. Import `Quickshell.Wayland`
2. Set `WlrLayershell.namespace: "matushell:<name>"`
3. The layer rules will apply automatically via the regex match
