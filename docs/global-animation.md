## Global Animation System

Matushell's animation token system, built on Material Design 3 spring-based motion. All animated transitions use spring tokens defined in `Core/Theming.qml`, configurable by the user via `Modules/Settings/AnimationSettings.qml` and persisted in `Core/MatusConfig.qml`.

### When to read this doc

- Adding a new animated component or transition anywhere in the shell
- Understanding how M3 springs work and which speed/category to use
- Debugging animation speed or feel inconsistencies
- Adding new user-configurable animation settings
- Understanding how panel open/close and detail expansion animations work

---

### 1. Architecture

```
User Settings (MatusConfig.qml)
    animOvershootEnabled: bool (Expressive vs Standard scheme)
    animSpeedScale: int (50-200)
    animOvershootStrength: int (0-200)
         │
         ▼
Token Computation (Theming.qml)
    spring[Speed][Category]          ← scheme-aware curves
    springDuration[Speed][Category]  ← paired durations (scaled)
    panelOvershootScale/Offset/Buffer ← overshoot amplification
         │
         ▼
Consumers
    MatusPanelAnimation.qml  ──► ControlCenter, Settings (panel open/close)
    MatusDetailHost.qml      ──► Detail panels (expand/collapse)
    NotificationCard.qml     ──► Notification list cards (container transform)
    MatusTooltip.qml         ──► Tooltips (show/hide)
    Scrims                   ──► Modal overlays (opacity)
```

All spring tokens are computed properties on the `Theming` singleton. They respond immediately to config changes — toggling the scheme or adjusting duration scale takes effect on the next animation.

---

### 2. M3 Spring Tokens

M3 uses a **spring-based** motion system. Springs are physics-based curves that feel natural and handle interruptions seamlessly. We approximate springs with cubic bezier curves in QML using `Easing.BezierSpline`.

Full M3 spring specification. See `docs/m3-specs.md` for the raw spec, `docs/design-tokens.md` for the complete token reference.

#### Scheme (product-level toggle)

The motion scheme is set at the product level by `MatusConfig.animOvershootEnabled`. Swapping the scheme changes ALL spring tokens at once.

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

#### Spring curve tokens

Auto-switch between Expressive and Standard based on `animOvershootEnabled`:

**Spatial** (overshoots in Expressive, clean in Standard):

| Token | Expressive curve | Standard curve | Paired duration |
|-------|-----------------|----------------|-----------------|
| `springFastSpatial` | `[0.42, 1.67, 0.21, 0.9, 1, 1]` | `[0.27, 1.06, 0.18, 1, 1, 1]` | 350ms |
| `springDefaultSpatial` | `[0.38, 1.21, 0.22, 1, 1, 1]` | `[0.27, 1.06, 0.18, 1, 1, 1]` | 500ms |
| `springSlowSpatial` | `[0.39, 1.29, 0.35, 0.98, 1, 1]` | `[0.27, 1.06, 0.18, 1, 1, 1]` | 650/750ms |

**Effects** (identical in both schemes):

| Token | Curve | Paired duration |
|-------|-------|-----------------|
| `springFastEffects` | `[0.31, 0.94, 0.34, 1, 1, 1]` | 150ms |
| `springDefaultEffects` | `[0.34, 0.80, 0.34, 1, 1, 1]` | 200ms |
| `springSlowEffects` | `[0.34, 0.88, 0.34, 1, 1, 1]` | 300ms |

#### Spring duration tokens

Paired durations from M3 spec, scaled by `MatusConfig.animSpeedScale`:

| Token | Base value | Maps to |
|-------|-----------|---------|
| `springDurationFastSpatial` | 350ms | `durationMedium3` |
| `springDurationDefaultSpatial` | 500ms | `durationLong2` |
| `springDurationSlowSpatial` | 650ms (Expressive) / 750ms (Standard) | scheme-dependent |
| `springDurationFastEffects` | 150ms | `durationShort3` |
| `springDurationDefaultEffects` | 200ms | `durationShort4` |
| `springDurationSlowEffects` | 300ms | `durationMedium2` |

**Bidirectional:** Springs apply the same curve and duration in both directions (expand/collapse, open/close, show/hide). No direction tracking needed.

**When to use which:** Use **Spatial** springs for elements that move or change size (panel slide-in, card expand, tooltip offset). Use **Effects** springs for property animations where overshooting would look wrong (opacity, color). Pick the speed based on the scale of what's animated: **Fast** for small UI, **Default** for partial-screen panels, **Slow** for full-screen.

