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

### Phase 2: Bar & Widgets (`Modules/Bar/`) — DONE
- [x] **`MaterialWorkspaces.qml` & `Workspaces.qml`**:
  - **CRITICAL M3 UPDATE**: Active workspace indicator pill (width & X) migrated to `MatusAnim.Emphasized` (400ms M3 Emphasized spline) — no spring jitter on narrow bar tracks. **DEVIATION**: the pill's x/width are driven by the dual-speed trailing index pair, so only the *follow* (settling) leg is `Emphasized`; the *lead* (racing) leg is `FastEffects` (150ms) to preserve the stretch-across-gap-then-contract choreography while both curves stay non-overshooting (the original plan text predated the dual-speed rework — converting both legs to `Emphasized` would collapse the stretch effect entirely).
  - Gnome-style active dot width expansion (`Workspaces.qml`) → `MatusAnim { type: MatusAnim.Emphasized }` (same active-indicator rule).
  - Follow-up sweep: hover-pill tint fade → `FastEffects`, workspace shape scale morph → `FastSpatial`.
- [x] **`Clock.qml` & `SystemTray.qml`**:
  - SystemTray expansion (items row width, whole-pill `implicitWidth`, `currentLeftMargin`, `arrowContainerWidth`) → `MatusAnim { type: MatusAnim.StandardSmall }`. This also fixes the gotchas §3.2 collapse freeze: the old `FastSpatial` overshoot dips below zero width on collapse and QML clamps it (dead pause at the end of collapse). Items row opacity & arrow rotation → `FastEffects`; arrow hover recolor → `MatusColorAnim FastEffects`.
  - **DEVIATION**: `Clock.qml` has no expansion animation — its only raw block (pixel-form springy hover lift) is a hover micro-interaction and stays `FastSpatial` (as a wrapper), matching the M3 token table (Fast = buttons/tooltips), not `StandardSmall`.
- [x] **`BarPopout.qml` & Control Center**:
  - Curtain reveal **retained** on `DefaultSpatial` as specified. The three raw blocks in `BarPopout.qml` (popupWidth/popupHeight morphs, `contentSpatialProgress` curtain) are deliberate keeps: they pair the `contentDuration` public state with the `onRunningChanged → finishSlide()` teardown lifecycle, and popupWidth/Height use a deliberate mixed pairing (`durationDefaultSpatial` + `curveSlowSpatial`) — same keep category as `MatusCenteredModal` in Phase 1.
  - **DEVIATION**: "overlay tab switches → `Emphasized`" lands on the Dashboard view crossfade (`DashboardContent.qml` `ViewFade` → `MatusAnim { type: MatusAnim.Emphasized }`) — the Dashboard nav rail is the only tab UI hosted in a bar overlay; CC has no tabs (its detail expand/collapse already rides `MatusDetailHost`, migrated in Phase 1). Watch for a mid-crossfade opacity dip (both views share the slot; 400ms makes it more visible than the old 150ms fade) — revert `ViewFade` to `FastEffects` if it reads poorly.
  - Notification panel live/history tab-stack push/pop `Transition`s stay raw: directional enter/exit choreography with `SlideAnim` presets + mixed token pairings (`durationFastSpatial` + `curveFastEffects`/`curveStandardAccel`) that no single wrapper type expresses.
