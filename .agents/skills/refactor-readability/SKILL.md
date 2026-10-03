---
name: refactor-readability
description: Simplify codebase structure, eliminate verbosity, clean up spaghetti nesting, and enforce clean coding conventions for readability and maintainability.
---

## Rules & Conventions

### 1. Separation of Concerns (Spaghetti Elimination)
- **Visual vs Non-Visual**: Layout components focus purely on layout, margins, and presentation. Keep logic out of them.
- **Extract Cross-Cutting Wiring**: Do not inline popup/overlay instantiations, their toggle connections, complex input masks, or `GlobalShortcut`/event bindings inside layout files. Centralize each concern in a dedicated sibling file (e.g. a `<Module>Overlays`, `<Module>Shortcuts`, or `<Module>Mask` file) — pick the split that matches the module's shape.

### 2. Property Naming (No Underscore Prefix)
- **Never** prefix properties or functions with `_`, public or private.
- Distinguish private vs public API through grouping and comments (`// --- Local State ---`), not naming conventions. The prefix adds visual noise without semantic value.

### 3. Prefer Simplicity Over Verbosity
- **Avoid Redundant Comments**: Do not comment obvious code. Only comment *why*, never *what*.
- **Avoid Redundant Properties**: Do not create properties that simply mirror another property or signal. Use the original property directly.
- **Avoid Duplicate Layout Declarations**: Don't set both `implicitWidth` and `Layout.preferredWidth` to the same value — Layout wins inside a layout, so the `implicit*` declaration is dead. Pick one.
- **Use Component Presets**: Prefer a component's preset API (e.g. `MatusButton.Size.M`) over overriding internal sizing properties (`buttonHeight`, `implicitHeight`) with arbitrary numbers. Only override when the preset system genuinely can't express the intent.
- **Avoid OVER usage of tokens**: Using hardcoded values are way more easier to read and understand than using tokens being multiplied and added together. Use tokens only when it makes sense to do so, otherwise use hardcoded values, BUT YOU MUST ALWAYS use scaling multipliers and never hardcode them so for example `buttonSize = 8 * MatusConfig.fontScale`. (Established exception: modal panel sizes like `modalWidth: 1200` follow raw-pixel convention from `Settings.qml`.)

### 4. Property Grouping & Documentation
- **Reusable Components Need Public API Header**: Components designed for reuse (instantiated more than once across files, or intended as a library type) must declare a `// --- Public API ---` header above their public properties and signals. Single-use files don't need this header.
- **Group by Concern**: Group properties logically with structured header comments. Examples: `// --- Public API ---`, `// --- Layout & Geometry ---`, `// --- Local State ---`. Use whichever headers fit the file; the list above is illustrative, not prescribed.
- **Comment Style Distinction**:
  - `// --- Name ---` decorator style marks formal API groupings (Public API, Local State, etc.).
  - Plain `// Name` comments mark UI section navigation above layouts.
- **Single Comments on UI Layouts for Easier Lookup**: Every major UI layout/container gets exactly ONE comment on the line above it describing what it does. Never multi-line comments per property. Never zero comments on a non-trivial layout block.
- **Concise Comments**: Condense comments to single-line explanations of *why* a property is set, avoiding obvious descriptions of *what* it is. Preserve critical architectural warnings but structure them into crisp, readable notes.
- **Refactoring Comments**: Explicitly allowed to edit, restructure, and simplify existing comments, provided critical architectural rationale is preserved.

### 5. Code & Section Ordering (QML files)
- **Object Ordering**: Strictly enforce the Qt convention ordering in every QML file:
  1. `id`
  2. `property` declarations (API → internal → animations)
  3. `signal` declarations
  4. JavaScript `functions`
  5. Object properties (bindings)
  6. Child objects
  7. Component definitions (inline `component` declarations go at the end of the file)
- **Connections Sorting**: Inside `Connections` blocks, place all signal handler functions (e.g., `function onX()`) **before** any properties/bindings (like `target` or `enabled`) to satisfy Python linter rules.

### 6. Directory Structure Cohesion
- **Flat Sibling Modules**: Prefer flat, shallow module hierarchies over deep folder nesting. Keeps import paths clean and navigation fast (e.g. `quickshell/Modules/Bar`, `quickshell/Modules/Drawers` rather than `quickshell/Modules/Foo/Bar/Baz`).
