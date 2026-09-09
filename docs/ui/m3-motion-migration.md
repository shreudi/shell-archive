# Material 3 Expressive Motion Architecture & Migration Plan

This document outlines the architectural blueprint and phased roadmap for aligning Matushell with the **Material 3 (M3) Expressive Motion Specification**, following patterns established in the reference shell **Caelestia** (`caelestia-dots/shell`).

---

## 1. Architectural Goals & Design Philosophy

1. **Centralized Motion Governance**: All motion timing, durations, easing splines, and physics multipliers reside in `Core/MatusMotion.qml`. UI components must never hardcode millisecond values or duplicate cubic-bezier arrays.
2. **Declarative Animation Wrappers**: Replace repetitive 4-to-6-line `NumberAnimation` and `ColorAnimation` blocks with declarative wrappers: `MatusAnim` and `MatusColorAnim`.
3. **Strict Spatial vs. Effects Separation**:
   - **Spatial Motion** (position, bounds, scale, border radius) supports physical spring dynamics with overshoot ($y > 1.0$) in Expressive mode.
   - **Effects Motion** (opacity, color crossfades, blur radius) is strictly bounded ($y \le 1.0$) to prevent alpha clipping, saturation inversion, and rendering artifacts.
4. **Global Speed Scalability**: All durations scale dynamically through `MatusMotion.scaledMs()` governed by `MatusConfig.animation.speedScale` (50% to 200%).

---

## 2. Material 3 Motion Token Reference

### 2.1 Duration Token Tiers

M3 defines 16 discrete duration tokens across four scale tiers:

| Token | Base Duration | 50% Speed (Snappy) | 150% Speed (Relaxed) | Intended Usage |
| :--- | :--- | :--- | :--- | :--- |
| `durationShort1` | 50 ms | 25 ms | 75 ms | Hover begins, micro-state indicators |
| `durationShort2` | 100 ms | 50 ms | 150 ms | Icon transitions, button state changes |
| `durationShort3` | 150 ms | 75 ms | 225 ms | Fast effects (opacity fades), chip selection |
| `durationShort4` | 200 ms | 100 ms | 300 ms | Default effects (scrims, tooltips), switch toggle |
| `durationMedium1` | 250 ms | 125 ms | 375 ms | Small container transforms, dropdown collapse |
| `durationMedium2` | 300 ms | 150 ms | 450 ms | Slow effects, context menus, card fades |
| `durationMedium3` | 350 ms | 175 ms | 525 ms | Fast spatial (button scale, card expand, quick popout) |
| `durationMedium4` | 400 ms | 200 ms | 600 ms | Medium container expand, dialog entry |
| `durationLong1` | 450 ms | 225 ms | 675 ms | Extended sheet reveals, list reordering |
| `durationLong2` | 500 ms | 250 ms | 750 ms | Default spatial (slide-in panels, side sheets, modal dialogs) |
| `durationLong3` | 550 ms | 275 ms | 825 ms | Multi-element stagger sequences |
| `durationLong4` | 600 ms | 300 ms | 900 ms | Navigation drawer expand, full-height transitions |
| `durationExtraLong1` | 700 ms | 350 ms | 1050 ms | Slow spatial (compositor fullscreen overlays, wallpaper fades) |
| `durationExtraLong2` | 800 ms | 400 ms | 1200 ms | Lockscreen dismiss, session transition |
| `durationExtraLong3` | 900 ms | 450 ms | 1350 ms | Multi-stage macro choreography |
| `durationExtraLong4` | 1000 ms | 500 ms | 1500 ms | Ambient system boot, complex morphing branding |

---

### 2.2 Easing Curves & Spline Definitions

QtQuick natively evaluates `Easing.BezierSpline` via C++ scenegraph ticks with zero JavaScript overhead. All curves are exposed as 6-element (or 12-element compound) arrays:

#### A. Standard Family (Utilitarian Motion)
- **Standard**: `[0.20, 0.00, 0.00, 1.00, 1.00, 1.00]` — On-screen adjustments where attention remains on content.
- **Standard Decelerate**: `[0.00, 0.00, 0.00, 1.00, 1.00, 1.00]` — Entering screen from off-screen.
- **Standard Accelerate**: `[0.30, 0.00, 1.00, 1.00, 1.00, 1.00]` — Exiting screen to off-screen.

