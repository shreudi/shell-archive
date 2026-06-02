## Global Animation System

Matushell's animation token system, built on Material Design 3 spring-based motion. All animated transitions use motion tokens defined in `Core/Theming.qml`, configurable by the user via `Modules/Settings/AnimationSettings.qml` and persisted in `Core/MatusConfig.qml`.

### When to read this doc

- Adding a new animated component or transition anywhere in the shell
- Understanding how M3 springs work and which speed/category to use
- Debugging animation speed or feel inconsistencies
- Adding new user-configurable animation settings
- Understanding how panel open/close and detail expansion animations work

---

## Part 1: Token System

Motion tokens computed from user settings — curves, durations, easing, and overshoot.

### 1. Architecture

```
User Settings (MatusConfig.qml)
    animOvershootEnabled: bool (Expressive vs Standard scheme)
    animSpeedScale: int (50-200)
    animOvershootStrength: int (0-200)
         │
         ▼
Token Computation (Theming.qml)
    motionCurve[Speed][Category]          ← scheme-aware curves
    motionDuration[Speed][Category]  ← paired durations (scaled)
    panelOvershootScale/Offset/Buffer ← overshoot amplification
         │
         ▼
Consumers
    MatusPanelAnimation.qml  ──► ControlCenter, Settings, PowerPanel (panel open/close)
    MatusDetailHost.qml      ──► Detail panels (expand/collapse)
    NotificationCard.qml     ──► Notification list cards (container transform)
    Launcher.qml             ──► Bottom drawer (effects curve, not spatial — shape handles bounce)
    MatusTooltip.qml         ──► Tooltips (show/hide)
    Scrims                   ──► Modal overlays (opacity)
```

All motion tokens are computed properties on the `Theming` singleton. They respond immediately to config changes — toggling the scheme or adjusting duration scale takes effect on the next animation.

### 2. Motion curve tokens

M3 uses a **spring-based** motion system. Springs are physics-based curves that feel natural and handle interruptions seamlessly. We approximate springs with cubic bezier curves in QML using `Easing.BezierSpline`.

Full M3 spring specification. See `docs/m3-specs.md` for the raw spec, `docs/design-tokens.md` for the complete token reference.

#### Scheme (product-level toggle)

The motion scheme is set at the product level by `MatusConfig.animOvershootEnabled`. Swapping the scheme changes ALL motion tokens at once.

| Scheme | Setting | Character |
|--------|---------|-----------|
| **Expressive** | `animOvershootEnabled = true` | Spatial springs overshoot and bounce into place |
| **Standard** | `animOvershootEnabled = false` | Spatial springs ease into place, no overshoot |

Effects springs are identical in both schemes — the scheme only affects spatial springs.

#### Speed (component scale)

| Speed | Component scale | Examples |
|-------|----------------|----------|
| **Fast** | Small components | Switches, buttons, cards, tooltips, popups, detail sections |
| **Default** | Partial-screen coverage | Panels, bottom sheets, modals, expanded nav rail |
| **Slow** | Full-screen | Full-screen transitions |

#### Category (property type)

| Category | Animates | Overshoots? | When to use |
|----------|----------|-------------|-------------|
| **Spatial** | Position, rotation, size, rounded corners | Yes (Expressive), No (Standard) | Elements that move, expand, or change shape |
| **Effects** | Color, opacity | Never | Fades, scrim opacity, color changes |

#### Motion curve tokens

Auto-switch between Expressive and Standard based on `animOvershootEnabled`:

**Spatial** (overshoots in Expressive, clean in Standard):

| Token | Expressive curve | Standard curve | Paired duration |
|-------|-----------------|----------------|-----------------|
| `motionCurveFastSpatial` | `[0.42, 1.67, 0.21, 0.9, 1, 1]` | `[0.27, 1.06, 0.18, 1, 1, 1]` | 350ms |
| `motionCurveDefaultSpatial` | `[0.38, 1.21, 0.22, 1, 1, 1]` | `[0.27, 1.06, 0.18, 1, 1, 1]` | 500ms |
| `motionCurveSlowSpatial` | `[0.39, 1.29, 0.35, 0.98, 1, 1]` | `[0.27, 1.06, 0.18, 1, 1, 1]` | 650/750ms |

**Effects** (identical in both schemes):

