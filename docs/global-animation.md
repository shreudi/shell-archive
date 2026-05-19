## Global Animation System

Matushell's animation token system, built on Material Design 3 motion principles. All animated transitions across the shell use tokens defined in `Core/Theming.qml`, configurable by the user via `Modules/Settings/AnimationSettings.qml` and persisted in `Core/MatusConfig.qml`.

### When to read this doc

- Adding a new animated component or transition anywhere in the shell
- Understanding why overshoot feels different from standard curves
- Debugging animation speed or feel inconsistencies
- Adding new user-configurable animation settings
- Understanding how panel open/close and detail expansion animations work

---

### 1. Architecture

```
User Settings (MatusConfig.qml)
    animOvershootEnabled: bool
    animSpeedScale: int (50-200)
    animOvershootStrength: int (0-200)
         │
         ▼
Token Computation (Theming.qml)
    animDurationPanel, animDurationDetail
    panelOpenEasing, panelCloseEasing
    panelOvershootScale, panelOvershootOffset, panelOvershootBuffer
         │
         ▼
Consumers
    MatusPanelAnimation.qml  ──► ControlCenter, Settings (panel open/close)
    MatusDetailHost.qml      ──► Detail panels (expand/collapse)
```

All animation tokens are computed properties on the `Theming` singleton. They respond immediately to config changes — toggling overshoot or adjusting duration scale takes effect on the next animation.

---

### 2. Easing curves

Defined as cubic bezier spline control points in `Theming.qml`. Used with `Easing.BezierSpline` type.

Full M3 easing token catalog. See `docs/m3-specs.md` for the raw M3 specification, and `docs/design-tokens.md` for the complete token reference.

#### Emphasized family

| Property | Control points | M3 Name | Character |
|---|---|---|---|
| `easingEmphasized` | `[0.2, 0.6, 0, 1, 1, 1]` | Emphasized | Begin and end on screen |
| `animEasingEmphasizedDecel` | `[0.05, 0.7, 0.1, 1, 1, 1]` | Emphasized decelerate | Slow start, smooth deceleration. Enter screen. |
| `animEasingEmphasizedAccel` | `[0.3, 0, 0.8, 0.15, 1, 1]` | Emphasized accelerate | Quick start, gradual end. Exit screen. |

#### Standard family

| Property | Control points | M3 Name | Character |
|---|---|---|---|
| `animEasingStandard` | `[0.2, 0, 0, 1, 1, 1]` | Standard | Smooth, no overshoot. Classic fast-out slow-in. |
| `easingStandardDecel` | `[0, 0, 0, 1, 1, 1]` | Standard decelerate | Enter screen. |
| `easingStandardAccel` | `[0.3, 0, 1, 1, 1, 1]` | Standard accelerate | Exit screen. |

#### Expressive Spatial (bouncy)

| Property | Control points | M3 Name | Character |
|---|---|---|---|
| `animEasingExpressiveFastSpatial` | `[0.42, 1.67, 0.21, 0.9, 1, 1]` | Expressive Fast Spatial | Most overshoot. Used for closing. |
| `animEasingExpressiveDefaultSpatial` | `[0.38, 1.21, 0.22, 1, 1, 1]` | Expressive Default Spatial | M3 spatial with overshoot. Arrives early (~70%), overshoots, settles. |
| `easingExpressiveSlowSpatial` | `[0.39, 1.29, 0.35, 0.98, 1, 1]` | Expressive Slow Spatial | Slow spatial with moderate overshoot. |

#### Expressive Effects

| Property | Control points | M3 Name | Character |
|---|---|---|---|
| `easingExpressiveFastEffects` | `[0.31, 0.94, 0.34, 1, 1, 1]` | Expressive Fast Effects | Fast effects transitions |
| `easingExpressiveDefaultEffects` | `[0.34, 0.80, 0.34, 1, 1, 1]` | Expressive Default Effects | Standard effects |
| `easingExpressiveSlowEffects` | `[0.34, 0.88, 0.34, 1, 1, 1]` | Expressive Slow Effects | Slow effects |

#### Standard Spatial (no bounce)

