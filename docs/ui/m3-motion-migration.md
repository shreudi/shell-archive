# Material 3 Expressive Motion Architecture & Migration Plan

This document outlines the architectural blueprint and phased roadmap for aligning Matushell with the **Material Design 3 (M3) Motion Specification**, following patterns established in the reference shell **Caelestia** (`caelestia-dots/shell`).

---

## 1. Architectural Goals & Design Philosophy

1. **Centralized Motion Governance**: All motion timing, durations, easing splines, and physics multipliers reside in `Core/MatusMotion.qml`. UI components must never hardcode millisecond values or duplicate cubic-bezier arrays.
2. **Declarative Animation Wrappers**: Replace repetitive 4-to-6-line `NumberAnimation` and `ColorAnimation` blocks with declarative wrappers: `MatusAnim` and `MatusColorAnim`.
3. **Strict Motion Family Allocation**:
   - **Emphasized Family** (M3 Signature 2-Segment Spline): Used for hero & focus elements, active workspace indicators, and major selection morphs.
   - **Standard Family**: Used for utilitarian on-screen layout adjustments, tray expansions, list item shifts, and slider tracks.
   - **Expressive Spatial Family** (Bouncy Spring Overshoot): Used for physical surface popouts, drawer reveals, and modal entries.
   - **Expressive Effects Family** (Strict Non-Overshooting): Used for opacities, FBO blurs, scrims, and color morphs.
4. **Global Speed Scalability**: All durations scale dynamically through `MatusMotion.scaledMs()` governed by `MatusConfig.animation.speedScale` (50% to 200%).

---

## 2. Material 3 Motion Token Reference

### 2.1 Easing Families & Curve Signatures

QtQuick natively evaluates `Easing.BezierSpline` via C++ scenegraph ticks with zero JavaScript overhead. All curves are exposed in `Core/MatusMotion.qml`:

#### A. Emphasized Family (Signature M3 Motion)
- **Emphasized (12-float 2-Segment Spline)**: `[0.05, 0.00, 0.133, 0.06, 0.166, 0.40, 0.208, 0.82, 0.25, 1.00, 1.00, 1.00]`
  - *Behavior*: First segment (`t=0` to `t=0.166`) accelerates rapidly to `y=0.4`, second segment smoothly decelerates to `1.0`.
  - *Usage*: Workspace active pill indicator (`MaterialWorkspaces.qml`), focus state morphing, tab selection indicators.
- **Emphasized Decelerate**: `[0.05, 0.70, 0.10, 1.00, 1.00, 1.00]` — Primary incoming toasts, cards, modals.
- **Emphasized Accelerate**: `[0.30, 0.00, 0.80, 0.15, 1.00, 1.00]` — Dismissal/exits of prominent components.

#### B. Standard Family (Utilitarian Motion)
- **Standard**: `[0.20, 0.00, 0.00, 1.00, 1.00, 1.00]` — On-screen adjustments where attention remains on content.
- **Standard Decelerate**: `[0.00, 0.00, 0.00, 1.00, 1.00, 1.00]` — Entering screen from off-screen.
- **Standard Accelerate**: `[0.30, 0.00, 1.00, 1.00, 1.00, 1.00]` — Exiting screen to off-screen.

#### C. Expressive Spring-Approximated Splines
- **Fast Spatial**: `[0.42, 1.67, 0.21, 0.90, 1.00, 1.00]` (~18–20% overshoot for interactive buttons, chips, micro-cards).
- **Default Spatial**: `[0.38, 1.21, 0.22, 1.00, 1.00, 1.00]` (~8–12% overshoot for popouts, Control Center, modals).
- **Slow Spatial**: `[0.39, 1.29, 0.35, 0.98, 1.00, 1.00]` (~10–14% overshoot for drawers and full-screen transitions).
- **Effects (Fast / Default / Slow)**: `[0.34, 0.80, 0.34, 1.00, 1.00, 1.00]` (0.0% overshoot, strictly bounded).

---

### 2.2 Duration Token Tiers

M3 defines discrete duration tokens mapped to scale tiers in `Core/MatusMotion.qml`:

