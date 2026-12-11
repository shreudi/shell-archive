---
name: code-convention
description: Enforce clean, readable QML coding conventions, building-block comments, and proper separation of concerns aligned with Caelestia shell best practices.
---

## Rules & Conventions

### 1. Separation of Concerns (Spaghetti Elimination)
- **Visual vs Non-Visual**: Layout components focus purely on layout, margins, and presentation. Keep logic out of them.
- **Extract Cross-Cutting Wiring**: Do not inline popup/overlay instantiations, their toggle connections, complex input masks, or `GlobalShortcut`/event bindings inside layout files. Centralize each concern in a dedicated sibling file (e.g. a `<Module>Overlays`, `<Module>Shortcuts`, or `<Module>Mask` file) — pick the split that matches the module's shape.

### 2. Property Naming (`_` Prefix for Internal State)
- **Use `_` for Internal/Private State**: Prefix internal properties, helper functions, and throwaway bindings with `_` (e.g. `property bool _updatingFromUser: false`, `property var _cachedItems: []`, `readonly property var _: { ... }`).
- **Clean Distinction**: Distinguish private vs public API through this naming convention (matching Caelestia shell best practices) rather than artificial comment headers.
- **Public API**: Public properties remain clean and unprefixed (e.g. `property string text`, `property bool active`).

### 3. Minimal, Human Comments (Anti-Verbosity & Greppability)
- **No File-Header Essays**: NEVER place multi-line descriptive summaries, AI-generated essays, or verbose paragraphs at the top of files.
  - Reusable/shared components may have at most a single 1-line description of purpose/usage (e.g. `// General-purpose action button with sizing presets`).
  - Single-use and self-explanatory files should have zero top-of-file comments.
- **No Decorative Comment Banners**: Ban artificial headers like `// --- Public API ---`, `// --- Local State ---`, `// --- Layout & Geometry ---`, `// --- Functions ---`, `// --- Signals ---`. Rely on standard Qt section ordering and `_` naming.
- **Building-Block UI Comments**: Place short, plain building-block comments directly above major UI containers or key actionable controls for fast skimming and grepability:
  ```qml
  // Left column for clock visualiser
  ColumnLayout { ... }

  // Clear button
  MatusIconButton { ... }
  ```
- **No Obvious Comments**: Only comment non-obvious math, workarounds, or critical architectural notes (e.g. `// Ensure even size so icon is centered`). Never comment obvious properties or bindings.

### 4. Code & Section Ordering (QML files)
- **Object Ordering**: Strictly enforce the standard Qt convention ordering in every QML file:
  1. `id`
  2. `property` declarations (public API first, then internal `_` properties, then animations)
  3. `signal` declarations
  4. JavaScript `functions`
  5. Object properties (bindings)
  6. Child objects
  7. Component definitions (inline `component` declarations go at the end of the file)
- **Connections Sorting**: Inside `Connections` blocks, place all signal handler functions (e.g., `function onX()`) **before** any properties/bindings (like `target` or `enabled`) to satisfy linter rules.

### 5. Prefer Simplicity Over Verbosity
- **Avoid Redundant Properties**: Do not create properties that simply mirror another property or signal. Use the original property directly.
- **Avoid Duplicate Layout Declarations**: Don't set both `implicitWidth` and `Layout.preferredWidth` to the same value — Layout wins inside a layout, so the `implicit*` declaration is dead. Pick one.
- **Use Component Presets**: Prefer a component's preset API (e.g. `MatusButton.Size.M`) over overriding internal sizing properties (`buttonHeight`, `implicitHeight`) with arbitrary numbers. Only override when the preset system genuinely can't express the intent.
- **Avoid Over-Usage of Tokens**: Using hardcoded base values scaled by multipliers is far more readable than complex token additions. Use tokens when it makes sense (colors, durations, curves), but for context-specific dimensions use hardcoded base values scaled by multipliers: e.g. `40 * Theming.paddingMultiplier`. (Established exceptions: modal panel sizes like `modalWidth: 1200` follow raw-pixel convention; background widgets under `quickshell/Modules/Background/BackgroundWidgets/` rooted at `BackgroundWidgetRoot` are unscaled on purpose — their wrapper canvas applies `widgetScale`/`renderScale` scaling, so use raw bases outside `MatusSupersampled` holders and `base * root.renderScale` inside them, never `Theming.*Multiplier`, which would double-scale).

