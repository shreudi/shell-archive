# UI Motion & Dynamic Shapes (`quickshell/Core/MatusMotion.qml` & `quickshell/Components/Animations/`)

<!--
Agent Navigation Card:
- Domain: Material 3 Motion System, Animation Primitives, Duration Tiers, and Shape Morphing
- Primary Code Locations: `quickshell/Core/MatusMotion.qml`, `quickshell/Components/Animations/`, `quickshell/Components/Shapes/`
- Key Symbols: `MatusMotion`, `MatusAnim`, `MatusColorAnim`, `MatusJelly`, `PopAnim`, `SlideAnim`, `FadeAnim`, `RevealAnim`, `ShapeSettleAnim`
- Related Docs: .agents/docs/ui/design-tokens.md, .agents/docs/ui/components.md, .agents/docs/constraints/performance.md
- Relevant Skills: design-standard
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
| **`FrostMorph`** | `FrostMorph.qml` | Transition-window `MultiEffect` blur wrapper (`progress`: 0→1) that hides state swaps and disables its layer at rest. |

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

## 7. Blob-Field Jelly (Caelestia-style morphs)

Reveal opens stay clean; the jelly personality lives on **close**. Motion helpers live beside the spring in `Components/Animations/BlobJelly.js`; `Modules/UnifiedShell/BlobFieldShapes.js` now contains only shape descriptors and edge-corner geometry.

1. **`BlobJelly.jellyExtent(extent, fuse, progress)`** — the grow-across landing formula used by the bar, drawer, popout and island feeders (the dock preview grows plain-linearly from its own content height). Fuse bleed lands the blob full before the driver settles; the extent eats curve overshoot so opening stays clean.
2. **`BlobJelly.matrixFor()` and `BlobJelly.rectFor()`** — the paired content-matrix and silhouette-rect projections share one motion implementation. The free edge leads and the bezel edge stays pinned; perpendicular compression preserves area, while `compress: false` keeps side-opening popouts (`isSideOpen`) and non-start-edge popouts at full width (`compressJelly` enables compression for top/start-edge popouts). `MatusJelly` applies its spring intensity then delegates both projections to these helpers.
3. **`MatusJelly` and `MatusJellySurface`** (`qs.Components.Animations`) — `MatusJelly` is the velocity spring (stiffness 200, damping 16, 35% clamp), close-biased by default. `MatusJellySurface` composes the blob spring with an optional separately tuned dent spring and owns the shared gated `stretch`, `active`, `dent`, `matrixFor()` and `rectFor()` interface. Surface-specific gates and geometry remain in its inputs. Popouts and drawers use a gentler blob with a hotter dent; the connected bar and island use one spring for both. Sidebar keeps its mode-switched spring family; preview and independent island morphs use a single spring. `MatusConfig.animation.jellyStrength` scales all spring outputs: 0% disables extra deformation, 100% preserves the existing strength, and 200% doubles it. Appearance → Motion includes a `BlobField` preview under “Blob Jelly Deform”; keep `ShellMask` hitbox items transform-free.
4. **Notch corner flattening** — `BlobJelly.cornerFlatten(progress)` returns the island free-corner scale (`min(1, max(0, progress) / 0.3)`): full radius once 30% revealed, melting flat into the frame as the notch retracts.
5. **Frame band: rigid globally, jelly-locally** — the band never scales or springs as a whole. Closing surfaces expose `{ x, y, radius, depth }` dent descriptors; `ShellBackgrounds` takes the strongest three and the shader dents the band locally (`frameDistance += depth · smoothfalloff`). A separate shape-targeted dent applies the same close impulse to the waterdrop or float-free bar body at the popout join, without deforming the full pill. `BlobJelly.dent()` owns the shared depth formula (4× band thickness at full stretch). Spring-owning feeders expose `.dent`; the sidebar dents the frame in waterdrop and hugging modes using its mode-switched spring family. Popout and drawer use separate hot dent springs; bar and connected island reuse their blob spring. The waterdrop popout doubles its depth base; the island uses a corner-local reach ×3 with the connected frame thickness as its depth basis. `MatusOverlays.closingPopout` remains the close-lifecycle reference because the dent can outlive `activeOverlay`.
6. **Bar section bounce on popout close** — `BarPopoutBackground.barMotion` exposes the active-axis extent, anchor and compression as one stable object; `ShellBackgrounds` passes it to `BarFieldShapes`. Each section spring watches its own extent plus a small fraction (`×0.01`) of the anchored popout's. Only popouts growing from the bar's docked edge couple back; top-edge popouts such as a vertical-bar Dashboard leave the side bar still.
7. **Deform handoff** — `ShellBackgrounds.deforms` is the single stable object passed through `ShellWindow` to `BarContent` and `DrawersContent`. It carries the six background-owned matrices (bar sections, island, drawer and dock preview), avoiding a chain of per-matrix rename properties.
8. **Island morphs** open on `curveStandard` (clean expand) and close on `curveDefaultSpatial` (over-collapse then settle) — the wobble direction matches the jelly bias. Rest-state morphs run the default spatial pair (`durationDefaultSpatial` + `curveDefaultSpatial`), except the workspace-pager glance which keeps `durationFastSpatial` + `curveStandard` so the pager flip stays snappy while text-resize morphs still settle.
9. **Reveal/hide tokens are Caelestia-aligned** (their `Anim{}` default): bar + island reveal, drawer/launcher reveal, connected sidebar reveal, and connected popout open all use `DefaultSpatial` (500ms, `curveDefaultSpatial`); all connected unified surfaces (bar, island, drawer, connected sidebar, connected popout) use `durationLong3` (550ms) + `curveDefaultSpatial` on close. Floating popouts (`!isConnected`) and floating sidebars (`isFloat`) use asymmetric emphasized tokens — `durationMedium4` (400ms) + `curveEmphasizedDecel` on open, and `durationMedium3` (350ms) + `curveEmphasizedAccel` on close — for crisp detached card reveal and contraction. No fast-open or slow-detach variants exist (removed with `fastOpen`). Connected sidebar geometry clamps reveal progress to `[0, 1]` while closing so the spatial curve's slight overshoot cannot expand its wide silhouette/frame fill past its resting size; open progress keeps its overshoot, and jelly strength continues to control spring deformation separately.