| Token | Curve | Paired duration |
|-------|-------|-----------------|
| `motionCurveFastEffects` | `[0.31, 0.94, 0.34, 1, 1, 1]` | 150ms |
| `motionCurveDefaultEffects` | `[0.34, 0.80, 0.34, 1, 1, 1]` | 200ms |
| `motionCurveSlowEffects` | `[0.34, 0.88, 0.34, 1, 1, 1]` | 300ms |

#### Motion duration tokens

Paired durations from M3 spec, scaled by `MatusConfig.animSpeedScale`:

| Token | Base value | Maps to |
|-------|-----------|---------|
| `motionDurationFastSpatial` | 350ms | `plainDurationMedium3` |
| `motionDurationDefaultSpatial` | 500ms | `plainDurationLong2` |
| `motionDurationSlowSpatial` | 650ms (Expressive) / 750ms (Standard) | scheme-dependent |
| `motionDurationFastEffects` | 150ms | `plainDurationShort3` |
| `motionDurationDefaultEffects` | 200ms | `plainDurationShort4` |
| `motionDurationSlowEffects` | 300ms | `plainDurationMedium2` |

**Bidirectional:** Springs apply the same curve and duration in both directions (expand/collapse, open/close, show/hide). No direction tracking needed.

**When to use which:** Use **Spatial** springs for elements that move or change size (panel slide-in, card expand, tooltip offset). Use **Effects** springs for property animations where overshooting would look wrong (opacity, color). Pick the speed based on the scale of what's animated: **Fast** for small UI, **Default** for partial-screen panels, **Slow** for full-screen.

**Shell UI convention:** All Quickshell panels and components (Control Center, Settings, tooltips, notifications) use `motionCurveFast*` tokens. These are small overlays that should feel snappy and responsive. The `motionCurveDefault*` and `motionCurveSlow*` tokens are reserved for compositor-level transitions (workspace switch, full-screen animations) configured in Hyprland.

### 3. Plain duration tokens

All durations are in milliseconds and scaled by `MatusConfig.animSpeedScale` (50–200%, default 100%).

Full M3 duration token catalog (4 tiers, 16 tokens). See `docs/m3-specs.md` for raw M3 spec, `docs/design-tokens.md` for complete token reference.

#### Short tier (small utility transitions)

| Property | Base value | M3 Token | Usage |
|---|---|---|---|
| `plainDurationShort1` | 50ms | md.sys.motion.duration.short1 | Minimal utility transitions |
| `plainDurationShort2` | 100ms | md.sys.motion.duration.short2 | Quick toggles |
| `plainDurationShort3` | 150ms | md.sys.motion.duration.short3 | Micro-interactions (toggle switches, hover states, tooltips) |
| `plainDurationShort4` | 200ms | md.sys.motion.duration.short4 | Slightly longer micro-interactions |

#### Medium tier (medium-area transitions)

| Property | Base value | M3 Token | Usage |
|---|---|---|---|
| `plainDurationMedium1` | 250ms | md.sys.motion.duration.medium1 | General-purpose transitions |
| `plainDurationMedium2` | 300ms | md.sys.motion.duration.medium2 | Standard transitions |
| `plainDurationMedium3` | 350ms | md.sys.motion.duration.medium3 | Longer color fades |
| `plainDurationMedium4` | 400ms | md.sys.motion.duration.medium4 | Extended medium transitions |

#### Long tier (large expressive transitions)

| Property | Base value | M3 Token | Usage |
|---|---|---|---|
| `plainDurationLong1` | 450ms | md.sys.motion.duration.long1 | Large transitions |
| `plainDurationLong2` | 500ms | md.sys.motion.duration.long2 | Expressive transitions |
| `plainDurationLong3` | 550ms | md.sys.motion.duration.long3 | Extended expressive |
| `plainDurationLong4` | 600ms | md.sys.motion.duration.long4 | Maximum standard duration |

#### Extra Long tier (ambient, non-user-driven)

| Property | Base value | Usage |
|---|---|---|
| `plainDurationExtraLong1` | 700ms | Hyprland ambient transitions |
| `plainDurationExtraLong2` | 800ms | Extended ambient |
| `plainDurationExtraLong3` | 900ms | Long ambient |
| `plainDurationExtraLong4` | 1000ms | Maximum ambient duration |

