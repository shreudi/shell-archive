# UI Motion & Dynamic Shapes
`Keywords: animation, spatial, effects, spring, overshoot, duration, easing, curves, height animation, swipe buffer, hugging shape, PathCubic, detail expand, drawers, dock, launcher, reveal, animateHeight, asymmetric, close-only, ClippingRectangle, RoundCorner, MultiEffect, masking, shadow`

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

> **Consumer note:** Do not wire `PathCubic` / `Shape` paths manually. The `RoundCorner` component (`Components/Visual/RoundCorner.qml`) encapsulates the inverse-corner path using `Shape.CurveRenderer` internally. Pair it with `ClippingRectangle` (from `Quickshell.Widgets`) for the main body. For transparent panels with drop shadows, follow the self-masking pattern in `docs/ui/advanced-masking.md` — the raw path math below describes what `RoundCorner` does internally.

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

---

## 5. Drawers Panel Animation

The Drawers content (`Modules/UnifiedShell/DrawersContent.qml`) is a bottom-anchored dynamic island that hosts the Dock and Launcher widgets on the unified `matushell:shell` surface. The panel slides up from the screen edge; its background shape (native `ClippingRectangle` + `RoundCorner`, rendered by `Modules/UnifiedShell/ScreenFrameContent.qml`) morphs in lockstep with the content. This section covers the animation architecture discovered and refined during the dock/launcher refactor.

### 5.1 Asymmetric Open/Close Curves
> **RULE:** Bottom drawer panels use Default spatial (mild overshoot) for the reveal translate and Fast spatial (stronger overshoot) for the size change.
*   **Problem:** Fast spatial (`y1=1.67`) on the reveal translate causes the panel to slide aggressively past its rest position, lifting the bottom edge off the screen floor — a visible gap. Effects curves (no overshoot) feel dead and look mismatched with the springy size change.
*   **Pattern:** Default spatial (`y1=1.21`) gives a subtle bounce on the translate without the extreme gap. Fast spatial on the size gives the full spring feel on width growth. The heavy bounce of the launcher actually comes from the content's height animation (see 5.5). These curves together create a layered spring effect: gentle position bounce, snappy size/content bounce.
*   **Shrinking Overshoot Exception:** When `targetWidth` shrinks drastically (e.g., from a massive 800px wide dock down to a 520px launcher), the `FastSpatial` spring causes the width to bounce inward past 520px. To prevent this jarring visual, `_sizeCurve` dynamically downgrades to `FastEffects` (no overshoot) when transitioning to a narrower state:
```qml
onRevealChanged: {
    _revealCurve = reveal ? Theming.motionCurveDefaultSpatial : Theming.motionCurveDefaultEffects;
    _revealDuration = reveal ? Theming.motionDurationDefaultSpatial : Theming.motionDurationFastEffects;
    
    // Downgrade to Effects curve if the dock is wider than the launcher to prevent inward width overshoot
    if (reveal) {
        var dockIsWider = dockWidget.desiredWidth > Theming.dockPanelWidth;
        _sizeCurve = (launcherActive && dockIsWider) ? Theming.motionCurveFastEffects : Theming.motionCurveFastSpatial;
    } else {
        _sizeCurve = Theming.motionCurveFastEffects;
    }
    
    revealProgress = reveal ? 1.0 : 0.0;
}
```
*   **Close duration:** Close uses `motionDurationFastEffects` (150ms) for a quick dismiss regardless of curve.

