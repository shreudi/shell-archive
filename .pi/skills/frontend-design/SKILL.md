---
name: frontend-design
description: Design and implementation rules for QML components. Handles M3 Expressive aesthetics, surface colour hierarchy, the shared component catalog, motion tokens, layout scaling, research of reference widgets, and imports guidelines.
---

# Frontend Design Skill

This skill governs the creation of QML interfaces and components following Material Design 3 Expressive, Matushell's surface colour hierarchy, and its token system.

---

## 1. M3 Colour Language (Surface Hierarchy)

Speak M3 colour-role language — never raw colors, never ad-hoc greys. Surfaces climb the Caelestia-aligned tonal hierarchy; **`docs/ui/colours-hierarchy.md` is authoritative** for which tier a surface belongs to.

| Tier | Token | Use for |
|---|---|---|
| Base canvas | `Theming.surface` + `baseTransparency` | Root windows, bar/drawer/dock backgrounds, popout bodies, OSD, modals, Hub window |
| Primary cards & pills | `Theming.surfaceContainer` + `layerTransparency` | Bar widget pills, CC sections, dashboard cards, search fields, Hub sidebar/page cards |
| Nested inset rows | `Theming.surface` + `layerTransparency` | Rows/cards inside a `surfaceContainer` host (recessed cut-out look) |
| Elevated chips & badges | `Theming.surfaceContainerHighest` | Draggable chips, floating badges |
| Sliders & progress | active `Theming.primary` / inactive `Theming.secondaryContainer` | M3 Expressive slider spec |

- **No borders:** visual separation comes from surface tiers. Borders are prohibited except on text inputs.
- **Active state:** shifting the background to `primaryContainer` / `primaryContainerOn`. Never outlines.
- **State layers:** hover 8% (`Theming.opacityHover`), press 12% (`Theming.opacityPress`) via `Theming.withAlpha()` — `Theming.surfaceOn` for neutral controls, `Theming.primary`/`primaryOn` for accent ripples on interactive rows/chips.
- **Content colours:** text/icons use `on*` roles (`onSurface`, `primaryOn`, `surfaceOn`), never guessed inverses.

---

## 2. Reuse the Component Catalog Before Building

`Components/` (imported as `qs.Components.<Subfolder>`) is the M3 component library — check it before writing any new UI:

| Need | Use |
|---|---|
| Buttons | `Buttons/` — `MatusButton`, `MatusIconButton`, `MatusResetButton`, `MatusConnectedButton`, `MatusSplitButton`, `MatusToggleSwitch` |
| Rows & settings | `Rows/` — `MatusRowLayout`, `MatusConnectedRow`, `MatusToggleRow`, `MatusStepperRow`, `MatusSliderRow`, `MatusTextInputRow` |
| Sliders | `Sliders/` — `MatusSlider`, `MatusWaveSlider` |
| Shapes | `Shapes/` — `MaterialShape` (35 M3 shape presets), `MaterialStateCookie`, `MaterialLoadingIndicator`, `MaterialWatermark` |
| Indicators | `Visual/` — `MatusCircularProgress`, `MatusProgressIndicator`, `MatusLoadingIndicator`, `MatusSpinner`, `MatusIcon` |
| Overlays & dialogs | `Overlays/` — `MatusConfirmPopup`, `MatusCenteredModal`, `MatusDetailHost`, `MatusDestroyableLoader`, `MatusFloatingWindow` |
| Text input | `Inputs/` — `StyledTextInput` |
| Decorators | `Visual/` — `RoundCorner`, `MatusDivider`, `MatusRipple`, `MatusMaskedImage`, `MatusScrollBar` |
| Entrance animations | `Animations/` — see §3 |

Only build new when nothing composes; extract a shared component when a pattern repeats in 3+ places (see `code-structure` skill).

### Shared component API constraints
*   **Props In, Signals Out:** shared components must never import services or access operational state directly. They receive values via properties and alert parents via signals.
*   **Implicit Dimensions:** set `implicitWidth`/`implicitHeight` with scaled tokens so the component is self-contained; do not set `Layout.fillWidth` internally. Prefer preset APIs (e.g. `MatusButton.Size.M`) over overriding internal sizing.
*   *Reference:* for component API structures and detail viewport clipping patterns, see **`docs/ui/components.md`**.

---

## 3. Motion (M3 Animation Ladder)

Every animation resolves to `Core/MatusMotion.qml` tokens — **never a raw millisecond value, never an `Easing.*` type**. Climb in order:

1. **Entrance presets** (`Components/Animations/`): `PopAnim` (fade + scale settle), `SlideAnim` (fade + slide-in), `FadeAnim` (opacity only), `RevealAnim` (trigger-driven, auto-replays on flip), `ShapeSettleAnim` (long expressive shape settle).
2. **`MatusAnim`** for transitions individually different from the presets — a `NumberAnimation` with a semantic M3 `type:` (`StandardSmall`…`StandardExtraLarge`, `EmphasizedSmall`…`EmphasizedExtraLarge`, `FastSpatial`…`SlowEffects`) mapping to the right duration + curve pair.
3. **`MatusColorAnim`** for animating colors.
4. **Direct `MatusMotion.duration*`/`curve*`** only when the preset grid genuinely doesn't fit (e.g. sequenced timelines); prefer semantic tokens (`durationFastSpatial`, `curveEmphasizedDecel`) over the raw ladder.

Family semantics (use the right word for the right job):
*   **Spatial** (position/size) — overshoots/bounces in the Expressive scheme (`curveFastSpatial`, `curveDefaultSpatial`, `curveSlowSpatial`).
*   **Effects** (opacity, color, blur) — strictly non-overshooting (`curveFastEffects`, `curveDefaultEffects`, `curveSlowEffects`).
*   **Emphasized** = signature M3 motion for hero/focus/selection morphs; **Standard** = utilitarian on-screen adjustments.
*   *Reference:* for curve signatures and duration tiers, see **`docs/ui/design-tokens.md`** and **`docs/ui/m3-motion-migration.md`**.

---

## 4. Fully Scalable

Spacing, padding, fonts, and corner radii must scale via the `Theming.*Multiplier` tokens driven by user configuration. Never hardcode visual constants; context-specific dimensions use a hardcoded base × the relevant multiplier (e.g. `50 * Theming.paddingMultiplier`).

---

## 5. QML Import Ordering Guidelines
*   **Rule:** QML imports must follow a strict sorting sequence (enforced by project linting).
*   **Sequence:** `QtQuick` > `Qt*` (e.g. `QtQuick.Layouts`, `QtQuick.Effects`) > `Quickshell` > `qs.*` (less-nested first: `qs.Core`, `qs.Services`, `qs.Components.*`, `qs.Modules.*`) > relative paths (`.js` files only).
```qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Buttons
```

---

## 6. M3 Component Research Workflow
Before creating a new visual component, check existing M3 QML implementations in reference projects:

1.  **Fetch the Reference Library:**
    ```bash
    npx opensrc fetch https://github.com/pctrade/end4-pC
    ```
2.  **Explore the Codebase:** Launch an explore subagent to search `~/.opensrc/repos/github.com/pctrade/end4-pC` for the component name (e.g., "chip", "fab", "checkbox").
3.  **Adapt to Matushell:** Study the reference layout and adapt it:
    *   Map their colors to Matushell M3 colour roles per §1 (e.g. `Theming.primaryContainer`).
    *   Compose from the existing `Components/` catalog (§2) wherever possible.
    *   Replace animation properties with the motion ladder (§3): entrance presets → `MatusAnim` types → `MatusMotion` tokens.