| Property | Control points | M3 Name | Character |
|---|---|---|---|
| `easingStandardFastSpatial` | `[0.27, 1.06, 0.18, 1, 1, 1]` | Standard Fast Spatial | Clean, no overshoot |
| `easingStandardDefaultSpatial` | `[0.27, 1.06, 0.18, 1, 1, 1]` | Standard Default Spatial | Clean, no overshoot |
| `easingStandardSlowSpatial` | `[0.27, 1.06, 0.18, 1, 1, 1]` | Standard Slow Spatial | Clean, no overshoot |

Note: Standard Spatial curves share the same bezier; they differ by duration (350/500/750ms per M3 spec).

**Computed easing tokens** (respond to `animOvershootEnabled`):

| Property | Overshoot ON (Expressive) | Overshoot OFF (Standard) | Why |
|---|---|---|---|
| `panelOpenEasing` | `expressiveDefaultSpatial` | `emphasizedDecel` | Overshoot uses a spatial curve that arrives early and bounces. Non-overshoot uses a slow-start curve that masks the small Y offset by moving quickly at the end. |
| `panelCloseEasing` | `expressiveFastSpatial` | `emphasizedAccel` | Both modes use a quick-start curve for closing. |

---

### 3. Duration tokens

All durations are in milliseconds and scaled by `MatusConfig.animSpeedScale` (50–200%, default 100%).

Full M3 duration token catalog (4 tiers, 16 tokens). See `docs/m3-specs.md` for raw M3 spec, `docs/design-tokens.md` for complete token reference.

#### Short tier (small utility transitions)

| Property | Base value | M3 Token | Usage |
|---|---|---|---|
| `durationShort1` | 50ms | md.sys.motion.duration.short1 | Minimal utility transitions |
| `durationShort2` | 100ms | md.sys.motion.duration.short2 | Quick toggles |
| `durationShort3` | 150ms | md.sys.motion.duration.short3 | Micro-interactions (toggle switches, hover states, tooltips) |
| `durationShort4` | 200ms | md.sys.motion.duration.short4 | Slightly longer micro-interactions |

#### Medium tier (medium-area transitions)

| Property | Base value | M3 Token | Usage |
|---|---|---|---|
| `durationMedium1` | 250ms | md.sys.motion.duration.medium1 | General-purpose transitions |
| `durationMedium2` | 300ms | md.sys.motion.duration.medium2 | Standard transitions |
| `durationMedium3` | 350ms | md.sys.motion.duration.medium3 | Longer color fades |
| `durationMedium4` | 400ms | md.sys.motion.duration.medium4 | Extended medium transitions |

#### Long tier (large expressive transitions, pair with Emphasized easing)

| Property | Base value | M3 Token | Usage |
|---|---|---|---|
| `durationLong1` | 450ms | md.sys.motion.duration.long1 | Large transitions |
| `durationLong2` | 500ms | md.sys.motion.duration.long2 | Expressive transitions |
| `durationLong3` | 550ms | md.sys.motion.duration.long3 | Extended expressive |
| `durationLong4` | 600ms | md.sys.motion.duration.long4 | Maximum standard duration |

#### Extra Long tier (ambient transitions, not user-input-driven)

| Property | Base value | Usage |
|---|---|---|
| `durationExtraLong1` | 700ms | Hyprland ambient transitions |
| `durationExtraLong2` | 800ms | Extended ambient |
| `durationExtraLong3` | 900ms | Long ambient |
| `durationExtraLong4` | 1000ms | Maximum ambient duration |

**Mode-aware durations** (base changes with overshoot setting, also scaled by `animSpeedScale`):

| Property | Overshoot ON (100%) | Overshoot OFF (100%) | Why different |
|---|---|---|---|
| `animDurationPanel` | 180ms | 130ms | Overshoot curves arrive early (~70% of duration) and spend the rest on settle, so a longer base still feels fast. Emphasized decel curves use the full duration for movement but feel fast due to the slow start, so a shorter base matches the perceived speed. |
| `animDurationDetail` | 165ms | 130ms | Same principle at a smaller scale for detail panel expand/collapse. |

**Legacy token mapping** (backward compatible aliases during migration):

| Old Token | Maps To |
|-----------|---------|
| `animDurationShort` | `durationShort3` (150ms) |
| `animDurationMedium` | `durationMedium1` (250ms) |
| `animDurationLong` | `durationMedium3` (350ms) |

