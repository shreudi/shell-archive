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
