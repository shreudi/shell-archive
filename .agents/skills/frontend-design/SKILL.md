---
name: frontend-design
description: Design and implementation rules for QML components. Enforces Material 3 Expressive aesthetics, surface colour hierarchy, design tokens & multipliers, motion tokens, component catalog reuse, and reference patterns from ii-p3drovfx, end4-pC, and Caelestia.
---

# Frontend Design Skill (Material 3 Expressive)

Governs QML UI design and implementation in Matushell using **Material 3 Expressive**, the 6-tier tonal surface hierarchy, `Theming.*Multiplier` scaling, and `MatusMotion`.

## 1. Material 3 Expressive Principles

- **Task before treatment:** Clarify the user's primary action first; visual expression must support hierarchy and comprehension, never obscure controls.
- **Semantics before spectacle:** Shape, color, and motion encode meaning (active vs inactive, spatial vs effect, primary vs secondary).
- **Intentional expression with restraint:** Use bold M3E shapes, connected groups, and springy spatial motion on hero/interactive surfaces; keep dense settings, lists, and data views calm and scannable.
- **Complete states:** Every interactive surface must handle default, hover (`Theming.opacityHover` 8%), press (`Theming.opacityPress` 12% + `MatusRipple`), selected/active (`primaryContainer` / `primaryContainerOn`), disabled, loading, empty, and error states.
- **Reference shells:** Study `P3DROVFX/ii-p3drovfx` (M3E layouts, display type), `pctrade/end4-pC` (connected cards, `BarGroup` chrome), and `caelestia-dots/shell` (unified shell, 6-tier tonal hierarchy, wave sliders) via `opensrc` before inventing patterns.

## 2. Surface Colour Hierarchy (Zero-Border 6-Tier System)

Never use raw hex codes or ad-hoc grayscale tints. Visual separation comes from tonal tiers — **borders are prohibited except on text inputs** (see [colours-hierarchy.md](../../docs/ui/colours-hierarchy.md)):

| Tier | Token | Standard Usage |
| :--- | :--- | :--- |
| **Base Canvas** | `Theming.surface` + `baseTransparency` | Root windows, frame ring, bar/drawer backgrounds, popout base, OSD, modals, Hub window |
| **Primary Containers** | `Theming.surfaceContainerLow` + `layerTransparency` | Dashboard cards, nav rail, Sidebar/Notifications canvas |
| **Nested Inset Rows** | `Theming.surface` + `layerTransparency` | Rows/cards inside a container host (recessed cut-out look) |
| **Elevated Chips & Badges** | `Theming.surfaceContainerHighest` | Floating badges, interactive tags, draggable chips |
| **Active / Selected** | `Theming.primaryContainer` / `primaryContainerOn` | Active buttons, selected tabs, checked states |
| **Sliders & Progress** | Active `Theming.primary`, Inactive `Theming.secondaryContainer` | Continuous tracks and indicators |

Text and icons must use matching `on*` roles (`surfaceOn`, `primaryOn`, `primaryContainerOn`).

## 3. Scaling Multipliers & Typography

Always multiply hardcoded base dimensions by `Theming.*Multiplier` (`fontMultiplier`, `paddingMultiplier`, `spacingMultiplier`, `radiusMultiplier`). Never use raw unscaled numbers or token-addition soup.

```qml
width: 40 * Theming.paddingMultiplier
radius: 16 * Theming.radiusMultiplier
font.pixelSize: 15 * Theming.fontMultiplier
```

Every UI label uses `MatusText` (never bare `Text` unless `// matus-text-keep: <reason>`). Every Material Symbols glyph uses `MatusIcon`.

## 4. M3 Expressive → Matushell Component Map (`qs.Components.*`)

Always reuse `quickshell/Components/` before building custom UI:

| M3 Expressive Concept | Matushell (`qs.Components.*`) |
| :--- | :--- |
| **Buttons & FABs** | `MatusButton`, `MatusIconButton`, `MatusResetButton`, `MatusConnectedButton`, `MatusSplitButton`, `MatusFabMenu` |
| **Chips & Tabs** | `MatusChip`, `MatusTabStrip` |
| **Switches & Steppers** | `MatusToggleSwitch`, `MatusStepper` |
| **Search & Inputs** | `StyledTextInput`, `MatusSearchDropdown`, `MatusSearchList` |
| **Connected Rows & Settings** | `MatusRowLayout`, `MatusConnectedRect`, `MatusConnectedRow`, `MatusDetailConnectedRow`, `MatusToggleRow`, `MatusStepperRow`, `MatusSliderRow`, `MatusTextInputRow` |
| **Sliders & Progress** | `MatusSlider`, `MatusWaveSlider`, `MatusCircularProgress`, `MatusLoadingIndicator`, `MatusProgressIndicator`, `MatusSpinner` |
| **Shapes & Containers** | `MaterialShape`, `ClippingMaterialShape`, `MaterialShapeIcon`, `MaterialStateCookie`, `MaterialLoadingIndicator`, `MaterialWatermark`, `LiquidShape`, `MatusConcavedRect` (static Hub only) |
| **Visuals & Dividers** | `MatusText`, `MatusIcon`, `MatusSwapText`, `MatusDivider`, `MatusWavyDivider`, `MatusRipple`, `MatusSlotRipple`, `MatusMaskedImage`, `MatusFadeEffect`, `MatusFadeFlickable`, `MatusScrollBar`, `MatusColorSwatch`, `MatusDitherBlur`, `MatusSupersampled`, `MatusWallVisual`, `RoundCorner` |
| **Overlays & Hosts** | `MatusCenteredModal`, `MatusConfirmPopup`, `MatusDetailHost`, `MatusFloatingWindow` |

> **Not in `qs.Components/`**: Standalone floating/docked toolbars, snackbar, tooltip, checkbox, and radio are not in `qs.Components/` — do not invent or import nonexistent `Matus*` names for them.

## 5. Material 3 Motion Ladder

Never use raw millisecond literals or `Easing.*`. Climb this ladder in order (see [motion-and-shapes.md](../../docs/ui/motion-and-shapes.md)):

1. **Entrance Presets** (`qs.Components.Animations`): `PopAnim`, `SlideAnim`, `FadeAnim`, `RevealAnim`, `ShapeSettleAnim`
2. **`MatusAnim`**: `MatusAnim { type: MatusAnim.Type.DefaultSpatial }`
3. **`MatusColorAnim`**: Dedicated M3 color transition wrapper
4. **Raw `MatusMotion`**: `MatusMotion.duration*` and `MatusMotion.curve*`

- **Spatial** (size, position, translation): `curveFastSpatial` / `curveDefaultSpatial` / `curveSlowSpatial` (may overshoot in Expressive mode).
- **Effects** (opacity, color, blur): `curveFastEffects` / `curveDefaultEffects` / `curveSlowEffects` (**never** overshoot).

## 6. Bar Widget Chrome Ownership

In `quickshell/Modules/Bar/Widgets/`:
- **Widgets hold NO chrome of their own** — never paint pill backgrounds or hover rectangles inside a widget.
- All slot chrome is painted by `MatusBarGroup` using `MatusBarChrome`.
- Interactive widgets inherit `MatusBarPillWidget` or `MatusBarIconWidget`.