**Shell UI convention:** All Quickshell panels and components (Control Center, Settings, tooltips, notifications) use `springFast*` tokens. These are small overlays that should feel snappy and responsive. The `springDefault*` and `springSlow*` tokens are reserved for compositor-level transitions (workspace switches, full-screen animations) configured in Hyprland.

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

#### Long tier (large expressive transitions)

| Property | Base value | M3 Token | Usage |
|---|---|---|---|
| `durationLong1` | 450ms | md.sys.motion.duration.long1 | Large transitions |
| `durationLong2` | 500ms | md.sys.motion.duration.long2 | Expressive transitions |
| `durationLong3` | 550ms | md.sys.motion.duration.long3 | Extended expressive |
| `durationLong4` | 600ms | md.sys.motion.duration.long4 | Maximum standard duration |

#### Extra Long tier (ambient, non-user-driven)

| Property | Base value | Usage |
|---|---|---|
| `durationExtraLong1` | 700ms | Hyprland ambient transitions |
| `durationExtraLong2` | 800ms | Extended ambient |
| `durationExtraLong3` | 900ms | Long ambient |
| `durationExtraLong4` | 1000ms | Maximum ambient duration |

**How the scale factor works:**
- `animSpeedScale = 50` → all durations halved (faster)
- `animSpeedScale = 100` → default durations
- `animSpeedScale = 200` → all durations doubled (slower)

---

### 4. MatusPanelAnimation — Panel open/close

**File:** `Components/MatusPanelAnimation.qml`

Drives the open/close transition for panel-level windows (Control Center, Settings). Provides three computed visual properties from a single animated `_openProgress` value (0 → 1).

**Spring:** `springDefaultSpatial` (smoother curve than fast, less aggressive overshoot — better for larger panels)
**Duration:** `durationMedium1` (250ms — fast for snappy feel)

Bidirectional — same spring and duration for both open and close.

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

Animates height between 0 and `detailHeight` for expandable detail sections.

**Spring (expand):** `springFastSpatial` — bounces upward (overshoot past target height)
**Spring (collapse):** `springFastEffects` — smooth exit, no overshoot below 0

**Duration (expand):** `springDurationFastSpatial` (350ms)
**Duration (collapse):** `durationShort4` (200ms) — faster than expand for snappy dismissal

**Why different curves:** When collapsing, a spatial spring would push height below 0 (clamped by QML). The overshoot phase is invisible but the settle phase still runs, making the animation feel like it finishes early then has a dead pause. Effects curves don't overshoot, so collapse reaches 0 cleanly. This also prevents "double bounce" when switching sections — only the expanding section bounces, the collapsing one exits smoothly.

**Direction tracking:** A `_expanding` property captures direction in `on_IsActiveChanged` before the height binding re-evaluates. This is read inside the `Behavior on height` to select the correct easing curve.

---

### 7. NotificationCard — Container Transform animation

**File:** `Modules/Notifications/NotificationCard.qml`

M3 Container Transform — the recommended animation for cards expanding into detail views.

**Spring (expand):** `springFastSpatial` — bounces upward
**Spring (collapse):** `springFastEffects` — smooth exit, no overshoot below 0

**Duration (expand):** `springDurationFastSpatial` (350ms)
**Duration (collapse):** `durationShort4` (200ms)

Same spatial/effects split as MatusDetailHost for the same reason — collapse must not overshoot below 0.

---

### 8. MatusTooltip — Tooltip show/hide

**File:** `Components/MatusTooltip.qml`

Animates tooltip appearance using scale, opacity, and vertical offset on the background rectangle. Consumers provide pure layout content — no animation code needed.

**Spring:** `springFastSpatial` (small component = fast speed, position/scale/offset = spatial)
**Duration:** `durationShort4` (200ms) — shorter than the paired spring duration because tooltips are micro-interactions that should appear instantly

**Animated properties (on `tooltipBackground`):**

| Property | Show | Hide |
|---|---|---|
| `opacity` | 0 → 1.0 | 1.0 → 0 |
| `scale` | 0.88 → 1.0 (overshoot ON) / 0.92 → 1.0 (OFF) | 1.0 → 0.88 / 0.92 |
| `y` | 10px → 0 (overshoot ON) / 6px → 0 (OFF) | 0 → 10px / 6px |

Larger animation ranges when overshoot is on give the bezier curve enough room for a visible bounce.

**Transform origin:** `Item.Top` — the tooltip scales downward from its top edge (appearing to emerge from below the bar widget).

**Show sequence (Loader lifecycle):**