**How the scale factor works:**
- `animSpeedScale = 50` → all durations halved (faster)
- `animSpeedScale = 100` → default durations
- `animSpeedScale = 200` → all durations doubled (slower)

The base durations automatically adjust when overshoot is toggled, so the user only needs one slider to control perceived speed regardless of which curve mode is active.

---

### 4. MatusPanelAnimation — Panel open/close

**File:** `Components/MatusPanelAnimation.qml`

Drives the open/close transition for panel-level windows (Control Center, Settings). Provides three computed visual properties from a single animated `_openProgress` value (0 → 1).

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
Smaller animation range (6% scale, 12px offset) with no overshoot amplification. Uses `emphasizedDecel` easing which has a slow start and fast finish — this masks the Y offset by barely moving at first, then quickly settling into position. The result is a subtle scale+fade that feels like a gentle appearance rather than a spatial slide.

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

---

### 5. Overshoot strength tokens

**Defined in:** `Core/Theming.qml`

Computed from `MatusConfig.animOvershootStrength` (0–200%, default 100%). These tokens scale the overshoot amplification and the buffer needed to prevent clipping.

| Token | Base value (100%) | Formula | Usage |
|---|---|---|---|
| `panelOvershootScale` | 0.88 | `0.88 * (strength / 100)` | Scale amplification multiplier in `MatusPanelAnimation` |
| `panelOvershootOffset` | 44 | `44 * (strength / 100)` | Y-offset amplification multiplier in `MatusPanelAnimation` |
| `panelOvershootBuffer` | 33px | `round(33 * strength / 100)` | Transparent buffer width for PanelWindow surfaces with `Item.TopRight` transform origin |

At 0% strength, all amplification is zero — the panel arrives smoothly with no visible bounce. At 200%, the bounce is twice as dramatic. The buffer scales proportionally to prevent clipping at higher strengths.

---

### 6. MatusDetailHost — Detail expansion

**File:** `Components/MatusDetailHost.qml`

Animates height between 0 and `detailHeight` for expandable detail sections. Uses `Theming.animDurationDetail` and the computed easing tokens.

**Timing:**
- Expand: `animDurationDetail` + `panelOpenEasing`
- Collapse: `animDurationDetail * 1.2` + `panelCloseEasing`

Collapse is 20% longer for a smooth deceleration feel. The overshoot works naturally here because the height animation has a large range (0 → 250-300px) — the bezier's overshoot produces a visible ~20-30px bounce.

---

### 7. MatusTooltip — Tooltip show/hide

**File:** `Components/MatusTooltip.qml`

Animates tooltip appearance using scale, opacity, and vertical offset on the background rectangle. Consumers provide pure layout content — no animation code needed.

**Animated properties (on `tooltipBackground`):**

| Property | Show | Hide |
|---|---|---|
| `opacity` | 0 → 1.0 | 1.0 → 0 |
| `scale` | 0.88 → 1.0 (overshoot ON) / 0.92 → 1.0 (OFF) | 1.0 → 0.88 / 0.92 |
| `y` | 10px → 0 (overshoot ON) / 6px → 0 (OFF) | 0 → 10px / 6px |

Larger animation ranges when overshoot is on give the bezier curve enough room for a visible bounce (same principle as `MatusPanelAnimation` — small ranges make natural overshoot imperceptible).

**Timing:** `Theming.animDurationShort` (150ms) with computed easing tokens. Tooltips are micro-interactions — the short duration keeps them snappy while the easing tokens ensure overshoot feels consistent.

**Transform origin:** `Item.Top` — the tooltip scales downward from its top edge (appearing to emerge from below the bar widget).

**Show sequence (Loader lifecycle):**

Tooltips use a `Loader` to create/destroy the `PanelWindow` on demand. This creates a timing challenge: the PanelWindow is created with `opacity: 0` (from the `_showing ? 1 : 0` binding while `_showing` is still false), and the `onOpacityChanged` handler must not destroy it immediately.

The show sequence:
1. `_showTooltip()` sets `_pendingShow = true`, then `tooltipLoader.active = true`
2. PanelWindow is created. `_showing` is still `false`, so properties start at hidden values (opacity 0, scale 0.88, y 10)
3. `onOpacityChanged` fires during creation but is guarded: `!_showing && !_pendingShow` — since `_pendingShow` is true, the loader is NOT destroyed
4. `Component.onCompleted` on the PanelWindow sees `_pendingShow` and starts `showAnimTimer` (50ms)
5. The timer fires, sets `_pendingShow = false` and `_showing = true`
6. The binding targets change to shown values. Behaviors animate over 150ms