**How the scale factor works:**
- `animSpeedScale = 50` → all durations halved (faster)
- `animSpeedScale = 100` → default durations
- `animSpeedScale = 200` → all durations doubled (slower)

### 4. Plain easing tokens

M2-era easing curves for non-spring cases (path animations, specific motion patterns). See `docs/m3-specs.md` for the raw specification.

#### Standard family

| Token | Control points | M3 Name | Usage |
|-------|---------------|---------|-------|
| `plainEasingStandard` | `[0.2, 0, 0, 1, 1, 1]` | Standard | Begin and end on screen |
| `plainEasingStandardDecel` | `[0, 0, 0, 1, 1, 1]` | Standard decelerate | Enter screen |
| `plainEasingStandardAccel` | `[0.3, 0, 1, 1, 1, 1]` | Standard accelerate | Exit screen |

#### Emphasized family

| Token | Control points | M3 Name | Usage |
|-------|---------------|---------|-------|
| `plainEasingEmphasized` | `[0.2, 0.6, 0, 1, 1, 1]` | Emphasized | Begin and end on screen |
| `plainEasingEmphasizedDecel` | `[0.05, 0.7, 0.1, 1, 1, 1]` | Emphasized decelerate | Enter screen |
| `plainEasingEmphasizedAccel` | `[0.3, 0, 0.8, 0.15, 1, 1]` | Emphasized accelerate | Exit screen |

### 5. Overshoot tokens

**Defined in:** `Core/Theming.qml`

Computed from `MatusConfig.animOvershootStrength` (0–200%, default 100%). These tokens scale the overshoot amplification and the buffer needed to prevent clipping.

| Token | Base value (100%) | Formula | Usage |
|---|---|---|---|
| `panelOvershootScale` | 0.88 | `0.88 * (strength / 100)` | Scale amplification multiplier in `MatusPanelAnimation` |
| `panelOvershootOffset` | 44 | `44 * (strength / 100)` | Y-offset amplification multiplier in `MatusPanelAnimation` |
| `panelOvershootBuffer` | 33px | `round(33 * strength / 100)` | Transparent buffer width for PanelWindow surfaces with `Item.TopRight` transform origin |

At 0% strength, all amplification is zero — the panel arrives smoothly with no visible bounce. At 200%, the bounce is twice as dramatic. The buffer scales proportionally to prevent clipping at higher strengths.

---

## Part 2: Implementation Patterns

How the token system is applied in real components — panel animations, detail expansion, scrims, and popups.

### 6. MatusPanelAnimation — Panel open/close

**File:** `Components/MatusPanelAnimation.qml`

Drives the open/close transition for panel-level windows (Control Center, Settings). Provides three computed visual properties from a single animated `_openProgress` value (0 → 1).

**Motion curve:** `motionCurveDefaultSpatial` (smoother curve than fast, less aggressive overshoot — better for larger panels)
**Duration:** `plainDurationMedium1` (250ms — fast for snappy feel)

Bidirectional — same motion curve and duration for both open and close.

**Properties:**

| Property | Range (overshoot ON) | Range (overshoot OFF) |
|---|---|---|
| `panelOpacity` | 0 → 1.0 (clamped) | 0 → 1.0 (clamped) |
| `panelScale` | 0.92 → 1.0+ (with bounce) | 0.94 → 1.0 (smooth) |
| `panelOffsetY` | 20px → 0px− (with settle) | 12px → 0px (smooth) |

**Overshoot ON — amplified spatial mode:**
```
_overshoot = max(0, _openProgress - 1.0)
panelScale = 0.92 + 0.08 * min(1, progress) + _overshoot * Theming.panelOvershootScale
panelOffsetY = 20 * max(0, 1 - progress) - _overshoot * Theming.panelOvershootOffset
```
Larger animation range (8% scale, 20px offset) with overshoot amplification. The amplification multipliers (`panelOvershootScale` = 0.88×strength, `panelOvershootOffset` = 44×strength) are computed from `MatusConfig.animOvershootStrength` (0–200%, default 100%). At 100% strength, the M3 bezier's natural overshoot (~7-10% on progress) is amplified to produce a visible "arrive and settle" bounce. At 0%, no amplification — effectively a smooth arrival with no visible bounce.