### 6. Directory Structure Cohesion
- **Flat Sibling Modules**: Prefer flat, shallow module hierarchies over deep folder nesting. Keeps import paths clean and navigation fast (e.g. `quickshell/Modules/Bar`, `quickshell/Modules/Drawers` rather than `quickshell/Modules/Foo/Bar/Baz`).

### 7. Qt GUI UX Design Principles
- **Hick's Law**: Reduce simultaneous choices; hide secondary controls behind progressive disclosure (popouts, expandable rows, or detail subpages).
- **Miller's Law**: Chunk related items into small groups; limit active type sizes per zone (max 3).
- **von Restorff Effect**: Reserve `Theming.primary` / `primaryContainer` accent roles strictly for the primary action or active state so focal points stand out.
- **Inverted Pyramid & Progressive Disclosure**: Lead with the most critical data or action; reveal secondary details on click, hover, or subpage navigation.
- **Proximity & Similarity**: Group related controls with consistent spacing (`Theming.spacingMultiplier`) and shared container treatments (`surfaceContainerLow` / `MatusConnectedRow`).
- **Doherty Threshold & Peak-End Rule**: Provide immediate, responsive feedback via M3E motion tokens (`MatusMotion` / `MatusRipple`) and clear completion/confirmation states.
- **WCAG State Integrity**: Never use color alone to signal state — always pair color with an icon (`MatusIcon`), shape change, or text label.

### 8. Qt Quick / QML & Quickshell Best Practices
- **Bound Components & Typed Delegates**: Prefer `pragma ComponentBehavior: Bound` and declare explicit `required property` fields on `Repeater`/`ListView` delegates instead of relying on unqualified context-property lookups.
- **Strong Typing**: Use concrete QML types (`int`, `real`, `bool`, `string`, `color`, `list<...>`) and typed function signatures (`function foo(x: int): bool`); reserve `var` only for genuinely dynamic JS objects/arrays.
- **Declarative Bindings First**: Express derived UI state as reactive bindings rather than imperative `onChanged` assignments. Avoid accidentally overwriting a binding with `=`; use `Binding` or explicit state properties when needed.
- **Layout & Sizing Discipline**: Use `implicitWidth`/`implicitHeight` on reusable components and `Layout.*` on children inside `RowLayout`/`ColumnLayout`/`GridLayout`; never mix `anchors` with `Layout.*` on the same item.
- **Lazy Lifecycle & GPU Discipline**: Gate heavy/hidden overlays with `Loader`/`LazyLoader` (`active: false` when closed) rather than keeping them alive with `visible: false`. Use `Quickshell.Widgets.ClippingRectangle` (or `MatusMaskedImage`) for rounded clipping instead of `MultiEffect` masks, and gate `layer.enabled` strictly to active animations.
- **Quickshell Idioms**:
  - Prefer native Quickshell APIs, `FileView`, or the Go daemon (`MatusDaemonService`) over spawning `Process` or polling `Timer`s.
  - Hold non-anchored services alive with `MatusServiceRef { service: ... }` (`qs.Core`) rather than manual `retain()`/`release()` calls.
  - Add scanner anchor imports (`import qs.Modules.X.Y as XY`) whenever a folder is loaded dynamically via `Loader`/`Repeater`, and never create `qmldir` files.
  - Set `WlrLayershell.namespace: "matushell:<name>"` on every `PanelWindow` and gate transparent `mask: Region` hitboxes to `null` when inactive.
