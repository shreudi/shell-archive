# UI Motion & Dynamic Shapes (`quickshell/Core/MatusMotion` & `quickshell/Components/Animations`)

<!--
Agent Navigation Card:
- Domain: Material 3 Motion System, Animation Primitives, Duration Tiers, and Shape Morphing
- Primary Code Locations: `quickshell/Core/MatusMotion.qml`, `quickshell/Components/Animations/`, `quickshell/Components/Shapes/`
- Key Symbols: `MatusMotion`, `MatusAnim`, `MatusColorAnim`, `PopAnim`, `SlideAnim`, `FadeAnim`, `RevealAnim`, `ShapeSettleAnim`
- Related Docs: .agents/docs/ui/design-tokens.md, .agents/docs/ui/components.md, .agents/docs/constraints/performance.md
- Relevant Skills: frontend-design
-->

## 1. The Material 3 Motion Architecture

Matushell implements the Material 3 Expressive motion system using cubic bezier spline curves (`Easing.BezierSpline`). Animations are divided strictly between **Spatial transitions** (position, size, width, height, translation) and **Effects transitions** (opacity, color, blur).

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ Material 3 Motion Taxonomy                                                  │
│                                                                             │
│ 1. Spatial Transitions (Position, Sizing, Translation):                     │
│    • Expressive Scheme: May overshoot targets (spring bounce)               │
│    • Standard Scheme: Smooth acceleration/deceleration with zero bounce    │
│    • Presets: FastSpatial (350ms), DefaultSpatial (500ms), SlowSpatial (750)│
│                                                                             │
│ 2. Effects Transitions (Opacity, Color, Blur):                              │
│    • NEVER Overshoot (opacity > 1.0 or < 0.0 is invalid)                    │
│    • Presets: FastEffects (150ms), DefaultEffects (200ms), SlowEffects (300)│
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 2. The Developer Motion Ladder

When adding or modifying animations, choose from the motion ladder in order:

```
1. Entrance Presets    → PopAnim, SlideAnim, FadeAnim, RevealAnim, ShapeSettleAnim
2. MatusAnim Wrapper   → Semantic preset type ("FastSpatial", "DefaultSpatial", etc.)
3. MatusColorAnim      → Dedicated M3 color transition wrapper
4. Raw MatusMotion     → Direct tokens (MatusMotion.durationDefaultSpatial) for complex timelines
```

