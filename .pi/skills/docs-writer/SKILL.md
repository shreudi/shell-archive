---
name: docs-writer
description: Use when a unique problem was solved, a non-obvious pattern was discovered, or a design decision was made during feature work or debugging. Captures findings into the categorized docs/ folder.
---

# Docs Writer Skill

This skill guides recording and updating documentation inside `docs/`. These documents capture the author's design decisions, performance findings, and knowngotchas.

---

## 1. Document Categorization Map

When writing, select or update the file matching the domain category below:

| Directory | Target File | Domain / Scope |
|---|---|---|
| **`docs/architecture/`** | `system-services.md` | QS API integrations, CLI processes, backlight/DDC fallback chains. |
| | `bar-panels.md` | Bar modes (Flat vs Hugging), widget loaders, panel anchoring/offsets. |
| **`docs/ui/`** | `design-tokens.md` | Multipliers, fonts, dimensions, opacities, M3 spec curves/easings. |
| | `components.md` | Shared QML components APIs (`MatusButton`, `MatusSliderRow`, etc.). |
| | `motion-and-shapes.md`| Transition patterns, viewport clipping, overshoot buffers, edge shapes. |
| **`docs/constraints/`** | `performance.md` | 8ms loop budget, GPU layers rules, process polling restrictions, JS parsing. |
| | `gotchas.md` | Wayland seat resets, IdleMonitor slider reload bugs, input masks, ScriptModel. |

---

## 2. Writing Conventions
1.  **Explain the "Why", not "What":** Code documents what happens. Explain the structural decisions, failed attempts, and compositor constraints.
2.  **No Pseudocode:** All QML snippets must use actual `Theming` tokens, `MatusLogger` statements, and correct namespaces.
3.  **Keywords/Tags:** Always keep the `Keywords: ...` header at the top of the file updated so AI search indexes it cleanly.