**Overshoot OFF — subtle slide mode:**
```
panelScale = 0.94 + 0.06 * progress
panelOffsetY = 12 * (1 - progress)
```
Smaller animation range (6% scale, 12px offset) with no overshoot amplification. The standard spatial spring eases into place without bounce. The result is a subtle scale+fade that feels like a gentle appearance rather than a spatial slide.

**Close behavior:** In both modes, progress goes 1 → 0 with no overshoot amplification (since `_overshoot = max(0, progress - 1)` stays 0). Close is always a clean reverse.

**Usage in consumers:**
```qml
MatusPanelAnimation {
    id: panelAnim
    isOpen: root.isOpen
    onCloseFinished: someWindow.visible = false
}

// Apply to visual content — works for both overshoot modes:
Rectangle {
    opacity: panelAnim.panelOpacity
    scale: panelAnim.panelScale
    transformOrigin: Item.TopRight  // or Item.Center for centered panels
    y: panelAnim.panelOffsetY
}
```

**Overshoot buffer (overshoot ON only):** When overshoot is enabled with `transformOrigin: Item.TopRight`, the content rect extends left past its normal bounds during the bounce. Consumers must add a conditional transparent buffer: widen the PanelWindow surface by `_overshootBuffer` (computed as `Theming.panelOvershootBuffer`, scaled by strength), position the content rect so its right edge (transform origin side) aligns with the surface edge (`contentRect.x: _overshootBuffer`), and reduce `WlrLayershell.margins.left` by the buffer amount so the visible content stays at the same screen position. When overshoot is off, `_overshootBuffer` is 0 and no buffer is needed. See `docs/panel-height-animation.md` section 1 for the full pattern.

### 7. MatusDetailHost — Detail expansion

**File:** `Components/MatusDetailHost.qml`

Animates height between 0 and `detailHeight` for expandable detail sections.

**Motion curve (expand):** `motionCurveFastSpatial` — bounces upward (overshoot past target height)
**Motion curve (collapse):** `motionCurveFastEffects` — smooth exit, no overshoot below 0

**Duration (expand):** `motionDurationFastSpatial` (350ms)
**Duration (collapse):** `plainDurationShort4` (200ms) — faster than expand for snappy dismissal

**Why different curves:** When collapsing, a spatial spring would push height below 0 (clamped by QML). The overshoot phase is invisible but the settle phase still runs, making the animation feel like it finishes early then has a dead pause. Effects curves don't overshoot, so collapse reaches 0 cleanly. This also prevents "double bounce" when switching sections — only the expanding section bounces, the collapsing one exits smoothly.

**Direction tracking:** A `_expanding` property captures direction in `on_IsActiveChanged` before the height binding re-evaluates. This is read inside the `Behavior on height` to select the correct easing curve.

### 8. NotificationCard — Container Transform

**File:** `Modules/Notifications/NotificationCard.qml`

M3 Container Transform — the recommended animation for cards expanding into detail views.

**Motion curve (expand):** `motionCurveFastSpatial` — bounces upward
**Motion curve (collapse):** `motionCurveFastEffects` — smooth exit, no overshoot below 0

**Duration (expand):** `motionDurationFastSpatial` (350ms)
**Duration (collapse):** `plainDurationShort4` (200ms)

Same spatial/effects split as MatusDetailHost for the same reason — collapse must not overshoot below 0.

### 9. Scrims — Modal overlay opacity *(currently unused)*

**Previously used by:** `Settings.qml`, `WifiPasswordPopup.qml`, `ConfirmActionPopup.qml`

> **Note:** All panel scrims have been temporarily removed during the bar overhaul. This section is retained as a pattern reference for future re-introduction.

Animates scrim (background overlay) opacity for modal dialogs.

**Motion curve:** `motionCurveFastEffects` (opacity = effects category, fast for snappy overlays)
**Duration:** `motionDurationFastEffects` (150ms)

Effects curves never overshoot, so the opacity smoothly fades between 0 and the target value. Same curve bidirectionally — no direction tracking needed.

### 10. Small modal panels and tooltips

Small overlay panels use a fast, smooth spatial motion curve with a short duration for a snappy, non-jerky arrival.

**Used by:** `ConfirmActionPopup.qml`, `WifiPasswordPopup.qml`, `NotificationPopup.qml`

**Curve:** `motionCurveFastSpatial`
**Duration:** `plainDurationShort4` (200ms)