> **CRITICAL RULE:** Never use raw millisecond literals (e.g. `duration: 300`) or raw `Easing.*` types (e.g. `Easing.InOutQuad`). Always resolve to `MatusMotion` tokens or `MatusAnim`.
>
> **Known exception:** `WallpaperLayerLifecycle.qml` (shared wallpaper entrance/exit lifecycle) keeps hand-tuned raw durations (350/500/700ms + `OutCubic`/`OutExpo`) that moved verbatim from the pre-skwd wallpaper stack — unique to the wallpaper crossfade, intentionally not tokenized per its in-file rationale comment. Do not "fix" these to tokens without re-validating the crossfade feel. A second exception lives in the lyrics transcript (`Music/LyricsLine.qml` + `LyricsView.qml`, ported verbatim from dux-shell): all row transitions are paced by the song itself (`move = clamp(gap × 0.3, 0.4–1s)` + dux's `lyricsTrackCurve`), which cannot resolve to fixed tokens by design.

---

## 3. Duration & Curve Token Specifications

### 3.1 Semantic Tokens Grid

| Semantic Preset | Category | Duration (Base) | Easing Curve Token | Typical Use Cases |
| :--- | :--- | :--- | :--- | :--- |
| **`FastSpatial`** | Spatial | `350ms` | `MatusMotion.curveFastSpatial` | Button morphs, chips, list item reordering, tooltips |
| **`DefaultSpatial`** | Spatial | `500ms` | `MatusMotion.curveDefaultSpatial` | Popout opening, drawer morphs, dialog expansions |
| **`SlowSpatial`** | Spatial | `650ms` / `750ms` | `MatusMotion.curveSlowSpatial` | Fullscreen workspace transitions, window reveals |
| **`FastEffects`** | Effects | `150ms` | `MatusMotion.curveFastEffects` | Hover states, button press layers, icon color swaps |
| **`DefaultEffects`** | Effects | `200ms` | `MatusMotion.curveDefaultEffects` | Scrim fades, modal backdrops, crossfading views |
| **`SlowEffects`** | Effects | `300ms` | `MatusMotion.curveSlowEffects` | Background wallpaper crossfades, palette transitions |

### 3.2 Raw Material 3 Curve Tokens

```qml
// Standard Family (Zero Overshoot)
MatusMotion.curveStandard         // [0.2, 0, 0, 1, 1, 1] - General transition
MatusMotion.curveStandardDecel    // [0, 0, 0, 1, 1, 1] - Entering screen
MatusMotion.curveStandardAccel    // [0.3, 0, 1, 1, 1, 1] - Leaving screen

// Emphasized Family (Expressive Spatial Curves)
MatusMotion.curveEmphasized       // [0.05, 0, 0.133, 0.06, 0.166, 0.4, 0.208, 0.82, 0.25, 1, 1, 1] (2-segment cubic spline)
MatusMotion.curveEmphasizedDecel  // [0.05, 0.7, 0.1, 1, 1, 1] - Overshoot spring settle
MatusMotion.curveEmphasizedAccel  // [0.3, 0, 0.8, 0.15, 1, 1] - Snappy exit

// Glide (Zero Overshoot)
MatusMotion.curveGlide            // [0.37, 0, 0.63, 1, 1, 1] - Trailing indicator glides (ease-in-out sine)
```

---

## 4. Animation Building Blocks (`quickshell/Components/Animations/`)

### 4.1 Entrance Presets

| Preset | File | Behavior |
| :--- | :--- | :--- |
| **`PopAnim`** | `PopAnim.qml` | Opacity fade-in (`0.0 → 1.0`) combined with scale settle (`0.85 → 1.0`). |
| **`SlideAnim`** | `SlideAnim.qml` | Opacity fade-in combined with vertical/horizontal translation slide. |
| **`FadeAnim`** | `FadeAnim.qml` | Clean opacity-only fade-in (`FastEffects` or `DefaultEffects`). |
| **`RevealAnim`** | `RevealAnim.qml` | Trigger-driven entrance animation that automatically replays when a toggle flips. |
| **`ShapeSettleAnim`** | `ShapeSettleAnim.qml` | Expressive shape morph scale + rotational spring settle. |

### 4.2 `MatusAnim` (`quickshell/Components/Animations/MatusAnim.qml`)
A drop-in `NumberAnimation` wrapper with type-safe semantic presets:

```qml
import qs.Components.Animations

MatusAnim {
    type: MatusAnim.Type.DefaultSpatial
    target: popoutCard
    property: "width"
    to: targetWidth
}
```

---

## 5. Layout Height Transitions & Fixed Surface Rules

### 5.1 The Fixed Surface Sizing Rule
> **RULE:** Never dynamically resize a Wayland `PanelWindow` during an animation frame. Dynamic Wayland surface resizes trigger asynchronous compositor roundtrips resulting in severe frame stutter.
- **Solution:** Set `PanelWindow.implicitHeight` to a fixed `_sessionMaxHeight` containing transparent headroom. Animate visual item geometry *inside* the static surface.

### 5.2 Decoupled Sliding Curtain (Drawer / Popouts)
To animate a expanding/collapsing container without resizing its clipping viewport:
- The outer viewport remains fixed with `clip: true`.
- The inner content translates along `y` proportionally:
  `y: panelOvershootBuffer + (contentHeight * (1 - revealProgress))`

### 5.3 Bidirectional Expand/Collapse Curve Split
When collapsing an item inside a `Column` (`height → 0`), **never use an overshoot spring**. A spatial overshoot curve will try to dip below `0`, which QML clamps to `0`, creating an artificial pause and jerky glitch at the end of the collapse.
- **Pattern:** Use `FastSpatial` when expanding (`height > 0`), but switch to `FastEffects` or `durationShort4` when collapsing.

---

## 6. Static Concave Shapes (`MatusConcavedRect`)

`MatusConcavedRect` is reserved for static Hub chrome and illustrations. One `ShapePath` describes its rounded body and concave fillets, so the complete silhouette is rasterized as one fill with no separate-piece tucks or alpha overlap. Its parent can scale it for Hub hover feedback without opening seams. Do not use it for animated shell backgrounds: connected bar, drawer, popout, sidebar, and island silhouettes are field-fed through the shared `BlobField` SDF union. Silhouette overview: [shell-silhouettes.md](shell-silhouettes.md).

`WallpaperFloatingBar.qml` and `HubDockIllustrator.qml` both use `MatusConcavedRect`.
