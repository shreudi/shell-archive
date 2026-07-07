---
name: refactor-readability
description: Simplify codebase structure, eliminate verbosity, clean up spaghetti nesting, and enforce clean coding conventions for readability and maintainability.
---

## Rules & Conventions

### 1. Separation of Concerns (Spaghetti Elimination)
- **Visual vs Non-Visual**: Layout components focus purely on layout, margins, and presentation. Keep logic out of them.
- **Extract Cross-Cutting Wiring**: Do not inline popup/overlay instantiations, their toggle connections, complex input masks, or `GlobalShortcut`/event bindings inside layout files. Centralize each concern in a dedicated sibling file (e.g. a `<Module>Overlays`, `<Module>Shortcuts`, or `<Module>Mask` file) — pick the split that matches the module's shape.

### 2. Property Naming (No Underscore Prefix)
- **Never** prefix properties with `_`, public or private.
- Distinguish private vs public API through grouping and comments (`// --- Local State ---`), not naming conventions. The prefix adds visual noise without semantic value.

### 3. Property Grouping & Documentation
- **Group by Concern**: Group properties logically with structured header comments. Examples: `// --- Public API ---`, `// --- Layout & Geometry ---`, `// --- Local State ---`. Use whichever headers fit the file; the list above is illustrative, not prescribed.
- **Concise Comments**: Condense comments to single-line explanations of *why* a property is set, avoiding obvious descriptions of *what* it is. Preserve critical architectural warnings but structure them into crisp, readable notes.
- **Refactoring Comments**: Explicitly allowed to edit, restructure, and simplify existing comments, provided critical architectural rationale is preserved.

### 4. Code & Section Ordering (QML files)
- **Object Ordering**: Strictly enforce the Qt convention ordering in every QML file:
  1. `id`
  2. `property` declarations (API → internal → animations)
  3. `signal` declarations
  4. JavaScript `functions`
  5. Object properties (bindings)
  6. Child objects
  7. Component definitions
- **Connections Sorting**: Inside `Connections` blocks, place all signal handler functions (e.g., `function onX()`) **before** any properties/bindings (like `target` or `enabled`) to satisfy Python linter rules.

### 5. Directory Structure Cohesion
- **Flat Sibling Modules**: Prefer flat, shallow module hierarchies over deep folder nesting. Keeps import paths clean and navigation fast (e.g. `Modules/Bar`, `Modules/Drawers` rather than `Modules/Foo/Bar/Baz`).
