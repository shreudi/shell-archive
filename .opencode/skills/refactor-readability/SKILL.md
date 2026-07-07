---
name: refactor-readability
description: Simplify QML codebase structure, eliminate verbosity, clean up spaghetti nesting, and enforce clean coding conventions to improve readability and maintainability.
---

## Rules & Conventions

### 1. Separation of Concerns (Spaghetti Elimination)
- **Visual vs Non-Visual**: Visual layout components should focus purely on layout, margins, and presentation.
- **Extract Overlays**: Do not nest popup/overlay instantiations or their toggle connections inside main layout files. Centralize them in a sibling overlay orchestrator (e.g., `UnifiedShellOverlays.qml`).
- **Extract Input Masks**: Centralize complex window input masks into a dedicated masking file (e.g., `UnifiedShellMask.qml`) using declarative `Region` blocks.
- **Extract Shortcuts**: Do not declare `GlobalShortcut` bindings inline in layout modules. Centralize them in a single shortcuts file (e.g., `UnifiedShellShortcuts.qml`).

### 2. Public vs Private Properties (Underscore Cleanup)
- **No Underscore on Public API**: Properties accessed by other components/files must **never** have an underscore prefix (e.g., `_isFlat` → `isFlat`). Underscores are strictly reserved for private properties used only locally.
- **Interface Definitions**: Expose clean, public layout variables as the module's public API and document them clearly.

### 3. Property Grouping & Documentation
- **Group by Concern**: Always group properties logically in QML files using structured headers:
  - `// --- Public API ---`
  - `// --- Layout & Geometry ---`
  - `// --- Screen & Monitor State ---`
  - `// --- Local Private State ---`
  - `// --- Reveal & Motion State ---`
- **Concise Comments**: Do not overpopulate properties with multi-line paragraphs. Condense comments to single-line explanations of *why* the property is set, avoiding obvious descriptions of *what* it is. Preserve critical architectural warnings but structure them into crisp, readable notes.
- **Refactoring Comments**: You are explicitly allowed to edit, restructure, and simplify existing comments to make them cleaner, provided critical architectural rationale is preserved.

### 4. Code & Section Ordering
- **Object Ordering**: Strictly enforce the Qt convention ordering in every file:
  1. `id`
  2. `property` declarations (API → internal → animations)
  3. `signal` declarations
  4. JavaScript `functions`
  5. Object properties (bindings)
  6. Child objects
  7. Component definitions
- **Connections Sorting**: Inside `Connections` blocks, place all signal handler functions (e.g., `function onX()`) **before** any properties/bindings (like `target` or `enabled`) to satisfy Python linter rules.

### 5. Directory Structure Cohesion
- **Flat Sibling Modules**: Keep domain modules flat and shallow at the `Modules/` root (e.g., `Modules/Bar`, `Modules/Drawers`, `Modules/UnifiedShell`) to prevent excessively deep folder hierarchies and maintain clean VFS import paths.
