## Matushell - AI Coding Guide

Matushell is a custom Quickshell-based desktop shell for Hyprland (`quickshell/` QML frontend + `backend/` Go daemon `matus`).

### Start Here — Before Writing Any Code

1. **Load the relevant skill** (`.agents/skills/<name>/SKILL.md`) from the Skill Routing table below.
2. **Read the two mandatory constraint docs**:
   - [performance.md](.agents/docs/constraints/performance.md) — 8ms frame budget, `layer.enabled` gating, single-FBO clipping, timer/process limits.
   - [gotchas.md](.agents/docs/constraints/gotchas.md) — Wayland, Qt Scene Graph, `activePopups`, seat grabs, and `IdleMonitor` traps.
3. **Route to domain docs** via **[.agents/docs/README.md](.agents/docs/README.md)** (single source of truth for all `.agents/docs/`).
4. **Research external references** via `opensrc` when unsure about Quickshell APIs or reference shell patterns (never guess).

### Skill Routing

| Skill                                                        | Load when                                                                                                         |
| :----------------------------------------------------------- | :---------------------------------------------------------------------------------------------------------------- |
| [`design-standard`](.agents/skills/design-standard/SKILL.md) | Everyday QML UI standard: M3 Expressive principles, WCAG state integrity, tonal surface tiers, multipliers, motion, `qs.Components.*` |
| [`design-prototype`](.agents/skills/design-prototype/SKILL.md) | Designing a new screen/module, major redesign, or UX audit: 7-item intake, state inventory, HTML/CSS/JS prototyping, QML mapping |
| [`code-convention`](.agents/skills/code-convention/SKILL.md) | Writing or refactoring QML (authoritative section ordering, `_` internal state, building-block comments)          |
| [`code-structure`](.agents/skills/code-structure/SKILL.md)   | Adding services, refactoring shared logic, deciding where code belongs (Core/Services/Components/Modules/Backend) |
| [`backend-dev`](.agents/skills/backend-dev/SKILL.md)         | Developing Go daemon subsystems in `backend/`, Unix socket IPC (`matus.sock`), `dux-go`, `skwd-walld`             |
| [`deps-sync`](.agents/skills/deps-sync/SKILL.md)             | Adding/removing Arch/AUR deps, fonts, shaders, or permissions — keeping `install.sh` and `matus doctor` in sync   |
| [`code-review`](.agents/skills/code-review/SKILL.md)         | Reviewing a branch, PR, or diff against Matushell standards and spec                                              |
| [`docs-writer`](.agents/skills/docs-writer/SKILL.md)         | Capturing non-obvious patterns, architectural decisions, or solved bugs into `.agents/docs/`                      |

### Non-Negotiable Rules

#### QML & UI

- **`MatusText` & `MatusIcon` only**: Every UI label uses `MatusText`; every Material Symbols glyph uses `MatusIcon`. Never use bare `Text` unless marked `// matus-text-keep: <reason>`.
- **Scaling multipliers**: Multiply hardcoded base dimensions by `Theming.*Multiplier` (`fontMultiplier`, `paddingMultiplier`, `spacingMultiplier`, `radiusMultiplier`) — e.g. `40 * Theming.paddingMultiplier`. Never use raw unscaled numbers or token-addition soup. **Exception — background widgets** (`quickshell/Modules/Background/BackgroundWidgets/`, rooted at `BackgroundWidgetRoot`): exempt from `Theming.*Multiplier`; they scale via their own wrapper canvas (`widgetScale`/`effectiveScale`/`renderScale` + `MatusSupersampled` holders), so use raw base numbers outside supersampled holders and `base * root.renderScale` inside them — never both multipliers (double scaling).
- **Colors**: Use `Theming.<role>` and `Theming.withAlpha(color, opacity)` — never raw hex codes. Zero borders except on text inputs.
- **Motion**: Use `Components/Animations/` presets (`PopAnim`, `SlideAnim`, `FadeAnim`, `RevealAnim`, `ShapeSettleAnim`), `MatusAnim`, `MatusColorAnim`, or `MatusMotion.duration*`/`curve*`. Never use raw millisecond literals or `Easing.*`.
- **Logging**: Use `MatusLogger.log/warn/error(tag, msg)` (`qs.Core`). Never use `console.log/warn/error`. Leave `MatusLogger.debug = false` in committed code.
- **No `qmldir` files & scanner anchor imports**: Quickshell synthesizes modules from paths (`quickshell/Core/` → `qs.Core`). Never create `qmldir` files. For dynamically loaded folders (`Loader`/`Repeater`), add `import qs.Modules.X.Y as XY` (mandatory `as` alias) to the parent file. See [imports-and-vfs.md](.agents/docs/architecture/imports-and-vfs.md).
- **Wayland namespaces**: Every `PanelWindow` must `import Quickshell.Wayland` and set `WlrLayershell.namespace: "matushell:<name>"`.
- **Conventions**: Follow [`code-convention`](.agents/skills/code-convention/SKILL.md) — `_` prefix for internal state, no AI essay headers or decorative banners, standard Qt section ordering, `Connections` handlers before `target`/`enabled`.

#### Go Backend (`backend/`)

- Keep `backend/internal/` subsystems self-contained (no cross-package reach-ins except via `server` handlers).
- Acquire `client.mu.Lock()` with write deadlines on all socket writes; log via `internal/logger` (never `fmt.Println`); write table-driven tests (`make test`).

#### Build, Lint & Testing (Root `Makefile`)

Never invoke `scripts/dev/*.sh` directly; use the root `Makefile`:

- **QML**: Run `make qml-lint` (or `make qml-check`) after meaningful QML changes; run `make qml-fmt` to auto-format. **NEVER** run system `qmlformat` (Qt 6.11 chokes on `pragma ComponentBehavior`).
- **Go**: `make build`, `make run`, `make generate` (Wayland protos), `make fmt`, `make vet`, `make lint`, `make test`.
- **Shortcuts**: Add test cases to `scripts/dev/test-shortcuts.sh` when adding `GlobalShortcut`/OSD types, but **NEVER run `test-shortcuts.sh` yourself** — let the user run it manually.

### Research (`opensrc`)

Priority ladder: **1. `opensrc`** → **2. `context7`** → **3. `webfetch`**. Never second-guess a Quickshell API — check `~/.opensrc/repos/`.

```bash
npx opensrc fetch <github-url>   # Remove ~/.opensrc/repos/<repo> first for a clean refetch
```

Key reference repos: `quickshell-mirror/quickshell` (C++ API truth), `P3DROVFX/ii-p3drovfx` (M3 Expressive), `pctrade/end4-pC` (M3 Expressive too), `caelestia-dots/shell` (unified shell architecture), `duxlabs-dev/dux-shell` (Go daemon), `liixini/skwd-deck` & `liixini/skwd-paper` (wallpaper delegation).

**Always** spawn explore subagents when searching `opensrc` repos — never grep/read large external repos in main context.