### 5.2 Overshoot Decoupled from Panel Height
> **RULE:** The slide-up overshoot must be a fixed pixel offset, not proportional to panel height.
*   **Problem:** The naive formula `(1.0 - revealProgress) * (height + 20)` multiplies the spring's overshoot peak (~1.2) by the full translate distance. The launcher (~420px tall) overshot ~88px past rest, while the dock (~52px) overshot only ~11px — an 8x disparity that made standalone launcher mode look like it was flying off screen.
*   **Pattern:** Split into a proportional base slide (needed to fully hide/show) and a fixed overshoot offset (consistent bounce regardless of panel size):
```qml
readonly property real _revealTranslateY: {
    var maxHeight = Math.max(islandContainer.height, targetHeight) + 20
    var baseSlide = (1.0 - Math.min(1.0, revealProgress)) * maxHeight
    var overshoot = Math.max(0, revealProgress - 1.0) * Theming.panelOvershootOffset
    return baseSlide - overshoot
}
```
When `revealProgress < 1.0`: `baseSlide` dominates (panel sliding up from below). When `revealProgress > 1.0` (spring overshoot): `baseSlide` is 0, `overshoot` is a fixed ~8-11px. Both dock and launcher bounce the same amount.

### 5.3 Single-Animation Height Chain
> **RULE:** The island container must NOT have a height `Behavior` during open or content-driven changes. Only the innermost content components animate.
*   **Problem:** Both the container (`islandContainer.height`) and the content (`resultsRect.height`) had `Behavior on height`. When the user typed during the open animation, the content height animated (500ms) → `LauncherContent.implicitHeight` followed gradually → `Drawers.targetHeight` followed → the container `Behavior` re-animated each intermediate value (another 500ms). This **double animation** caused the canvas (which repaints on `islandHeightChanged`) to lag ~500ms behind the content.
*   **This is section 3.1 applied to a multi-hop binding chain:** `resultsRect.height` → `LauncherContent.implicitHeight` → `Launcher.implicitHeight` → `Drawers.targetHeight` → `islandContainer.height` → canvas `requestPaint()`.
*   **Failed approaches:** Removing the container `Behavior` entirely fixed the lag but caused an ugly instant snap on close (launcher→dock height jump of ~370px). Height retention timers (keeping launcher height during fade-out) looked unnatural.
*   **Pattern:** Gate the container height `Behavior` on `_pendingClose` **only** (see section 5.4). During open and content changes, the container uses a plain binding — height propagates instantly through the chain. Only the content-level Behaviors (`resultsRect`, `commandSuggestionsRect`, command view list rects) animate.

### 5.4 Close-Only Container Height Animation
> **RULE:** The container height `Behavior` may be enabled for the close transition only, gated on a one-tick flag.
*   **Problem:** On close (launcher → dock), `targetHeight` jumps from ~420px to ~52px. Without animation, the panel snaps instantly while content is crossfading — visually jarring.
*   **Pattern:** Gate on `_pendingClose`, which is true for exactly one event loop tick (cleared by `Qt.callLater`). The `Behavior` catches the height change and starts the animation. After the tick, the `Behavior` is disabled, but the running animation continues to completion (Qt docs: "Disabling a Behavior does not affect a running animation"):
```qml
Behavior on height {
    // Only animate the launcher→dock height shrink on close.
    // During open/content changes, height follows targetHeight via plain binding
    // (no double animation — see motion-and-shapes.md section 5.3).
    enabled: root._pendingClose

    NumberAnimation {
        duration: Theming.motionDurationDefaultSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: root._sizeCurve
    }
}
```

### 5.5 Implicit Spring Expansion on Open
> **RULE:** The bouncy expansion effect of the launcher is achieved by a delayed instant-height change intersecting with the ongoing translation curve, NOT by a dedicated `Behavior on height`.
*   **Pattern:** When the launcher opens, the drawer panel begins sliding up using `DefaultSpatial` (a mild spring to avoid a bottom-edge gap). Simultaneously, `Launcher.open()` calls `reset()`, instantly clearing content so `targetHeight` drops to 0. A fraction of a second later, `repopulateTimer` triggers, populating the entries. This instantly jumps `targetHeight` to its full value (~400px).
*   **Result:** Because the outer translation (`_revealTranslateY`) calculates its distance based on `Math.max(islandContainer.height, targetHeight)`, this sudden mid-animation height jump is instantly scaled by the remainder of the `DefaultSpatial` `revealProgress` curve. The math produces a violent upward spring effect automatically, combining the gentle initial slide with a snappy content expansion without double-animating.

