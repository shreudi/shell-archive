---
name: frontend-design
description: Design and implementation rules for QML components. Enforces Material 3 Expressive aesthetics, surface colour hierarchy, design tokens & multipliers, motion tokens, component catalog reuse, and reference patterns from ii-p3drovfx, end4-pC, and Caelestia.
---

# Frontend Design Skill (Material 3 Expressive)

This skill governs the creation and styling of QML interfaces and components following **Material Design 3 Expressive**, Matushell's tonal surface colour hierarchy, and the `Theming` / `MatusMotion` token system.

---

## 1. Material 3 Expressive Aesthetics & Reference Systems

Matushell draws its visual design and interaction patterns from three reference desktop shells:

| Reference Project | Upstream URL | Design Focus & Patterns |
| :--- | :--- | :--- |
| **`ii-p3drovfx`** | `P3DROVFX/ii-p3drovfx` | Illogical-impulse M3 Expressive layouts, bold display typography, and weather pills |
| **`end4-pC`** | `pctrade/end4-pC` | M3 connected cards, `BarGroup` slot chrome ownership, chips, checkboxes, and segmented rows |
| **`caelestia`** | `caelestia-dots/shell` | Unified single-surface architecture, 6-tier tonal hierarchy, jelly-drop hugging panels, wave sliders |

When designing a new component, fetch and study how `ii-p3drovfx` or `end4-pC` solved the interaction.

---

## 2. Surface Colour Language (Caelestia 6-Tier Hierarchy)

Speak Material 3 color role language. Never use raw hex colors or ad-hoc grayscale tints. Consult **`.agents/docs/ui/colours-hierarchy.md`**:

| Tier | Token | Standard Usage |
| :--- | :--- | :--- |
| **Base Canvas** | `Theming.surface` + `baseTransparency` | Root windows, frame ring, bar/drawer backgrounds, popout body base, OSD, modal backdrops, Hub window |
| **Lowest Container Tier / Primary Cards** | `Theming.surfaceContainerLow` + `layerTransparency` | Dashboard cards & nav rail, Sidebar/Notifications canvas, lowest container surfaces resting on base canvas |
| **Nested Inset Rows** | `Theming.surface` + `layerTransparency` | Rows/cards inside a container host (recessed cut-out look) |
| **Elevated Chips & Badges** | `Theming.surfaceContainerHighest` | Floating badges, interactive tags, and draggable chips |
| **Active States** | `Theming.primaryContainer` / `primaryContainerOn` | Active buttons, selected tabs, checked states (never colored borders) |
| **Sliders & Progress** | Active `Theming.primary`, Inactive `Theming.secondaryContainer` | Expressive continuous tracks and indicators |

### State Layer Rules
- **Hover:** 8% opacity (`Theming.opacityHover`) via `Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover)`.
- **Press:** 12% opacity (`Theming.opacityPress`) with `MatusRipple`.
- **Content Colors:** Text/icons MUST use matching `on*` roles (`onSurface`, `primaryOn`, `surfaceOn`), never inverted colors.
- **Zero Borders Rule:** Visual separation is created purely through surface tonal tiers. Borders are prohibited except on text inputs.

---

## 3. Design Tokens & Scale Multipliers

Always multiply base dimensions by the user's scaling multipliers from `Theming.qml`:

```qml
// CORRECT: Hardcoded base times dynamic multiplier
width: 40 * Theming.paddingMultiplier
height: 32 * Theming.paddingMultiplier
radius: 16 * Theming.radiusMultiplier
font.pixelSize: 15 * Theming.fontMultiplier

// FORBIDDEN: Raw unscaled numbers or complex token math
width: 40                         // WRONG (does not scale)
width: Theming.pad + Theming.gap  // WRONG (hard to read token soup)
```

---

## 4. Reuse the Shared Component Catalog

Check `quickshell/Components/` (imported as `qs.Components.<Subfolder>`) before building custom UI:

| Category | Component Modules & Types |
| :--- | :--- |
| **Buttons** (`qs.Components.Buttons`) | `MatusButton`, `MatusIconButton`, `MatusResetButton`, `MatusConnectedButton`, `MatusSplitButton`, `MatusToggleSwitch` |
| **Rows & Settings** (`qs.Components.Rows`) | `MatusRowLayout`, `MatusConnectedRow`, `MatusToggleRow`, `MatusStepperRow`, `MatusSliderRow`, `MatusTextInputRow` |
| **Inputs** (`qs.Components.Inputs`) | `StyledTextInput`, `MatusStepper` |
| **Sliders** (`qs.Components.Sliders`) | `MatusSlider`, `MatusWaveSlider` (single-pass GPU fragment shader) |
| **Overlays** (`qs.Components.Overlays`) | `MatusCenteredModal`, `MatusConfirmPopup`, `MatusDetailHost`, `MatusFloatingWindow` |
| **Shapes** (`qs.Components.Shapes`) | `MaterialShape` (35 M3 presets via `M3Shapes` plugin), `MaterialStateCookie`, `MaterialLoadingIndicator`, `MaterialWatermark` |
| **Visuals** (`qs.Components.Visual`) | `MatusText` (standard text primitive — all labels), `MatusCircularProgress`, `MatusConcavedRect` (static Hub chrome/illustrations only), `MatusDivider`, `MatusWavyDivider`, `MatusFadeEffect`, `MatusFadeFlickable`, `MatusIcon` (all icons), `MatusLoadingIndicator`, `MatusProgressIndicator`, `MatusRipple`, `MatusMaskedImage`, `MatusScrollBar`, `MatusSpinner`, `RoundCorner` |

---

## 5. Material 3 Motion Ladder

Never use raw millisecond literals or arbitrary `Easing.*` types. Follow the motion ladder in **`.agents/docs/ui/motion-and-shapes.md`**:

```
1. Entrance Presets    → PopAnim, SlideAnim, FadeAnim, RevealAnim, ShapeSettleAnim
2. MatusAnim Wrapper   → MatusAnim { type: MatusAnim.Type.DefaultSpatial }
3. MatusColorAnim      → Dedicated M3 color transition wrapper
4. Raw MatusMotion     → MatusMotion.duration* and MatusMotion.curve*
```

- **Spatial Transitions:** (Size, position, translation) use `MatusMotion.curveFastSpatial` / `curveDefaultSpatial` / `curveSlowSpatial`. May overshoot in Expressive mode.
- **Effects Transitions:** (Opacity, color, blur) use `MatusMotion.curveFastEffects` / `curveDefaultEffects` / `curveSlowEffects`. NEVER overshoot.

---

## 6. Bar Widget Chrome Ownership (The end4 Model)

When developing or refactoring Status Bar widgets (`quickshell/Modules/Bar/Widgets/`):
- **Widgets hold NO chrome of their own.** They must never paint their own pill background or hover rectangles.
- All slot chrome is painted exclusively by `MatusBarGroup` using `MatusBarChrome`.
- Interactive widget primitives inherit `MatusBarPillWidget` (for text/icon pills) or `MatusBarIconWidget` (for cookie buttons).
