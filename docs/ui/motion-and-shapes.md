# UI Motion & Dynamic Shapes
`Keywords: animation, spatial, effects, spring, overshoot, duration, easing, curves, height animation, swipe buffer, hugging shape, PathCubic, detail expand`

This document details the unified spring animation token system, layout height transition patterns, Wayland window sizing, and edge-hugging shape mathematics.

---

## 1. The Spring-Based Motion System

Matushell uses physics-based spring curves approximated via cubic bezier curves (`Easing.BezierSpline`). Timing is scaled globally by `MatusConfig.animSpeedScale` (50–200%).

### 1.1 Schemes (Product-Level)
*   **Expressive Scheme (`animOvershootEnabled = true`):** Spatial springs bounce past target values. Overshoot is scaled by `MatusConfig.animOvershootStrength`.
*   **Standard Scheme (`animOvershootEnabled = false`):** Spatial springs ease smoothly into place with no bounce.
*   *Note:* Effects curves (color, opacity) are identical in both schemes and never overshoot.

### 1.2 Curve & Duration Pairings

| Category | Speed Case | Target Scale | Easing Curve Token | Duration Token (Base) |
|---|---|---|---|---|
| **Spatial** (Move, size) | **Fast** | Buttons, cards, tooltips | `motionCurveFastSpatial` | `motionDurationFastSpatial` (350ms) |
| | **Default** | Slide-in panels, modals | `motionCurveDefaultSpatial` | `motionDurationDefaultSpatial` (500ms) |
| | **Slow** | Compositor full-screen | `motionCurveSlowSpatial` | `motionDurationSlowSpatial` (650ms/750ms) |
| **Effects** (Color, opacity)| **Fast** | Micro-fades, hovers | `motionCurveFastEffects` | `motionDurationFastEffects` (150ms) |
| | **Default** | Scrims, panel fades | `motionCurveDefaultEffects` | `motionDurationDefaultEffects` (200ms) |
| | **Slow** | Slow background transitions| `motionCurveSlowEffects` | `motionDurationSlowEffects` (300ms) |

---

## 2. Transition Patterns & Window Boundaries

### 2.1 The Fixed-Surface Sizing Pattern
> **RULE:** Never resize a Wayland `PanelWindow` dynamically during an animation. Compositor-side window resizes are async and cause heavy jitter.
*   **Pattern:** Pre-size `PanelWindow.implicitHeight` to a static `_sessionMaxHeight` (max possible height the content will need during the active open session plus a transparent padding buffer). Animate the visual items *inside* this fixed window.

### 2.2 Transparent Overshoot Buffers
When Expressive Motion is active, scaling panels expand past `1.0` and clip against window boundaries. To prevent clipping:
1.  Increase the `PanelWindow` width/height by `Theming.panelOvershootBuffer` (scales with overshoot strength, default 30px).
2.  Position the content rect offset from the window edge.
3.  Shift `WlrLayershell.margins` opposite the transform origin so the panel remains in its visual place.

Buffer placements based on bar section anchors:

| Target Section | `transformOrigin` | `contentRect.x` | Surface Width |
|---|---|---|---|
| **Right** | `Item.TopRight` | `_overshootBuffer` | `panelWidth + _overshootBuffer` |
| **Left** | `Item.TopLeft` | `0` | `panelWidth + _overshootBuffer` |
| **Middle** | `Item.Top` | `_overshootBuffer` | `panelWidth + _overshootBuffer * 2` |

### 2.3 Asymmetric Swipe Buffers (Notification Popups)
Popups swiped to the left require a wide left buffer so the card does not clip before fading out:
*   Standard overshoot buffer is kept on the right for bounce.
*   Left buffer is set to `cardWidth` (e.g., 380px) to allow the card to slide fully off-screen.
*   `contentCard.x` is bound to the left buffer width.

---

## 3. Height Transitions & Expansion

### 3.1 Single Animation Source
> **RULE:** Never animate both a container height and its child height independently. This desynchronizes layouts.
*   **Pattern:** Animate the innermost component height only (using a `Behavior on height`). The parent container height should use a plain, non-animated binding to its child's size (e.g., `height: child.implicitHeight + padding * 2`). Layout flow propagates the resize instantly.

### 3.2 Bidirectional Curve Split (Expand/Collapse)
> **RULE:** When collapsing an item inside a Column (height → 0), never use a spatial overshoot curve. Overshooting below 0 gets clamped by QML, causing a dead pause at the end of collapse and double-bounce glitching.
*   **Pattern:** Track expansion state and apply curves dynamically:
```qml
Behavior on height {
    NumberAnimation {
        duration: root._expanding ? Theming.motionDurationFastSpatial : Theming.plainDurationShort4
        easing.type: Easing.BezierSpline
        easing.bezierCurve: root._expanding ? Theming.motionCurveFastSpatial : Theming.motionCurveFastEffects
    }
}
```

### 3.3 Padding Inclusion Rule
> **RULE:** When a clipping container wraps a Column that uses `anchors.fill: parent` with margins, the container's height must include both the top and bottom padding.
*   **Formula:** `Rectangle.height = Column.implicitHeight + topPadding + bottomPadding`. Without this, the Column will be too short and its bottom children will clip.