#### B. Emphasized Family (Signature M3 Motion)
- **Emphasized Decelerate**: `[0.05, 0.70, 0.10, 1.00, 1.00, 1.00]` — Primary incoming modals, toasts, cards.
- **Emphasized Accelerate**: `[0.30, 0.00, 0.80, 0.15, 1.00, 1.00]` — Dismissal of prominent components.
- **Emphasized Compound (12-float)**: `[0.05, 0.00, 0.133, 0.06, 0.167, 0.40, 0.208, 0.82, 0.25, 1.00, 1.00, 1.00]` — High-fidelity Android spline.

#### C. Expressive Spring-Approximated Splines
- **Fast Spatial**: `[0.42, 1.67, 0.21, 0.90, 1.00, 1.00]` (~18–20% overshoot for buttons, chips, micro-cards).
- **Default Spatial**: `[0.38, 1.21, 0.22, 1.00, 1.00, 1.00]` (~8–12% overshoot for popouts, Control Center, modals).
- **Slow Spatial**: `[0.39, 1.29, 0.35, 0.98, 1.00, 1.00]` (~10–14% overshoot for drawers and full-screen transitions).
- **Effects (Fast / Default / Slow)**: `[0.34, 0.80, 0.34, 1.00, 1.00, 1.00]` (0.0% overshoot, strictly bounded).

---

## 3. Centralized Controller Primitives

### 3.1 `MatusAnim.qml` (Declarative `NumberAnimation` Wrapper)
```qml
import QtQuick
import qs.Components.Animations

Behavior on width {
    MatusAnim {
        type: MatusAnim.FastSpatial
    }
}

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
- `MatusAnim.StandardSmall`, `Standard`, `StandardLarge`, `StandardExtraLarge`
- `MatusAnim.EmphasizedSmall`, `Emphasized`, `EmphasizedLarge`, `EmphasizedExtraLarge`

### 3.2 `MatusColorAnim.qml` (Declarative `ColorAnimation` Wrapper)
```qml
import QtQuick
import qs.Components.Animations

Behavior on color {
    MatusColorAnim {}
}
```

---

## 4. Phased Migration Plan

### Phase A: Core Architecture & Primitives (COMPLETED)
- [x] Separate volatile runtime state into `Core/MatusState.qml`.
- [x] Create centralized motion singleton `Core/MatusMotion.qml`.
- [x] Create declarative animation wrappers `Components/Animations/MatusAnim.qml` and `MatusColorAnim.qml`.
- [x] Clean up `Core/Theming.qml` motion tokens, delegating all physics and curves to `MatusMotion`.
- [x] Migrate `Core/MatusConfig.qml` to nested `JsonObject` domain hierarchy.

### Phase B: Shared UI Components Migration (FUTURE)
Migrate components in `Components/` to use declarative wrappers:
1. **`Components/Buttons/`**:
   - Replace manual `NumberAnimation` on button radius, scale, and width with `MatusAnim { type: MatusAnim.FastSpatial }`.
   - Replace `ColorAnimation` on hover/active states with `MatusColorAnim {}`.
2. **`Components/Sliders/`**:
   - Migrate knob slide and track height transitions in `MatusSlider.qml` to `MatusAnim`.
3. **`Components/Animations/` Entrance Presets**:
   - Refactor `PopAnim.qml`, `SlideAnim.qml`, `ShapeSettleAnim.qml`, and `FadeAnim.qml` to use `MatusAnim` internally instead of configuring inline `NumberAnimation` blocks.

### Phase C: Status Bar & Popouts Migration (FUTURE)
1. **`Modules/Bar/Popout/`**:
   - Replace inline `NumberAnimation` in `BarPopout.qml` and `BarBackground.qml` with `MatusAnim.DefaultSpatial`.
2. **Control Center & System Monitor**:
   - Migrate device list row expand/collapse and metric card entrance animations to `MatusAnim`.
3. **Notifications**:
   - Migrate toast swipe-to-dismiss and exit animations in `NotificationPopupCard.qml` to use `MatusAnim`.

### Phase D: Drawers & System Surfaces Migration (FUTURE)
1. **`Modules/Drawers/`**:
   - Migrate dock pin/unpin resize transitions and app launcher reveal geometry in `DrawersContent.qml` to `MatusAnim.SlowSpatial`.
2. **Lockscreen & Snip**:
   - Migrate unlock dismiss and screen snip overlay zoom transitions to M3 Emphasized curves.

### Phase E: Deprecate Legacy Aliases (FUTURE)
- Remove backward-compatibility motion aliases (`Theming.motionCurve*`, `Theming.motionDuration*`) in `Core/Theming.qml` once all components resolve directly from `MatusMotion` or declarative wrappers.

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
