---
name: design-standard
description: Everyday Material 3 Expressive standard for Matushell QML UI. Enforces M3E principles, WCAG state integrity, 6-tier tonal surface hierarchy, scaling multipliers, motion ladder, bar widget chrome ownership, and qs.Components.* reuse.
---

# Design Standard (Material 3 Expressive)

Everyday UI standard for Matushell QML components using **Material 3 Expressive**, WCAG state integrity, the 6-tier tonal surface hierarchy, `Theming.*Multiplier` scaling, and `MatusMotion`.

## 1. Material 3 Expressive Principles

- **Task before treatment:** Clarify the user's primary action first; visual expression must support hierarchy and comprehension, never obscure controls.
- **Semantics before spectacle:** Shape, color, and motion encode meaning (active vs inactive, spatial vs effect, primary vs secondary).
- **Restraint on dense views:** Use bold M3E shapes, connected groups, and springy spatial motion on hero/interactive surfaces; keep dense settings, lists, and data views calm and scannable.
- **Complete states:** Every interactive surface and view must handle `default`, `loading`, `empty` (with next action), `error` (with retry), `success`, `disabled`, `hover` (`Theming.opacityHover` 8%), `pressed` (`Theming.opacityPress` 12% + `MatusRipple`), and `selected`/`active` (`primaryContainer` / `primaryContainerOn`).
- **Reference shells:** Study `P3DROVFX/ii-p3drovfx` (M3E layouts, display type), `pctrade/end4-pC` (connected cards, `BarGroup` chrome), and `caelestia-dots/shell` (unified shell, 6-tier tonal hierarchy, wave sliders) via `opensrc` before inventing patterns.

## 2. WCAG State Integrity & Accessibility

- **Never use color alone:** Never communicate state (error, warning, success, active/selected, disabled) solely through color. Always pair color with an icon (`MatusIcon`), shape change, or text label.
- **Readable contrast:** Always pair `surface` / `surfaceContainer*` / `primary*` / `error*` backgrounds with their matching `*On` tokens (`surfaceOn`, `surfaceVariantOn`, `primaryOn`, `primaryContainerOn`, `errorContainerOn`).
- **Clear hit targets & focus:** Keep interactive targets comfortably sized (scaled with `Theming.paddingMultiplier`) and ensure keyboard focus/selection states are visually unmistakable.

## 3. Surface Colour Hierarchy (Zero-Border 6-Tier System)

Never use raw hex codes or ad-hoc grayscale tints. Visual separation comes from tonal tiers — **borders are prohibited except on text inputs** (see [colours-hierarchy.md](../../docs/ui/colours-hierarchy.md)):

| Tier | Token | Standard Usage |
| :--- | :--- | :--- |
| **Base Canvas** | `Theming.shellSurface` (or `Theming.surface` inside unified `ShellBackgrounds` which applies `shellSurfaceOpacity` once) | Root windows, frame ring, bar/drawer backgrounds, popout base, OSD, modals, Hub window — respects `oledMode` + `baseTransparency` |
| **Primary Containers** | `Theming.surfaceContainerLow` + `layerTransparency` | Dashboard cards, nav rail, Sidebar/Notifications canvas |
| **Accented Containers** | `primaryContainer` / `secondaryContainer` / `tertiaryContainer` | Expressive domain-themed surfaces (e.g. Hub chapters — see [hub-tones.md](../../docs/architecture/hub-tones.md)) that intentionally use accent container roles instead of `surfaceContainerLow` |
| **Nested Inset Rows** | `Theming.surface` + `layerTransparency` | Rows/cards inside a container host (recessed cut-out look) |
| **Elevated Chips & Badges** | `Theming.surfaceContainerHighest` | Floating badges, interactive tags, draggable chips |
| **Active / Selected** | `Theming.primaryContainer` / `primaryContainerOn` | Active buttons, selected tabs, checked states |
| **Sliders & Progress** | Active `Theming.primary`, Inactive `Theming.secondaryContainer` | Continuous tracks and indicators |

## 4. Scaling Multipliers & Typography

Always multiply hardcoded base dimensions by `Theming.*Multiplier` (`fontMultiplier`, `paddingMultiplier`, `spacingMultiplier`, `radiusMultiplier`). Never use raw unscaled numbers or token-addition soup.

```qml
width: 40 * Theming.paddingMultiplier
radius: 16 * Theming.radiusMultiplier
font.pixelSize: 15 * Theming.fontMultiplier
```

Every UI label uses `MatusText` (never bare `Text` unless `// matus-text-keep: <reason>`). Every Material Symbols glyph uses `MatusIcon`.

**Exception — background widgets:** Widgets under `quickshell/Modules/Background/BackgroundWidgets/` (rooted at `BackgroundWidgetRoot`) are exempt from `Theming.*Multiplier`. `BackgroundWidgetWrapper` applies the widget's own canvas scale (`widgetScale` → `effectiveScale`/`renderScale`, clamped 1–3), and `MatusSupersampled` holders render inner layout at holder-expanded size. So: raw base numbers outside a supersampled holder, `base * root.renderScale` for absolutes inside one — never `Theming.*Multiplier` there (it would double-scale). All other rules (tokens/colors, `MatusText`/`MatusIcon`, motion) still apply.

## 5. M3 Expressive → Matushell Component Map (`qs.Components.*`)

Always reuse `quickshell/Components/` before building custom UI (see [components.md](../../docs/ui/components.md) for the full API reference):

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

## 6. Material 3 Motion Ladder

Never use raw millisecond literals or `Easing.*`. Climb this ladder in order (see [motion-and-shapes.md](../../docs/ui/motion-and-shapes.md)):

1. **Entrance Presets** (`qs.Components.Animations`): `PopAnim`, `SlideAnim`, `FadeAnim`, `RevealAnim`, `ShapeSettleAnim`
2. **`MatusAnim`**: `MatusAnim { type: MatusAnim.Type.DefaultSpatial }`
3. **`MatusColorAnim`**: Dedicated M3 color transition wrapper
4. **Raw `MatusMotion`**: `MatusMotion.duration*` and `MatusMotion.curve*`

- **Spatial** (size, position, translation): `curveFastSpatial` / `curveDefaultSpatial` / `curveSlowSpatial` (may overshoot in Expressive mode).
- **Effects** (opacity, color, blur): `curveFastEffects` / `curveDefaultEffects` / `curveSlowEffects` (**never** overshoot).

## 7. Bar Widget Chrome Ownership

In `quickshell/Modules/Bar/Widgets/`:
- **Widgets hold NO chrome of their own** — never paint pill backgrounds or hover rectangles inside a widget.
- All slot chrome is painted by `MatusBarGroup` using `MatusBarChrome`.
- Interactive widgets inherit `MatusBarPillWidget` or `MatusBarIconWidget`.
