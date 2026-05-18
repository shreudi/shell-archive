## Global Animation System

Matushell's animation token system, built on Material Design 3 motion principles. All animated transitions across the shell use tokens defined in `Core/Theming.qml`, configurable by the user via `Modules/Settings/MatusAnimationSettings.qml` and persisted in `Core/MatusConfig.qml`.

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
         │
         ▼
Token Computation (Theming.qml)
    animDurationPanel, animDurationDetail
    panelOpenEasing, panelCloseEasing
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

| Property | Control points | Character |
|---|---|---|
| `animEasingExpressiveDefaultSpatial` | `[0.38, 1.21, 0.22, 1, 1, 1]` | M3 spatial with overshoot. Arrives early (~70%), overshoots, settles. |
| `animEasingExpressiveFastSpatial` | `[0.42, 1.67, 0.21, 0.9, 1, 1]` | Faster spatial with more overshoot. Used for closing. |
| `animEasingStandard` | `[0.2, 0, 0, 1, 1, 1]` | Smooth, no overshoot. Classic fast-out slow-in. |
| `animEasingEmphasizedDecel` | `[0.05, 0.7, 0.1, 1, 1, 1]` | Slow start, smooth deceleration. No overshoot. |
| `animEasingEmphasizedAccel` | `[0.3, 0, 0.8, 0.15, 1, 1]` | Quick start, gradual end. No overshoot. |

**Computed easing tokens** (respond to `animOvershootEnabled`):

| Property | Overshoot ON | Overshoot OFF | Why |
|---|---|---|---|
| `panelOpenEasing` | `expressiveDefaultSpatial` | `emphasizedDecel` | Overshoot uses a spatial curve that arrives early and bounces. Non-overshoot uses a slow-start curve that masks the small Y offset by moving quickly at the end. |
| `panelCloseEasing` | `expressiveFastSpatial` | `emphasizedAccel` | Both modes use a quick-start curve for closing. |

---

### 3. Duration tokens

All durations are in milliseconds and scaled by `MatusConfig.animSpeedScale` (50–200%, default 100%).

**Fixed durations** (not affected by user settings):

| Property | Value | Usage |
|---|---|---|
| `animDurationShort` | 150ms | Micro-interactions (toggle switches, hover states) |
| `animDurationMedium` | 250ms | General-purpose transitions |
| `animDurationLong` | 350ms | Longer transitions (color fades) |

**Mode-aware durations** (base changes with overshoot setting):

| Property | Overshoot ON (100%) | Overshoot OFF (100%) | Why different |
|---|---|---|---|
| `animDurationPanel` | 400ms | 300ms | Overshoot curves arrive early (~70% of duration) and spend the rest on settle, so a longer base still feels fast. Emphasized decel curves use the full duration for movement but feel fast due to the slow start, so a shorter base matches the perceived speed. |
| `animDurationDetail` | 250ms | 200ms | Same principle at a smaller scale for detail panel expand/collapse. |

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
panelScale = 0.92 + 0.08 * min(1, progress) + _overshoot * 0.8
panelOffsetY = 20 * max(0, 1 - progress) - _overshoot * 40
```
Larger animation range (8% scale, 20px offset) with overshoot amplification. The M3 bezier's natural overshoot (~7-10% on progress) is amplified to produce a visible "arrive and settle" bounce. Without amplification, the bounce would be imperceptible (0.5% scale, 1-2px positional).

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

**Overshoot buffer (overshoot ON only):** When overshoot is enabled with `transformOrigin: Item.TopRight`, the content rect extends left past its normal bounds during the bounce. Consumers must add a conditional transparent buffer: widen the PanelWindow surface by `_overshootBuffer` (only when `MatusConfig.animOvershootEnabled`), position the content rect so its right edge (transform origin side) aligns with the surface edge (`contentRect.x: _overshootBuffer`), and reduce `WlrLayershell.margins.left` by the buffer amount so the visible content stays at the same screen position. When overshoot is off, `_overshootBuffer` is 0 and no buffer is needed. See `docs/panel-height-animation.md` section 1 for the full pattern.

---

### 5. MatusDetailHost — Detail expansion

**File:** `Components/MatusDetailHost.qml`

Animates height between 0 and `detailHeight` for expandable detail sections. Uses `Theming.animDurationDetail` and the computed easing tokens.

**Timing:**
- Expand: `animDurationDetail` + `panelOpenEasing`
- Collapse: `animDurationDetail * 1.2` + `panelCloseEasing`

Collapse is 20% longer for a smooth deceleration feel. The overshoot works naturally here because the height animation has a large range (0 → 250-300px) — the bezier's overshoot produces a visible ~20-30px bounce.

---

### 6. User configuration

**File:** `Modules/Settings/MatusAnimationSettings.qml`

| Setting | Type | Default | Effect |
|---|---|---|---|
| Bouncy overshoot | Toggle | ON | Switches between M3 expressive spatial curves (with overshoot) and standard curves (no overshoot). Base durations adjust automatically. |
| Duration scale | Slider 50–200% | 100% | Scales all animated durations. Lower = faster, higher = slower. Affects both panel and detail animations regardless of overshoot mode. |

**Persisted in:** `Core/MatusConfig.qml` → `~/.config/Matushell/settings.json`

---

### 7. Adding new animated components

When creating a new animated element:

1. **Use existing tokens** — bind to `Theming.animDurationPanel`, `Theming.panelOpenEasing`, etc. Never hardcode durations or bezier curves.
2. **Choose the right duration** — use `animDurationPanel` for panel-level transitions, `animDurationDetail` for in-content expansions, `animDurationShort/Medium/Long` for micro-interactions.
3. **Use computed easing** — `Theming.panelOpenEasing` and `Theming.panelCloseEasing` automatically switch between overshoot and standard curves based on user config.
4. **Amplify overshoot if needed** — if your animation has a small visual range (like scale 0.92→1.0), the natural bezier overshoot won't be visible. Add explicit amplification like `MatusPanelAnimation` does. For large-range animations (height 0→300px), no amplification is needed.
5. **Single animation source** — only one property should have a `Behavior`. Everything else follows via bindings. See `docs/panel-height-animation.md` section 2.
