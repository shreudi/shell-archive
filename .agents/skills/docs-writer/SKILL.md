---
name: docs-writer
description: Use when a unique problem was solved, a non-obvious pattern was discovered, or a design decision was made during feature work, debugging, or refactoring. Captures findings into categorized .agents/docs/ files.
---

# Docs Writer Skill

This skill guides recording and updating developer documentation inside `.agents/docs/`. These documents capture architectural rationale, performance findings, and Wayland constraints.

---

## 1. Documentation Categorization Map

When authoring or updating documentation, select the file matching the domain below:

| Directory | Target File | Scope & Key Topics |
| :--- | :--- | :--- |
| **`.agents/docs/backend/`** | `architecture.md` | Go daemon lifecycle, supervisor, subsystems, dux-shell/dux-go Wayland client. |
| | `ipc-protocol.md` | Unix domain socket (`matus.sock`), newline-delimited JSON schema catalog, actions/events. |
| | `cli-reference.md` | `matus` CLI commands, flags, environment variables, Quickshell IPC forwarding. |
| **`.agents/docs/architecture/`** | `unified-shell.md` | Single-surface Wayland architecture (`matushell:shell`), z-stack, input mask, popout render contract. |
| | `bar-panels.md` | Top status bar layout, widget engine, grouping chrome (`MatusBarGroup`/`MatusBarChrome`), auto-hide. |
| | `bar-popouts.md` | Popout panels (CC, Dashboard, Media, Tray), two-part render contract, anchoring math, lifecycle tiers. |
| | `drawers.md` | Bottom drawer container, Dock, app launcher, taskbar tracking (`MatusTaskbarService`), command registry. |
| | `settings-hub.md` | Settings Hub window (`matushell:hub`), navigation stack (`HubState`), page/comp registries, settings rows. |
| | `capture-and-overlays.md` | ScreenSnip, ScreenRecorder, Loupe ColorPicker, Lockscreen (`WlSessionLock`), Polkit agent, modals. |
| | `system-services.md` | System services integration (Native C++ vs Go socket daemon), 5-tier priority ladder, `quickshell/Core/` helpers. |
| | `ipc-and-cli.md` | Quickshell frontend IPC handlers (`quickshell/Modules/Ipc/`) and `matus shell <target> <method>` dispatch. |
| | `background-widgets.md` | Desktop wallpaper canvas (`matushell:bgwidgets`), imperative drag/snap protocol, clocks, weather. |
| | `background-widget-styles.md` | Glass/Material/Blur style state machine for styleable widgets: shared content tree, per-style token block, glass-only hairlines. |
| | `startup-and-boot.md` | Startup readiness gate (`shellReady`), opacity/visible gating, baked defaults, service boot anchoring. |
| | `imports-and-vfs.md` | Quickshell VFS scanner, `qs.*` module imports, scanner anchor imports (`as` alias), no `qmldir` rule. |
| **`.agents/docs/ui/`** | `design-tokens.md` | Scale multipliers, typography, spacing, radii, color roles, shadow recipes, motion tokens. |
| | `colours-hierarchy.md` | Caelestia-aligned 6-tier tonal surface color hierarchy and elevation contrast rules. |
| | `components.md` | Shared component library API catalog (`quickshell/Components/` and `quickshell/Modules/Bar/Components/`). |
| | `motion-and-shapes.md` | Material 3 motion taxonomy, duration tiers, curve signatures, spring physics, sliding curtain. |
| | `advanced-masking.md` | GPU masking, shadow-flatten, and hole-cutting patterns using `MultiEffect` and `layer.enabled`. |
| | `font-rendering.md` | Font rendering pipeline (`NativeTextRendering`), FreeType rasterization, fontconfig, `MatusIcon`. |
| **`.agents/docs/constraints/`** | `performance.md` | Strict 8ms frame budget, GPU layer/FBO rules, process/timer limits, memory bounds. |
| | `gotchas.md` | 25 numbered Quickshell, Qt Quick, and Wayland failure modes, race conditions, and workarounds. |
| **`quickshell/Shaders/`** | `README.md` | GLSL fragment shader catalog, compilation with `qsb`, uniform rules, premultiplied alpha. |

---

## 2. Writing Conventions & Standards

1. **Agent Navigation Cards:** Always include an HTML comment navigation card at the very top of new/updated doc files:
   ```markdown
   <!--
   Agent Navigation Card:
   - Domain: <Short Domain Description>
   - Primary Code Locations: <File paths>
   - Key Symbols: <Key Types / Singletons>
   - Related Docs: <Cross-reference paths>
   -->
   ```
2. **Explain "Why", Not "What":** Code documents what happens. Documentation explains the structural decisions, failed attempts, compositor constraints, and performance trade-offs.
3. **No Pseudocode:** All code snippets must use actual `Theming` tokens, `MatusMotion` tokens, `MatusLogger` tags, and correct `qs.*` namespaces.
4. **Code is Source of Truth:** Never document speculative features. If code changes, update docs immediately to keep them 100% aligned.
5. **Cross-Linking:** Link between related architecture, backend, UI, and constraint docs using relative paths (e.g. from `.agents/docs/ui/` to `.agents/docs/constraints/`: `[performance.md](../constraints/performance.md)`).