- [x] **Follow-up sweep beyond the original spec** (raw blocks in `Modules/Bar/` mapped to wrappers): `AudioVisualiser` silent dim → `SlowEffects`; `Weather` icon pill scale/rotation → `SlowEffects`; `SystemMonitor` widget sweep + ring fills → `FastSpatial`; state-layer/hover recolors in `ControlCenterToggle`, `PowerProfileToggle`, `MatusBarPillWidget` → `MatusBarColorAnimation` (the bar's local FastEffects preset); `DashboardNav` highlight/icon + `DashboardCalendarDay` colors → `FastEffects`; `DashboardProfile` avatar fades → `FastEffects`; CC `ConnectionStateBar` → `DefaultEffects`, `ControlRow`/`SliderRow` chevrons → `FastEffects`, `DeviceListHeader`/`DeviceListRow` → `FastEffects`, detail off-state cookies → `SlowEffects`; `SystemTrayItemWidget` → `FastEffects`, `SystemTrayItemMenu` slide `Transition` → `DefaultSpatial` (exact pairing, unlike the notification tab-stack keeps); `MediaShapeButton`/`PlayPauseButton` colors → `FastEffects`; `LyricsView` text recolor → `SlowEffects`, its scale/`effectScale` pair stays raw (deliberate mixed pairing, must stay in lockstep); `LiquidShape`/`RamDiskCard`/`TempCard`/`UsagesCard` colors → `FastEffects`; `NotificationPanelCard` expand chevron → `FastEffects` and its height Behavior → directional `type:` binding (`FastSpatial` open / `FastEffects` close, the gotchas §3.2 rule through the wrapper); `Notifications` toast reflow (`displaced` y) → `MatusAnim.Standard` (utilitarian list shift, §1 Standard family); `PowerMenu` cell colors + hint fade → `FastEffects`.
  - Final deliberate keeps in `Modules/Bar/`: `BarPopout` curtain trio (lifecycle API), `DashboardProfile` face morph splash, `NotificationPanel` tab-stack `Transition`s, `NotificationPanelCard`/`NotificationPopupCard` imperative swipe-dismiss/snap-back choreography, `WaveBatteryGauge`/`LiquidShape` splash anims, `MediaShapeButton` (caller-controlled `scaleDuration` public API), `PlayPauseButton` rotation reveal, `LyricsView` scale/effectScale sync pair. `BarContent` reveal was later migrated off the old mixed pairing to `MatusAnim { type: MatusAnim.SlowEffects }` (user-tuned; replaces the boot-reveal `durationFastSpatial` + `curveDefaultEffects` pair — the drawer reveal adopts the same token, see Phase 3). Remaining raw blocks in `Modules/` outside Bar were Phase 3 scope.



---

### Phase 3: Drawers & System Surfaces (`Modules/Drawers/`, `Modules/Hub/`, `Modules/Lockscreen/`, `Modules/Osd/`) — DONE
- [x] **`DrawersContent.qml` & `DrawerBackground.qml`**:
  - **MATCH BAR REVEAL**: both files' reveal-progress Behaviors migrated to `MatusAnim { type: MatusAnim.SlowEffects }` (identical in both and in `BarContent`, per §5.3 lockstep) so bar and drawer reveals share one 300ms curve — the launcher no longer keeps its private `DefaultSpatial` bounce on open (supersedes the original "retain DefaultSpatial" bullet; `motion-and-shapes` §5.1 updated to match).
  - Curtain geometry (`drawerContent` height / `drawerViewport` width + the background's mirrored pair) → single unconditional `MatusAnim` tokens: height pair `DefaultSpatial` (springs in the Expressive scheme — intentional), width pair `SlowEffects` (never overshoots). An earlier revision added directional spring-suppression `type:` guards here; they were removed as overcomplication once the shape-pinned retract (motion-and-shapes §5.7) fixed the clip-slicing root cause (see §5.4 there).
  - **DEVIATION**: "search filtering list reordering and view mode toggles → Emphasized" had no migration target — launcher view toggles already ride the `PopAnim`/`SlideAnim` entrance presets and the launcher has no add/displaced list transitions; only hover recolors existed (migrated in the sweep below).
  - **FOLLOW-UP FIX (post-migration)**: standalone launcher close (dock absent/inactive) previously froze `targetHeight` via the `closingLauncher` retention flag, so the hide rode only the background's flat clip retract — the launcher's rounded top was instantly flat-cut, unlike the dock-enabled close which morphs the real height. Retention removed (motion-and-shapes §5.7 rewritten): both closes now morph `targetHeight` down identically. The same flat-cut artifact on dock smart-hide and waterdrop bar hide/reveal was fixed by making the background shapes track their retract clips (`DrawerBackground.drawerShapes`, `BarBackground.waterdropBarContent`) so the rounding always rides the visible edge.
- [x] **`HubPages.qml` & `HubStackPage.qml`**:
  - Top-level tab switch crossfade: the enter leg (opacity + directional vertical slide) → `MatusAnim.Emphasized`; the exit fade-out leg stays `MatusAnim.FastEffects` (exits remain in the effects family).
  - Sub-page StackView push/pop `Transition`s → `MatusAnim.Emphasized` on all four legs (the Emphasized spline is non-overshooting, preserving the "sliding page must not overshoot" guarantee the old effects-curve pairing enforced; also unifies popEnter's old mixed 350/500ms pairing).
  - **DEVIATION**: navigation tab highlight colors → `MatusColorAnim { type: MatusAnim.FastEffects }` (MatusColorAnim is effects-only — color never overshoots; matches the Phase 2 `DashboardNav` highlight call), and the press/active pill radius morphs stay `MatusAnim.FastSpatial` (the MatusButton radius-morph pattern `HubTabButton` intentionally mirrors).
- [x] **`Osd.qml`**:
  - Both OSD show/hide `showProgress` Behaviors (progress + text OSD) → `MatusAnim { type: MatusAnim.StandardSmall }` (same 200ms duration as the old pairing, gains the standard spline).
  - **DEVIATION**: `LockscreenSurface.qml` has no volume/brightness bars — the bullet lands entirely on the OSD. The lockscreen intro/unlock sequences are one-shot choreography (Pause-sequenced, multi-target, surface-destroy lifecycle) and stay raw, same keep category as `MatusRipple`.
- [x] **Follow-up sweep beyond the original spec** (remaining raw blocks in scope mapped to wrappers): `DrawersContent` dock/launcher crossfades → FastEffects; `DrawerBackground` + `DockPreviewBackground` fades → token wrappers per family; `DockContent` hover/active-dot recolors → FastEffects, icon hover scale → DefaultSpatial; `DockPreview` card fade → SlowEffects, blob width/height morphs → FastSpatial/DefaultEffects, hover recolor → FastEffects (this also fixed three `WallpaperPicker` blocks and one `DockPreview`-style block that set `bezierCurve` without `easing.type: Easing.BezierSpline` — the curve was silently ignored and the easing ran linear); launcher hover recolors (`LauncherContent` search field, `AppView`/`CalculatorView`/`ClipboardView`/`EmojiView` rows) → `MatusColorAnim.FastEffects` (the old 100/150ms linear fades were non-token); Hub `StyleHome` preview fades/scales → FastEffects/DefaultEffects/FastSpatial, `ThemeSettings` row recolors ×7 → FastEffects, `BarWidgetPicker` chip colors → FastEffects + drag-reorder x/y → StandardSmall, `AvailableWidgetFlow` pill color → FastEffects, `UserAccountView` avatar fades → FastEffects, `WallpaperPicker` grid add/remove → FastEffects and displaced reflow → Standard (the §1 utilitarian list-shift family, matching the Phase 2 notifications displaced call), thumb hover scale/brightness + swatch hover → FastEffects; lockscreen `LockscreenSurface` hold-hint fade → FastEffects, `LockPasswordField` dot/label fades + border colors → DefaultEffects (exact 200ms match), `LockPowerButton` icon/border recolors → DefaultEffects.
  - Final deliberate keeps in Phase 3 scope: `LockToast` (directional `InCubic`/`InBack` error-toast choreography — no wrapper equivalent), `LockPasswordField` error shake + authentication border pulse (imperative multi-step / infinite cycle physics), `LockPowerButton` hold-to-confirm fill (the hardcoded 800ms IS the hold interaction timing, not decoration), `LockscreenSurface` intro/unlock sequences (surface-destroy lifecycle), launcher `PopAnim`/`SlideAnim` view-toggle entrances (already preset-based).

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
