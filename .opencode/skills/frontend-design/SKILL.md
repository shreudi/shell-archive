---
name: frontend-design
description: Design and implementation rules for QML components. Handles M3 Expressive aesthetics, layout scaling, research of end4 reference widgets, and imports guidelines.
---

# Frontend Design Skill

This skill governs the creation of QML interfaces and components following Material Design 3 Expressive and Matushell's token system.

---

## 1. M3 Expressive Visual Rules
*   **No Borders:** Visual separation comes from surface color tiers (`surface` → `surfaceContainer` → `surfaceContainerHigh` → `surfaceContainerHighest`). Borders are prohibited except on text inputs.
*   **Active State:** Indicated by shifting the background to `primaryContainer` / `primaryContainerOn`. Do not use outlines or borders.
*   **Fully Scalable:** Spacing, padding, fonts, and corner radii must scale via user configurations. Never hardcode visual constants.
*   **Spring Motion:** Animations use spatial spring curves (with overshoot/bounce in Expressive mode) and effects curves (smooth arrival for opacity/colors).
*   *Reference:* For token values, scales, and animation curves, see **`docs/ui/design-tokens.md`**.

---

## 2. Shared Component API Constraints
*   **Props In, Signals Out:** Shared components (`Components/Matus*.qml`) must never import services or access operational state directly. They receive values via properties and alert parents via signals.
*   **Implicit Dimensions:** Always set `implicitWidth` and `implicitHeight` using `Theming` tokens so the component is self-contained. Do not set `Layout.fillWidth` internally.
*   *Reference:* For component API structures and detail viewport clipping patterns, see **`docs/ui/components.md`**.

---

## 3. QML Import Ordering Guidelines
*   **Rule:** QML imports must follow a strict sorting sequence (enforced by project linting).
*   **Sequence:** `QtQuick` > `Qt*` (e.g. `QtQuick.Layouts`, `QtQuick.Effects`) > `Quickshell` > `qs.*` (e.g. `qs.Core`, `qs.Components`) > relative paths (e.g. `import "../"`).
```qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components
import "../"
```

---

## 4. M3 Component Research Workflow
Before creating a new visual component, check existing M3 QML implementations in reference projects:

1.  **Fetch the Reference Library:**
    ```bash
    npx opensrc fetch https://github.com/pctrade/end4-pC
    ```
2.  **Explore the Codebase:** Launch an explore subagent to search `~/.opensrc/repos/github.com/pctrade/end4-pC` for the component name (e.g., "chip", "fab", "checkbox").
3.  **Adapt to Matushell:** Study the reference layout and adapt it:
    *   Map their colors to Matushell M3 color roles (e.g. `Theming.primaryContainer`).
    *   Bind dimensions to Matushell padding/spacing scale multipliers.
    *   Replace animation properties with `Theming.motionCurve*` and `Theming.motionDuration*` tokens.