| Scale Tier | Token Property | Base Duration | Intended Usage |
| :--- | :--- | :--- | :--- |
| **Small** | `MatusMotion.durationSmall` (`durationShort4`) | 200 ms | Micro-state indicators, switch toggles, small icons |
| **Normal** | `MatusMotion.durationNormal` (`durationMedium4`) | 400 ms | Standard container transforms, dialog entries, Emphasized pill morphs |
| **Large** | `MatusMotion.durationLarge` (`durationLong4`) | 600 ms | Extended sheet reveals, list reordering |
| **Extra Large** | `MatusMotion.durationExtraLarge` (`durationExtraLong4`) | 1000 ms | Macro scene choreography, session transitions |
| **Expressive Spatial** | `durationFastSpatial`<br>`durationDefaultSpatial`<br>`durationSlowSpatial` | 350 ms<br>500 ms<br>650 ms | Snappy button bounce<br>Standard panel slide<br>Macro curtain reveal |
| **Expressive Effects** | `durationFastEffects`<br>`durationDefaultEffects`<br>`durationSlowEffects` | 150 ms<br>200 ms<br>300 ms | Hover micro-fade<br>Scrim opacity<br>Smooth color state morph (`MatusColorAnim`) |

---

## 3. Centralized Controller Primitives

### 3.1 `MatusAnim.qml` (Declarative `NumberAnimation` Wrapper)
```qml
import QtQuick
import qs.Components.Animations

// Spatial surface reveal
Behavior on width {
    MatusAnim {
        type: MatusAnim.FastSpatial
    }
}

// Active indicator pill (M3 Emphasized 2-segment curve)
Behavior on x {
    MatusAnim {
        type: MatusAnim.Emphasized
    }
}

// Opacity transition
Behavior on opacity {
    MatusAnim {
        type: MatusAnim.FastEffects
    }
}
```

Available `type` enum values:
- `MatusAnim.FastSpatial` (350ms, snappy bounce)
- `MatusAnim.DefaultSpatial` (500ms, standard panel bounce)
- `MatusAnim.SlowSpatial` (650ms, macro drawer bounce)
- `MatusAnim.FastEffects` (150ms, non-overshooting alpha)
- `MatusAnim.DefaultEffects` (200ms, non-overshooting alpha)
- `MatusAnim.SlowEffects` (300ms, non-overshooting alpha)
- `MatusAnim.StandardSmall`, `Standard`, `StandardLarge`, `StandardExtraLarge` (Standard utilitarian curves)
- `MatusAnim.EmphasizedSmall`, `Emphasized`, `EmphasizedLarge`, `EmphasizedExtraLarge` (True 12-point M3 Emphasized spline)

### 3.2 `MatusColorAnim.qml` (Declarative `ColorAnimation` Wrapper)
```qml
import QtQuick
import qs.Components.Animations

Behavior on color {
    MatusColorAnim {} // Defaults to 300ms expressiveSlowEffects
}
```

---

## 4. Phased Migration Roadmap

### Phase 1: Core Primitives (`Components/`) — DONE
- [x] **Prerequisite**: `MatusColorAnim.qml` gained a `type` property (reuses `MatusAnim.Type`, effects family only — color never overshoots; unknown values fall back to `SlowEffects`).
- [x] **`Components/Buttons/`**:
  - `MatusButton.qml`: Corner radius morphs → `MatusAnim { type: MatusAnim.FastSpatial }`, hover state overlay → `MatusColorAnim { type: MatusAnim.FastEffects }`, width morph → `MatusAnim { type: MatusAnim.StandardSmall }` (utilitarian layout shift).
  - `MatusIconButton.qml`: Background + icon hover/press recolors → `MatusColorAnim { type: MatusAnim.FastEffects }`.
  - `MatusConnectedButton.qml`: Segment color transitions → `MatusColorAnim { type: MatusAnim.FastEffects }`, selection radius morphs → `MatusAnim { type: MatusAnim.EmphasizedSmall }`.
  - `MatusToggleSwitch.qml`: Track recolor (new `Behavior on color`) + outline fade → FastEffects family. **DEVIATION**: handle slide stays `MatusAnim { type: MatusAnim.FastSpatial }`, not FastEffects — the thumb's overshoot amplification (`_amplifiedX`) needs the spline to pass 1.0; an effects curve would neutralize it and kill the expressive bounce.