The 50ms delay ensures the compositor has committed the PanelWindow surface (with opacity 0) before the animation starts. Without this delay, the compositor might batch the creation and animation into a single frame, making the animation invisible.

**Hide sequence:**
1. `_hideTooltip()` sets `_showing = false`
2. Binding targets change to hidden values. Behaviors animate over 150ms
3. `onOpacityChanged`: when opacity reaches ~0, `_showing` is false and `_pendingShow` is false, so `tooltipLoader.active = false` destroys the PanelWindow

**Consumer pattern:**
```qml
// In a bar widget using MatusBarWidget:
tooltipContent: Component {
    ColumnLayout {
        spacing: Theming.spacingSm
        // Pure layout — no opacity, no Behavior, no Component.onCompleted
    }
}
```

---

### 8. User configuration

**File:** `Modules/Settings/AnimationSettings.qml`

| Setting | Type | Default | Effect |
|---|---|---|---|
| Expressive motion | Toggle | ON | Switches between M3 Expressive motion (bouncy spatial curves with overshoot) and Standard motion (clean curves, no overshoot). Base durations adjust automatically. |
| Duration scale | Slider 50–200% | 100% | Scales all animated durations. Lower = faster, higher = slower. Affects both panel and detail animations regardless of motion style. |
| Overshoot strength | Slider 0–200% | 100% | Controls how bouncy the Expressive motion feels. Only visible when Expressive motion is ON. Scales the amplification multipliers and the overshoot buffer proportionally. |

**Persisted in:** `Core/MatusConfig.qml` → `~/.config/Matushell/settings.json`

---

### 9. Adding new animated components

When creating a new animated element:

1. **Use existing tokens** — bind to `Theming.durationShort3`, `Theming.panelOpenEasing`, etc. Never hardcode durations or bezier curves. See full token catalog in sections 2-3 above.
2. **Choose the right duration tier** — use `durationShort*` for micro-interactions, `durationMedium*` for general transitions, `durationLong*` for large expressive transitions, `durationExtraLong*` for ambient non-user-driven transitions. Use `animDurationPanel` for panel-level transitions and `animDurationDetail` for in-content expansions.
3. **Use computed easing** — `Theming.panelOpenEasing` and `Theming.panelCloseEasing` automatically switch between overshoot and standard curves based on user config.
4. **Amplify overshoot if needed** — if your animation has a small visual range (like scale 0.92→1.0), the natural bezier overshoot won't be visible. Add explicit amplification using the strength tokens (`Theming.panelOvershootScale`, `Theming.panelOvershootOffset`). For large-range animations (height 0→300px), no amplification is needed.
5. **Single animation source** — only one property should have a `Behavior`. Everything else follows via bindings. See `docs/panel-height-animation.md` section 2.
6. **Flickable bounds** — all Flickables use the default `DragAndOvershootBounds` for consistent scroll bounce. Do not set `boundsBehavior: Flickable.StopAtBounds`.

### 10. Small-range UI motion (switches, sliders, compact controls)

Small-range UI (toggles, sliders, pills, knobs) often has only ~10–24px of travel. The native M3 overshoot in the bezier curve can become too subtle to see at that scale, so **controlled amplification is allowed** as long as the motion still follows the token curves.

Guidelines:
- **Keep tokens as the source** — always drive timing from `Theming.animDurationShort/Medium` and easing from `Theming.animEasingExpressiveDefaultSpatial` (overshoot ON) or `Theming.animEasingStandard` (OFF).
- **Amplify position, not size** — for switch thumbs and sliders, prefer a small positional overshoot instead of scaling the control.
- **Clamp within bounds** — if you amplify the overshoot, clamp the final position inside the visual bounds (or add a tiny internal inset) so it never appears to enter from outside the control.
- **Tie to user strength** — scale any amplification by `MatusConfig.animOvershootStrength` so the user’s overshoot slider still governs the feel.
- **Asymmetric motion is OK** — it is valid to make “on” transitions a little slower or more bouncy than “off” as long as both obey the same easing family.