These panels are small overlays, so the fast motion curve keeps them expressive without feeling sluggish.

### 10b. Launcher — effects curve exception

**File:** `Modules/Launcher/Launcher.qml`

The Launcher uses `motionCurveFastEffects` + `plainDurationMedium1` (250ms, matching `MatusPanelAnimation`'s duration). The effects curve (no overshoot) is intentional: the content already has a bouncy visual effect from the repopulate animation (`foundEntries` is reset then repopulated on open, causing the results list to animate in with a spring height transition). Using a spatial curve with overshoot on top of this would create a bouncy slide-in competing with the bouncy content appearance — too much spring in one interaction. Effects curves give a clean slide-in that lets the content's own bounce be the expressive element.

---

## Part 3: Guidelines

Rules for choosing tokens, handling expand/collapse, and exposing settings to users.

### 11. Choosing the right token

**Pick the curve by scale and property type:**

| Component scale | Spatial (movement, size) | Effects (opacity, color) |
|----------------|------------------------|-------------------------|
| Small UI (buttons, cards, tooltips) | `motionCurveFastSpatial` | `motionCurveFastEffects` |
| Partial-screen (panels, modals) | `motionCurveDefaultSpatial` | `motionCurveDefaultEffects` |
| Full-screen | `motionCurveSlowSpatial` | `motionCurveSlowEffects` |

**Always pair the curve with its duration token.** Each `motionCurve*` has a corresponding `motionDuration*` — use them together.

**Bidirectional by default.** The same motion curve applies in both directions (expand/collapse, open/close, show/hide). No direction tracking needed unless you are dealing with height animations in lists (see section 12).

**Single animation source.** Only one property should have a `Behavior`. Everything else follows via bindings. See `docs/panel-height-animation.md` section 2.

**Flickable bounds.** All Flickables use the default `DragAndOvershootBounds` for consistent scroll bounce. Do not set `boundsBehavior: Flickable.StopAtBounds`.

### 12. Expand/collapse rule

When an item expands and collapses inside a Column or list (detail sections, cards), always use **spatial** for expand but **effects** for collapse:

- **Expand:** `motionCurveFastSpatial` + `motionDurationFastSpatial` (350ms) — bounces upward
- **Collapse:** `motionCurveFastEffects` + `plainDurationShort4` (200ms) — clean exit, no overshoot below 0

The collapse duration is shorter than expand for snappy dismissal. The effects curve on collapse prevents visual artifacts from height being clamped at 0 and eliminates double-bounce when switching sections.

This is the one case where bidirectional motion does not apply — direction tracking is required. Use a boolean property to capture direction before the height binding re-evaluates, then select the correct easing curve inside the `Behavior on height`.

### 13. Small-range UI motion (switches, sliders, compact controls)

Small-range UI (toggles, sliders, pills, knobs) often has only ~10–24px of travel. The native M3 overshoot in the bezier curve can become too subtle to see at that scale, so **controlled amplification is allowed** as long as the motion still follows the token curves.

Guidelines:
- **Keep tokens as the source** — always drive timing from motion duration tokens and easing from motion curve tokens.
- **Amplify position, not size** — for switch thumbs and sliders, prefer a small positional overshoot instead of scaling the control.
- **Clamp within bounds** — if you amplify the overshoot, clamp the final position inside the visual bounds (or add a tiny internal inset) so it never appears to enter from outside the control.
- **Tie to user strength** — scale any amplification by `MatusConfig.animOvershootStrength` so the user's overshoot slider still governs the feel.

### 14. User configuration

**File:** `Modules/Settings/AnimationSettings.qml`

| Setting | Type | Default | Effect |
|---|---|---|---|
| Expressive motion | Toggle | ON | Switches between M3 Expressive scheme (bouncy spatial motion curves) and Standard scheme (clean curves, no overshoot). Affects all `motionCurve*Spatial` tokens. |
| Duration scale | Slider 50–200% | 100% | Scales all animated durations. Lower = faster, higher = slower. |
| Overshoot strength | Slider 0–200% | 100% | Controls how bouncy the Expressive motion feels. Only visible when Expressive motion is ON. Scales the amplification multipliers and the overshoot buffer proportionally. |

**Persisted in:** `Core/MatusConfig.qml` → `~/.config/Matushell/settings.json`