- [x] **`Components/Rows/` & `Components/Sliders/`**:
  - `MatusConnectedRow.qml` & `MatusConnectedRect.qml`: Hover recolor → `MatusColorAnim { type: MatusAnim.FastEffects }`; card connection bounds → `MatusAnim { type: MatusAnim.FastSpatial }`.
  - `MatusSlider.qml` & `MatusWaveSlider.qml`: Track/thumb morphs → `MatusAnim { type: MatusAnim.StandardSmall }` (slider handle size, `_animPosition` value settle, wave handle height, wave amplitude/line-width flatten). Wave track colors → `MatusColorAnim { type: MatusAnim.DefaultEffects }`. Wave `_pos` value-tracking and the bouncy `_revealAnimation` deliberately retain `DefaultSpatial`.
  - Not in scope / deliberate skips: `MatusProgressIndicator.qml` (caller-controlled `animationDuration` Linear smoothing — a token wrapper would break its public API), `MaterialLoadingIndicator.qml` (pure spring/cycle physics, no token Behaviors).
  - Follow-up sweep beyond the original spec: `MatusSplitButton.qml` (colors → FastEffects, chevron rotation → DefaultSpatial, flyout yScale/opacity → FastSpatial/FastEffects, corner morphs → EmphasizedSmall), `MatusCircularProgress.qml` (sweep → FastSpatial), `MatusLoadingIndicator.qml` (idle fade → DefaultEffects), `MatusResetButton.qml` (opacity → FastEffects), `MatusScrollBar.qml` (opacity → FastEffects), `MatusFadeEffect.qml` (edge fades → SlowEffects), `MatusDetailHost.qml` (height → single `MatusAnim` with a directional `type:` binding — the gotchas curve-split rule expressed through the wrapper), `ControlCenter/QuickActionButton.qml` and `Hub/GridTile.qml` (mirror MatusButton).
  - Final deliberate keeps in `Components/` (raw animation blocks are correct here): `MatusRipple.qml` (imperative one-shot choreography with hand-tuned pause/fade), `MatusProgressIndicator.qml` (caller-controlled `animationDuration` API), `MatusCenteredModal.qml` (animation-config public API with raw enter/exit curves + close-finish lifecycle on the Behavior), `MatusWaveSlider.qml` (`_pos` value-tracking, bouncy `_revealAnimation`, wave phase cycle), and the `Animations/` preset primitives themselves. Remaining inline blocks in `Modules/` are Phase 2/3 scope.

### Phase 2: Bar & Widgets (`Modules/Bar/`)
- [ ] **`MaterialWorkspaces.qml` & `Workspaces.qml`**:
  - **CRITICAL M3 UPDATE**: Migrate active workspace indicator pill width & X-position from `FastSpatial` to `MatusAnim { type: MatusAnim.Emphasized }` (400ms M3 Emphasized spline). This eliminates spring jitter on narrow bar tracks while matching Caelestia's `ActiveIndicator.qml`.
- [ ] **`Clock.qml` & `SystemTray.qml`**:
  - Migrate date/time expansion animations to `MatusAnim { type: MatusAnim.StandardSmall }`.
- [ ] **`BarPopout.qml` & Control Center**:
  - Retain `DefaultSpatial` for curtain reveal, ensure overlay tab switches use `MatusAnim { type: MatusAnim.Emphasized }`.

### Phase 3: Drawers & System Surfaces (`Modules/Drawers/`, `Modules/Hub/`, `Modules/Lockscreen/`)
- [ ] **`DrawersContent.qml` & `DrawerBackground.qml`**:
  - Retain curtain reveal progress with `DefaultSpatial`.
  - Migrate search filtering list reordering and view mode toggles to `MatusAnim { type: MatusAnim.Emphasized }`.
- [ ] **`HubPages.qml` & `HubStackPage.qml`**:
  - Navigation tab highlights & page crossfade transitions: Migrate to `MatusAnim { type: MatusAnim.Emphasized }`.
- [ ] **`LockscreenSurface.qml` & `Osd.qml`**:
  - Volume/Brightness bar expansion: Use `MatusAnim { type: MatusAnim.StandardSmall }`.

---

## 5. Wayland Desktop Shell Gotchas & Guidelines

1. **Zero-Clamping Collapse Freeze**:
   - *Problem*: Applying an overshooting curve to an item collapsing to `height: 0` causes the spline to traverse negative numbers (e.g. `-10px`). QML layout engines clamp negative heights to `0.0`, resulting in a frozen perceived delay at the end of the animation.
   - *Rule*: Never use overshooting curves (`curveFastSpatial`) for collapse transitions. Always use directional curve switching:
     ```qml
     easing.bezierCurve: isExpanding ? MatusMotion.curveFastSpatial : MatusMotion.curveFastEffects
     ```
2. **Wayland Surface Clipping**:
   - *Problem*: Wayland `PanelWindow` surfaces cannot dynamically resize at 120Hz without compositor stutter. If an internal Item bounces with overshoot, its edges clip against the window boundary.
   - *Rule*: Pre-allocate overshoot padding in the `PanelWindow` geometry using `MatusMotion.panelOvershootBuffer` and counter-offset visual coordinates.
