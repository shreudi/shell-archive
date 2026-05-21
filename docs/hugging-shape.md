## Hugging Shape Path

Pattern for panels and drawers that "hug" the screen edge with jelly-drop bezier curves instead of straight edges. Used by the Launcher and reusable for any edge-anchored panel.

### When to use

- A panel sits flush against a screen edge (bottom, top) and needs organic curved edges instead of sharp corners
- A drawer or popup should feel like it emerges from the screen edge
- Any panel where the left/right edges curve inward to "hug" the content area

### Core concept

A hugging shape replaces the straight bottom-left and bottom-right corners of a rounded rectangle with cubic bezier "jelly drops" — curves that emerge from a flat floor and smoothly transition into straight walls. Higher bulge strength = larger, more pronounced curves.

### Path anatomy

The shape has 9 segments, drawn clockwise from the bottom-left:

```
         ┌──────────────────────┐    ← nomY (top edge)
         │ 4. Top-left corner   │
         │ 5. Top edge          │ 6. Top-right corner
         │                      │
    nomX │ 3. Left wall         │ 7. Right wall    nomX + nomW
         │                      │
         ╰ 2. Left jelly drop   ╯ 8. Right jelly drop
        ╱                        ╲
       ╱                          ╲
  ────╱────────────────────────────╲────  ← y = h (floor)
  1. Floor start                9. Floor close
  x = nomX - bulge           x = nomX + nomW + bulge
```

**Segment breakdown:**

| # | Type | Description | Key constraint |
|---|------|-------------|----------------|
| 1 | `PathMove` | Floor start (bottom-left) | `x = nomX - bulge`, `y = h` |
| 2 | `PathCubic` | Left jelly drop | Curves from floor up to left wall |
| 3 | `PathLine` | Left wall | `x` locked to `nomX` |
| 4 | `PathArc` | Top-left corner | Standard radius arc |
| 5 | `PathLine` | Top edge | `y` locked to `nomY` |
| 6 | `PathArc` | Top-right corner | Standard radius arc |
| 7 | `PathLine` | Right wall | `x` locked to `nomX + nomW` |
| 8 | `PathCubic` | Right jelly drop | Curves from right wall down to floor |
| 9 | `PathLine` | Floor close | `y = h`, closes back to segment 1 |

### Container sizing

The container (the `Item` holding the `Shape`) must be wide enough to fit the entire path without clipping:

```
container.width = contentWidth + bulgeStrength * 2
```

The nominal content area starts at `nomX = bulgeStrength`, so:

- Leftmost path point: `nomX - bulgeStrength = 0` (exactly at left edge)
- Rightmost path point: `nomX + nomW + bulgeStrength = container.width` (exactly at right edge)

This ensures the shape never extends outside its container bounds, which is critical for rendering.

**Content positioning:**

```qml
Item {
    id: contentFrame
    x: bulgeStrength
    y: bulgeStrength
    width: panelWidth
    height: parent.height - bulgeStrength
    clip: true
}
```

### CurveRenderer

Always set this on the `Shape`:

```qml
Shape {
    preferredRendererType: Shape.CurveRenderer
}
```

The CurveRenderer provides excellent anti-aliasing natively. It eliminates the need for `layer.enabled`/`layer.smooth` on the container.

### Why NOT layer.enabled

Previously, `layer.enabled: true` was used on the container for smooth rendering during animations. This caused a critical bug: `layer.enabled` renders the item to an offscreen FBO **clipped to its bounds**. When the shape path extended outside the container (before correct sizing), the jelly curves were clipped during animation and only appeared after the animation ended and `layer.enabled` became `false`.

With correct container sizing + CurveRenderer, `layer.enabled` is unnecessary and should not be used.

### Bounce offset compensation

When the panel uses overshoot animation and lifts above its resting position, the shape floor must extend downward to stay flush with the screen edge. Without this, a visible gap appears between the shape and the screen bottom during the overshoot bounce.

**Pattern:**

```qml
// Container has a bounce offset from overshoot animation
readonly property real _bounceOffset: MatusConfig.animOvershootEnabled
    ? overshoot * Theming.panelOvershootOffset : 0

// Shape height includes the bounce offset
Shape {
    property real h: container.height + container._bounceOffset
}
```

The `_bounceOffset` is always 0 at rest, so the shape renders normally. During overshoot, it extends the floor to fill the gap.

### Configurable strength

Bulge strength should be user-configurable. Pattern:

1. **Config property** in `Core/MatusConfig.qml` — add alias, default, and adapter entry:

```qml
property alias launcherHuggingStrength: adapter.launcherHuggingStrength

readonly property var defaults: QtObject {
    readonly property int launcherHuggingStrength: 100
}

JsonAdapter {
    property int launcherHuggingStrength: 100
}
```

2. **Settings slider** in a `LauncherSettings.qml` section:

```qml
MatusSliderRow {
    title: "Hugging strength"
    subtitle: "How much the shape hugs the screen edge"
    value: MatusConfig.launcherHuggingStrength
    minValue: 0
    maxValue: 120
    unit: " %"
    defaultValue: MatusConfig.defaults.launcherHuggingStrength
}
```

3. **Wire to shape** in the panel:

```qml
readonly property real _baseBulge: MatusConfig.launcherHuggingStrength
```

### Jelly drop bezier details

The jelly curves use `PathCubic` with control points that scale by the bulge strength. For the left curve:

```qml
// Start: (nomX - bulge, h)  — on the floor, left of the wall
// End:   (nomX, h - bulge * 0.8)  — on the wall, above the floor
PathCubic {
    x: nomX
    y: h - (bulge * 0.8)
    control1X: nomX - (bulge * 0.5)  // pulls toward floor center
    control1Y: h
    control2X: nomX                   // pulls toward wall
    control2Y: h - (bulge * 0.2)     // starts low on the wall
}
```

The right curve mirrors this. The `0.8`, `0.5`, and `0.2` multipliers control the curve's character:

- `0.8` — how far up the wall the curve ends (higher = more vertical wall visible)
- `0.5` — how far the first control point extends horizontally (wider = smoother entry)
- `0.2` — how low on the wall the second control point sits (lower = more pronounced curve)

### Reusable checklist

When adding a hugging shape to a new panel or drawer:

1. Define `bulgeStrength` (hardcoded or from config)
2. Set container `width` to `contentWidth + bulgeStrength * 2`
3. Set `nomX` = `nomY` = `bulgeStrength`, `nomW` = `contentWidth`
4. Set `Shape.preferredRendererType: Shape.CurveRenderer`
5. Do NOT use `layer.enabled` / `layer.smooth` on the container
6. Add bounce offset to shape height if the panel uses overshoot
7. Position the content `Item` at `(bulgeStrength, bulgeStrength)` with `clip: true`
8. If making bulge configurable: add config property, settings slider, wire to shape
