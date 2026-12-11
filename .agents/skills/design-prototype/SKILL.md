---
name: design-prototype
description: Structured design and prototyping workflow for new Matushell screens/modules, major redesigns, and UX audits. Covers 7-item intake, state inventory, multi-direction HTML/CSS/JS prototyping, QML token/component mapping, and bounded verification/UX audit.
---

# Design Prototype & UX Audit Workflow

Use this skill when designing a new screen or module, performing a major UI redesign, or running a structured UX audit. For everyday component styling and token rules, pair with [`design-standard`](../design-standard/SKILL.md).

## Step 1: 7-Item Intake Check

Gather context from the repository and user request first. Ask concise questions **only** for missing items that materially affect the layout:

1. **Target surface:** Bar widget, dock, popout/drawer, floating window, or full-screen overlay/modal.
2. **Screen shape & geometry:** Anchored edge, aspect ratio, panel/window bounds, and expansion direction.
3. **Resolution & DPI:** Scaling expectations with `Theming.*Multiplier` (`fontMultiplier`, `paddingMultiplier`, `spacingMultiplier`, `radiusMultiplier`). Exception: background widgets (`quickshell/Modules/Background/BackgroundWidgets/`) are exempt — the wrapper canvas applies `widgetScale`/`renderScale`, so raw bases outside `MatusSupersampled` holders and `base * root.renderScale` inside them.
4. **Existing design system:** `Theming.qml` M3 roles, 6-tier tonal hierarchy, and `qs.Components.*` catalog.
5. **Content priority ranking:** Primary action/readout vs secondary controls vs tertiary metadata.
6. **Viewing distance & input mode:** Pointer, keyboard shortcuts/focus navigation, trackpad gestures, or glanceable OSD.
7. **Locale & compositor constraints:** Hyprland layer-shell (`WlrLayershell.namespace`), seat/focus grabs, and text length/truncation.

## Step 2: Screen & State Inventory

Define every required state before sketching layouts:

| State | Required Behavior |
| :--- | :--- |
| **`default`** | Normal resting and interactive presentation with clear primary hierarchy |
| **`loading`** | Non-blocking skeleton or `MatusLoadingIndicator` / `MatusSpinner` with preserved layout bounds |
| **`empty`** | Clear explanation + icon (`MatusIcon`) + explicit next action |
| **`error`** | Concise error message + icon/shape indicator (never color alone) + retry action |
| **`success`** | Clear completion feedback (visual state change + text/icon) |
| **Feature-specific** | `disabled`, `hover`, `pressed`, `selected`, `offline`, `updating`, or permission-gated states |

## Step 3: HTML/CSS/JS Prototyping Before QML

Before writing QML, prototype **2–3 genuinely distinct layout directions** in zero-dependency HTML/CSS/JS:

- **Vary structure, not paint:** Each direction must differ in information hierarchy, density, or navigation pattern (e.g., compact single-column list vs split master-detail vs card grid) — never just color swaps.
- **Use Matushell's M3 palette & type scale:** Map CSS variables directly to `Theming.qml` roles (`--surface`, `--surface-container-low`, `--surface-container`, `--surface-container-high`, `--surface-container-highest`, `--primary`, `--primary-container`, `--secondary-container`, `--error`, `--error-container`, and their `--on-*` counterparts) and follow the zero-border tonal hierarchy.
- **Interactive state switcher:** Include a lightweight control bar in the HTML prototype to toggle `default`, `loading`, `empty`, `error`, and `success` states.
- **Sign-off gate:** Present the directions to the user and get explicit direction approval before implementing QML.

## Step 4: Implementation Plan & QML Mapping

Once a direction is approved, produce a concrete QML mapping plan:

1. **Token mapping:** Map every surface, text, spacing, radius, and motion transition to `Theming.*`, `Theming.*Multiplier`, and `MatusMotion` / `Components/Animations/` (background widgets excepted from multipliers — see intake item 3).
2. **Component mapping:** Map each UI element to `qs.Components.*` (see [`design-standard`](../design-standard/SKILL.md)). Explicitly flag any gaps (e.g., standalone toolbars, snackbar, tooltip, checkbox, radio) that require custom composition.
3. **Mock-data first:** Implement the QML view with local mock data first so all states (`default`, `loading`, `empty`, `error`, `success`) can be verified cleanly before wiring `Services.*` or `matus` backend IPC.

## Step 5: Verification & Structured UX Audit

### Bounded Visual Diff Loop (Max 3 Rounds)

Compare the rendered QML against the approved prototype and [`design-standard`](../design-standard/SKILL.md) using a structured table (stop after at most 3 fix rounds):

| Element | Expected | Actual | Fix |
| :--- | :--- | :--- | :--- |
| `<component/zone>` | `<prototype/spec behavior>` | `<observed behavior>` | `<targeted QML change>` |

### 3-Tier UX Audit Findings

Classify any remaining issues or standalone audit results into three tiers:

- **Critical:** WCAG contrast failures, color-only state indicators (missing icon/shape/text), broken keyboard focus/navigation, clipped or unreachable hit targets.
- **Warning:** Hick's Law violations (too many simultaneous choices), Miller's Law violations (unchunked groups or >3 active type sizes per zone), von Restorff violations (overuse of `primary` accent diluting the focal point).
- **Opportunity:** Progressive disclosure refinements, M3E spatial/effects motion polish, tighter `qs.Components.*` reuse.