### 3.4 Retained State for Loaders
*   **Problem:** If a Loader unloads its content as soon as a section collapses, the content disappears instantly, leaving an empty box shrinking.
*   **Pattern:** Keep the Loader active during collapse using a retained section variable that only clears once the height reaches zero:
    *   Set `_retainedSection` to active section.
    *   Only clear `_retainedSection` when `height <= 0.5`.
    *   Bind `Loader.active` to `_retainedSection !== ""`.

### 3.5 Crossfading Same-Height Sections
*   **Problem:** Switching between two details panels causes layout jumping for sibling components.
*   **Pattern:** Place both detail hosts inside a single `Column`. When switching, one collapses while the other expands. Because they have identical heights, the total Column height remains stable, preventing sibling jitter.

#### 3.5.1 Crossfade Overshoot Buffer
> **RULE:** A panel hosting rapid detail crossfades must reserve extra window height beyond the steady-state detail size for the spring overshoot.
*   **Problem:** The expand leg of a crossfade uses a spatial spring curve (e.g. `motionCurveFastSpatial`, y-control-point ~1.67) which peaks ~15-20% past the target height, while the collapse leg uses a plain non-overshoot curve. During rapid reversal (user switches back mid-animation) both detail hosts can be non-zero simultaneously, so the total content height spikes above steady state and clips against the fixed `PanelWindow` boundary.
*   **Pattern:** Add a named overshoot-headroom property to `_sessionMaxHeight` so the intent is unmistakable (a bare duplicated `panelPadding * 2` term looks like a double-counting bug and gets "cleaned up"). In `ControlCenter.qml` this is `_detailCrossfadeBuffer: Theming.panelPadding * 2`. Removing it is visible because the property goes unused.
*   **Scope:** Only panels with multiple sibling detail hosts that share one expand slot (e.g. Control Center's network<->bluetooth) need this. Single-detail panels (MediaPlayer lyrics, etc.) do not.

### 3.6 Circular Dependency Avoidance
> **RULE:** Always calculate QML component height from leaf children upwards. Never read height back from a parent or sibling that depends on the calculation.
*   *Symptom:* Height remains stuck at the default value or is one frame delayed.

### 3.7 List Delegates & ColumnLayout Loops
> **RULE:** Never use `ColumnLayout` as the root element inside expandable list delegates. Derational loops trigger infinite height binding loop errors.
*   **Pattern:** Use a standard QML `Column` inside delegates. Derive delegate height from `Column.implicitHeight`.
*   **Curtain Viewport Pattern:** Wrap expanding components in an `Item` container with `clip: true`, whose height animates to the child column's size, acting as a sliding curtain over stable content.

### 3.8 Invisible Window Layout Deferrals
*   **Problem:** Visual containers inside invisible windows (`visible: false`) do not update `implicitHeight`. If scaling changes while the panel is closed, reading `implicitHeight` immediately on opening returns a stale size.
*   **Pattern:** Imperatively update values during `open()`, and bind `_sessionMaxHeight` read-only. Use a debounced timer (e.g., 200ms) to reload dimensions after the window becomes visible and the layout settles.

---

## 4. Edge-Hugging Shapes

Used for launcher drawers and panels that curve into the screen edge rather than using straight borders.

### 4.1 Path Structure (9 Segments Clockwise)
1.  **Floor Start:** `PathMove` starting at `x = nomX - bulge`, `y = h` (extends below screen floor).
2.  **Left Jelly Drop:** `PathCubic` curving from floor up to the left wall.
3.  **Left Wall:** `PathLine` to top corner.
4.  **Top-Left Corner:** `PathArc` with standard radius.
5.  **Top Wall:** `PathLine` across.
6.  **Top-Right Corner:** `PathArc` with standard radius.
7.  **Right Wall:** `PathLine` down.
8.  **Right Jelly Drop:** `PathCubic` curving from right wall down to screen floor.
9.  **Floor Close:** `PathLine` closing the loop at `y = h`.

### 4.2 Sizing and Offscreen Clipping Avoidance
*   **Container Width:** Must be set to `contentWidth + bulgeStrength * 2` to prevent offscreen rendering clip.
*   **Bulge Offset:** The nominal content starts at `x = bulgeStrength`.
*   **Bounce Offset Compensation:** When a hugging panel has overshoot enabled and lifts off the floor, a gap appears at the bottom. Compensate by adding the overshoot offset to the shape's height:
```qml
readonly property real _bounceOffset: MatusConfig.animOvershootEnabled
    ? overshoot * Theming.panelOvershootOffset : 0
Shape {
    property real h: container.height + container._bounceOffset
}
```

### 4.3 Jelly Drop Bezier Coordinates
Control points for the left curves are defined as:
*   Start Point: `(nomX - bulge, h)`
*   End Point: `(nomX, h - bulge * 0.8)`
*   `control1X`: `nomX - (bulge * 0.5)` (Pulls horizontal entry)
*   `control1Y`: `h`
*   `control2X`: `nomX` (Locks curve flush with wall)
*   `control2Y`: `h - (bulge * 0.2)`