### 5.6 `repopulateTimer` Drives the Expansion
*   The `repopulateTimer` in `LauncherContent.qml` is not just a loading delay—it is the explicit trigger for the open expansion. By allowing the content to rest at 0 height for ~50ms before populating, it guarantees the instant height jump occurs *during* the steepest part of the slide-up reveal, creating the signature bouncy feel.

### 5.7 Standalone Close Height Retention
*   **Problem:** On standalone launcher close, the active state goes from launcher to hidden (both launcher and dock inactive). The target height instantly jumps from launcher height (~400px) to `Theming.dockHeight` (52px). Because the slide-down distance `_revealTranslateY` depends on `maxHeight = Math.max(container.height, targetHeight)`, this instant height change reduces the translation distance mid-animation. As a result, the panel stops translating and fails to slide fully off-screen, or jumps/stutters.
*   **Pattern:** Track whether the launcher is specifically closing using a private `_closingLauncher` flag set in `onLauncherActiveChanged` when transitioning to an inactive dock (`_closingLauncher = !dockWidget.isActive`). In the `targetHeight` binding, if `_closingLauncher` is true and the slide-down is in progress (`revealProgress > 0`), return the launcher's open height. This ensures a stable slide-down translation. Once fully off-screen (`revealProgress === 0.0`), reset the flag to allow the default dock height behavior.

---

## 6. Connected Overlay Panels

The `MatusAnchoredOverlay` supports a `connectedMode` where the panel visually merges with the status bar instead of floating. This mode utilizes a specialized "Sliding Curtain" animation to create a seamless physical connection.

### 6.1 The Sliding Curtain Pattern
> **RULE:** Never translate (`y` animate) a connected panel to slide it open. Translating the panel physically detaches its top anchor points (the concave blobs) from the bar, leaving a visible gap during the animation.
*   **Pattern:** Instead of moving the panel, lock the container's Y-position (`animatedWrapper.y = 0`) so the top anchor remains perfectly glued to the bar. To create the slide effect, animate the container's `height` from `0` to `contentHeight`. 
*   Simultaneously, animate the inner content (`contentSlot.y`) from `-contentHeight` to `0` inside a clipped viewport. This creates the exact illusion of the content sliding down in sync with the growing bottom edge of the panel.

### 6.2 Smart Content Overshoot
*   **Problem:** If the base panel uses an overshoot curve (e.g., `motionCurveFastSpatial`), the panel's bottom edge will stretch downward, but if the content doesn't stretch with it, it looks detached. 
*   **Pattern:** Drive both the `animatedWrapper.height` and `contentSlot.y` using a single, unified `_contentSpatialProgress` value that employs a spatial spring (`motionCurveDefaultSpatial`). 
*   Because QML `NumberAnimation` naturally evaluates the bezier curve past `1.0` during a bounce, `animatedWrapper.height` natively stretches past `contentHeight`, and `contentSlot.y` natively pushes past `0`. The result is a heavy, bouncy bottom-edge snap (replicating the Drawer's expansion) while the top edge remains flawlessly locked to the bar without requiring complex overshoot offset calculations.

### 6.3 Connected Shadow Clipping
*   **Problem:** The `MultiEffect` shadow on `panelMaskShapes` is omnidirectional. In connected mode, the panel's top edge is glued to the bar. If the content window has 20px top padding (the standard shadow buffer), the upward shadow renders into that padding region — and since the content window is on `WlrLayershell.Overlay` (above the bar), the shadow paints **over** the bar surface.
*   **Rule:** In connected mode, the window top margin must be `barBottomY` (not `barBottomY - 20`) and `animatedWrapper.y` must be `0` (not `20`). This eliminates the top shadow buffer entirely — the Wayland surface clips the upward shadow at its boundary. Side and bottom shadows retain their 20px buffers from the x-offset and window height. Floating mode keeps full 20px padding on all sides.
