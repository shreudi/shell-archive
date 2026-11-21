---
name: check-review
description: Comprehensive review skill for Matushell code quality. Checks QML readability conventions, token multipliers, strict 8ms performance rules, Wayland gotchas, component catalog reuse, and Go backend best practices.
---

# Check Code Review to SPECIFIC RULES Skill

This skill guides reviewing code changes, pull requests, or newly written modules in Matushell against the project's strict architecture, readability conventions, performance budgets, and Wayland constraints.

---

## 1. Review Checklist Matrix

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ Code Review Checklist                                                       │
│                                                                             │
│ 1. Readability & Conventions  → Section ordering, '_' internal state, comments│
│ 2. Design Tokens & Scaling    → Hardcoded base × Theming.*Multiplier        │
│ 3. Component Catalog Reuse    → quickshell/Components/ primitives, no reinvention      │
│ 4. Performance Constraints    → 8ms budget, layer.enabled gating, FBO bounds│
│ 5. Wayland & Quickshell Rules → Gotchas check, seat grabs, input masks      │
│ 6. Go Backend & IPC Standards → Mutex write locks, error framing, dux-go    │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 2. QML Readability & Style Conventions (`code-convention`)

- [ ] **Internal State Naming:** Verify private/internal properties, helpers, and throwaway bindings use the `_` prefix (e.g. `_updatingFromUser`, `readonly property var _: { ... }`) instead of artificial comment banners.
- [ ] **No File-Header Essays:** Confirm the file does NOT start with a verbose multi-line summary or AI architecture essay. Reusable components have at most a 1-line description; single-use files have none.
- [ ] **No Decorative Section Banners:** Ensure files do NOT contain `// --- Public API ---`, `// --- Local State ---`, or similar decorative header comments.
- [ ] **Greppable Building-Block Comments:** Verify major UI layouts or key controls use short, plain labels (e.g. `// Left column for clock visualiser`, `// Clear button`) for skimming and search, without redundant comments on obvious properties.
- [ ] **Qt Section Ordering:** Confirm the exact section order:
      `id` → `property` declarations (public → internal `_` → animations) → `signal` declarations → JavaScript `functions` → object properties (bindings) → child objects → inline `component` declarations.
- [ ] **Connections Signal Handlers:** Inside `Connections` blocks, place signal handler functions BEFORE properties like `target` or `enabled`.
- [ ] **Separation of Concerns:** Confirm layout files do not inline heavy popup instantiations, complex input masks, or global shortcut bindings.

---

## 3. Design Tokens & Layout Multipliers (`.agents/docs/ui/design-tokens.md`)

- [ ] **Scale Multipliers Applied:** Ensure all dimensions, fonts, padding, spacing, and radii use the scaling multipliers:
  - Fonts: `* Theming.fontMultiplier`
  - Padding / Dimensions: `* Theming.paddingMultiplier`
  - Spacing / Gaps: `* Theming.spacingMultiplier`
  - Radii: `* Theming.radiusMultiplier`
- [ ] **No Token Soup:** Ensure context-specific dimensions use a hardcoded base number multiplied by the multiplier (e.g. `40 * Theming.paddingMultiplier`), not complex additions of multiple tokens.
- [ ] **Color Roles:** Ensure colors use `Theming.<role>` and `Theming.withAlpha()`. Zero hardcoded hex codes.

---

## 4. Performance & Frame Budget (`.agents/docs/constraints/performance.md`)

- [ ] **8ms Frame Budget:** Ensure heavy computation (JSON parsing, large file reads, image processing) is offloaded to the Go daemon or background worker pools.
- [ ] **`layer.enabled` Gating:** Ensure `layer.enabled` is NOT enabled permanently on resizing containers. Shader effects must gate `layer.enabled` strictly to active animation states (e.g. `layer.enabled: ripple.running`).
- [ ] **Clipping Primitives:** Ensure `Quickshell.Widgets.ClippingRectangle` or `MatusMaskedImage` is used for rounded image/child clipping instead of allocating full `MultiEffect` mask pairs.
- [ ] **Process Spawns:** Zero `Process` or shell forks for tasks handled natively by Quickshell APIs or the Go daemon.
- [ ] **Timer Throttling:** Ensure no high-frequency polling timers exist on the QML thread.

---

## 5. Wayland & Quickshell Gotchas (`.agents/docs/constraints/gotchas.md`)

- [ ] **Input Masks (`Region`):** Check that layer surfaces with transparent hitboxes provide a dynamic `mask: Region` and gate inactive zones to `null`.
- [ ] **`activePopups` Counter:** Verify popout panels increment `MatusOverlays.activePopups` on open and decrement on close.
- [ ] **Bar Widgets Chrome:** Verify bar widgets in `quickshell/Modules/Bar/Widgets/` hold NO chrome of their own and delegate all slot backgrounds to `MatusBarGroup` / `MatusBarChrome`.
- [ ] **Idle Monitors & Seat Grabs:** Ensure `IdleMonitor` timeouts are never changed on live instances; verify lockscreen grace periods do not trigger the black screen trap.

---

## 6. Go Backend & IPC Standards (`.agents/docs/backend/`)

- [ ] **Per-Connection Write Locks:** Ensure all socket responses and broadcasts in Go acquire `client.mu.Lock()` with write deadlines to prevent interleaved JSON lines.
- [ ] **Subsystem Isolation:** Verify subsystems in `backend/internal/` do not import sibling subsystems directly.
- [ ] **Native Wayland Client (`dux-go`):** Verify screencopy and color picking use in-memory POSIX shm buffers (`memfd_create`) rather than spawning CLI tools (`grim`/`slurp`/`hyprpicker`).
- [ ] **Leveled Logging:** Ensure Go code uses `matus/internal/logger` (`logger.Debugf`, `logger.Infof`, `logger.Errorf`), never raw `fmt.Println`.
- [ ] **Testing:** Verify table-driven tests exist for new Go packages (`make test`).
