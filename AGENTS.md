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

### Linting and formatting
- Run `./scripts/check.sh` after meaningful QML changes and address warnings.
- Format with `./scripts/format.sh`.
- Avoid auto-formatting unless the project already uses a formatter; keep diffs minimal and consistent.