Tooltips use a `Loader` to create/destroy the `PanelWindow` on demand. This creates a timing challenge: the PanelWindow is created with `opacity: 0` (from the `_showing ? 1 : 0` binding while `_showing` is still false), and the `onOpacityChanged` handler must not destroy it immediately.

The show sequence:
1. `_showTooltip()` sets `_pendingShow = true`, then `tooltipLoader.active = true`
2. PanelWindow is created. `_showing` is still `false`, so properties start at hidden values (opacity 0, scale 0.88, y 10)
3. `onOpacityChanged` fires during creation but is guarded: `!_showing && !_pendingShow` — since `_pendingShow` is true, the loader is NOT destroyed
4. `Component.onCompleted` on the PanelWindow sees `_pendingShow` and starts `showAnimTimer` (50ms)
5. The timer fires, sets `_pendingShow = false` and `_showing = true`
6. The binding targets change to shown values. Behaviors animate over 350ms

The 50ms delay ensures the compositor has committed the PanelWindow surface (with opacity 0) before the animation starts. Without this delay, the compositor might batch the creation and animation into a single frame, making the animation invisible.

**Hide sequence:**
1. `_hideTooltip()` sets `_showing = false`
2. Binding targets change to hidden values. Behaviors animate over 350ms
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

### 9. Scrims — Modal overlay opacity

**Used by:** `Settings.qml`, `WifiPasswordPopup.qml`, `ConfirmActionPopup.qml`

Animates scrim (background overlay) opacity for modal dialogs.

**Spring:** `springFastEffects` (opacity = effects category, fast for snappy overlays)
**Duration:** `springDurationFastEffects` (150ms)

Effects springs never overshoot, so the opacity smoothly fades between 0 and the target value. Same spring bidirectionally — no direction tracking needed.

---

### 10. User configuration

**File:** `Modules/Settings/AnimationSettings.qml`

| Setting | Type | Default | Effect |
|---|---|---|---|
| Expressive motion | Toggle | ON | Switches between M3 Expressive scheme (bouncy spatial springs) and Standard scheme (clean springs, no overshoot). Affects all `spring*Spatial` tokens. |
| Duration scale | Slider 50–200% | 100% | Scales all animated durations. Lower = faster, higher = slower. |
| Overshoot strength | Slider 0–200% | 100% | Controls how bouncy the Expressive motion feels. Only visible when Expressive motion is ON. Scales the amplification multipliers and the overshoot buffer proportionally. |

**Persisted in:** `Core/MatusConfig.qml` → `~/.config/Matushell/settings.json`

---

### 11. Adding new animated components

When creating a new animated element:

1. **Choose the right spring** — based on component scale and property type:
   - Small UI (buttons, cards, tooltips) → `springFast*Spatial` or `springFast*Effects`
   - Partial-screen (panels, modals) → `springDefault*Spatial` or `springDefault*Effects`
   - Full-screen → `springSlow*Spatial` or `springSlow*Effects`
   - Movement/size changes → `*Spatial`
   - Opacity/color changes → `*Effects`
2. **Use the paired duration** — each spring has a `springDuration*` token. Use it.
3. **Bidirectional** — the same spring applies in both directions. No direction tracking needed for easing.
4. **Exception: height expand/collapse in lists** — when an item expands/collapses inside a Column or list (like detail sections, cards), use spatial for expand (overshoot up) but effects for collapse (no overshoot below 0). Collapse should also use a shorter duration (e.g. `durationShort4`). This prevents visual artifacts from height being clamped at 0 and eliminates double-bounce when switching sections.
5. **Single animation source** — only one property should have a `Behavior`. Everything else follows via bindings. See `docs/panel-height-animation.md` section 2.
6. **Flickable bounds** — all Flickables use the default `DragAndOvershootBounds` for consistent scroll bounce. Do not set `boundsBehavior: Flickable.StopAtBounds`.

### 12. Small-range UI motion (switches, sliders, compact controls)

Small-range UI (toggles, sliders, pills, knobs) often has only ~10–24px of travel. The native M3 overshoot in the bezier curve can become too subtle to see at that scale, so **controlled amplification is allowed** as long as the motion still follows the token curves.

Guidelines:
- **Keep tokens as the source** — always drive timing from spring duration tokens and easing from spring tokens.
- **Amplify position, not size** — for switch thumbs and sliders, prefer a small positional overshoot instead of scaling the control.
- **Clamp within bounds** — if you amplify the overshoot, clamp the final position inside the visual bounds (or add a tiny internal inset) so it never appears to enter from outside the control.
- **Tie to user strength** — scale any amplification by `MatusConfig.animOvershootStrength` so the user's overshoot slider still governs the feel.
