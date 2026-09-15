# UI Motion & Dynamic Shapes
`Keywords: animation, spatial, effects, spring, overshoot, duration, easing, curves, height animation, swipe buffer, hugging shape, PathCubic, detail expand, drawers, dock, launcher, reveal, animateHeight, asymmetric, close-only, ClippingRectangle, RoundCorner, MultiEffect, masking, shadow, wallpaper, parallax, latched pan, settle, overscan, cookie clock, FadeLoader, crossfade, morph, settings morph`

This document details the unified spring animation token system, layout height transition patterns, Wayland window sizing, and edge-hugging shape mathematics.

---

## 1. The Spring-Based Motion System

Matushell uses physics-based spring curves approximated via cubic bezier curves (`Easing.BezierSpline`). Timing is scaled globally by `MatusConfig.animation.speedScale` (50–200%).

### 1.1 Schemes (Product-Level)
*   **Expressive Scheme (`MatusConfig.animation.overshootEnabled = true`):** Spatial springs bounce past target values. Overshoot is scaled by `MatusConfig.animation.overshootStrength`.
*   **Standard Scheme (`MatusConfig.animation.overshootEnabled = false`):** Spatial springs ease smoothly into place with no bounce.
* *Note:* Effects curves (color, opacity) are identical in both schemes and never overshoot. Centered overlays use effects curves (with no overshoot) for all animations. Anchored overlays use spatial curves in both connected and floating modes.

### 1.2 Curve & Duration Pairings

| Category | Speed Case | Target Scale | Easing Curve Token | Duration Token (Base) |
|---|---|---|---|---|
| **Spatial** (Move, size) | **Fast** | Buttons, cards, tooltips | `MatusMotion.curveFastSpatial` | `MatusMotion.durationFastSpatial` (350ms) |
| | **Default** | Slide-in panels, modals | `MatusMotion.curveDefaultSpatial` | `MatusMotion.durationDefaultSpatial` (500ms) |
| | **Slow** | Compositor full-screen | `MatusMotion.curveSlowSpatial` | `MatusMotion.durationSlowSpatial` (650ms/750ms) |
| **Effects** (Color, opacity)| **Fast** | Micro-fades, hovers | `MatusMotion.curveFastEffects` | `MatusMotion.durationFastEffects` (150ms) |
| | **Default** | Scrims, panel fades | `MatusMotion.curveDefaultEffects` | `MatusMotion.durationDefaultEffects` (200ms) |
| | **Slow** | Slow background transitions| `MatusMotion.curveSlowEffects` | `MatusMotion.durationSlowEffects` (300ms) |

---

## 2. Transition Patterns & Window Boundaries

### 2.1 The Fixed-Surface Sizing Pattern
> **RULE:** Never resize a Wayland `PanelWindow` dynamically during an animation. Compositor-side window resizes are async and cause heavy jitter.
*   **Pattern:** Pre-size `PanelWindow.implicitHeight` to a static `_sessionMaxHeight` (max possible height the content will need during the active open session plus a transparent padding buffer). Animate the visual items *inside* this fixed window.

### 2.2 Transparent Overshoot Buffers
When Expressive Motion is active, scaling panels expand past `1.0` and clip against window boundaries. To prevent clipping:
1.  Increase the `PanelWindow` width/height by `MatusMotion.panelOvershootBuffer` (scales with overshoot strength, default 30px).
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
        duration: root._expanding ? MatusMotion.durationFastSpatial : MatusMotion.durationShort4
        easing.type: Easing.BezierSpline
        easing.bezierCurve: root._expanding ? MatusMotion.curveFastSpatial : MatusMotion.curveFastEffects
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
*   **Problem:** The expand leg of a crossfade uses a spatial spring curve (e.g. `MatusMotion.curveFastSpatial`, y-control-point ~1.67) which peaks ~15-20% past the target height, while the collapse leg uses a plain non-overshoot curve. During rapid reversal (user switches back mid-animation) both detail hosts can be non-zero simultaneously, so the total content height spikes above steady state and clips against the fixed `PanelWindow` boundary.
*   **Pattern:** Add a named overshoot-headroom property to `_sessionMaxHeight` so the intent is unmistakable. In `ControlCenter.qml` this is `_detailCrossOvershootBuffer: Theming.panelPaddingLg * 4`. Removing it is visible because the property goes unused.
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

> **Consumer note:** For full concaved silhouettes (body + concave flare fillets — bar waterdrop, drawer, dock preview, connected popouts) use `MatusConcavedCard` (`Components/Visual/MatusConcavedCard.qml`): one SDF shader draws the whole card, so no `ClippingRectangle`/`RoundCorner` pairing and no 1px seam overlaps are needed. `RoundCorner` remains for standalone concave corners (e.g. `ScreenCorners`). The raw path math below describes what the old `RoundCorner` pairing did internally.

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
readonly property real _bounceOffset: MatusConfig.animation.overshootEnabled
    ? overshoot * MatusMotion.panelOvershootOffset : 0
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

The Drawers content (`Modules/Drawers/DrawersContent.qml`) is a bottom-anchored drawer that hosts the Dock and Launcher widgets on the unified `matushell:shell` surface. The panel reveals and hides using a bottom-anchored "sliding curtain" clipping viewport. This section covers the animation architecture discovered and refined during the dock/launcher refactor.

### 5.1 Drawer Reveal & Geometry Curves
> **RULE:** Bottom drawer panels use clipping-based height reveal with a "sliding curtain" Y-position offset. Reveal progress rides `MatusAnim.SlowEffects` — the same token as the bar reveal (`BarContent`), so both surfaces rise with one curve/duration. The height pair is a uniform `MatusAnim.DefaultSpatial` in both files (it springs in the Expressive scheme — intentional, see §5.4); the width pair is an unconditional `MatusAnim.SlowEffects` (effects curves never overshoot, so no directional guard is needed).
*   **Pattern:** Reveal progress (`revealProgress` + the background's `drawerRevealProgress` mirror) is a single `MatusAnim { type: MatusAnim.SlowEffects }` in both `DrawersContent.qml` and `DrawerBackground.qml`. The height geometry pair (`drawerContent` height + the mirrored `drawerHeight` in `DrawerBackground`) is a uniform `MatusAnim.DefaultSpatial` — a content/background curve mismatch makes the content spill out of the background mid-morph, so the pair must stay identical. The width pair (`drawerViewport` width + mirrored `drawerWidth`) is a uniform `MatusAnim.SlowEffects`; earlier directional spring-suppression guards (effects-while-wide / effects-while-revealing) were removed as overcomplication.
*   **Animation settings:** Reveal rides `durationSlowEffects` (300ms, speed-scaled) and finishes before the 500ms `DefaultSpatial` height morph settles — flatten and tuck deliberately do NOT land together: the curtain is quick, the shape settles after. The viewport's overshoot buffer stays for the springing height morph (hidden travel for the Y-slide and the overshoot).

### 5.3 Single-Animation Height Chain
> **RULE:** The outer clip container must NOT have a height `Behavior`. The inner content (`drawerContent`) slides physically by keeping a constant Y-position offset relative to the viewport's top edge.
*   **Problem:** If the outer container has a Behavior on height, typing inside the launcher or morphing sizes would cause double animation and lag. Additionally, reading animated values across FBO boundaries introduces a 1-frame binding lag, causing content to temporarily spill out of the background card during overshoot.
*   **Pattern:** Expose the instant target dimensions (`targetWidth` and `targetHeight`) and the instant reveal target as `targetRevealProgress` to the drawer background. To prevent 1-frame binding lag, both `DrawersContent.qml` and `Modules/Drawers/DrawerBackground.qml` (hosted by `ShellBackgrounds`) run parallel, identical Behaviors (sharing the same duration and curves) driven by these target values. The outer clip container `drawerViewport` uses a plain computed binding `drawerContent.height + MatusMotion.panelOvershootBuffer` (no Behavior), and the inner `drawerContent` is positioned at `y: MatusMotion.panelOvershootBuffer + (drawerContent.height * (1 - revealProgress))`, causing it to physically slide up and down in sync with the viewport top. Only the inner `drawerContent` height Behavior is active. The background retracts via clip height — `(shapeHeight + bulgeSizeSm) * revealProgress` on a bottom-anchored scissor clip (`clip: true` — no layer/FBO; layer textures caused integer-snapping jitter) with the shape pinned to its bottom edge (the flipped mirror of the bar waterdrop's retract) — so visible background height tracks the content's `contentHeight * revealProgress` in lockstep.

### 5.4 Always-Enabled Height Animation
> **RULE:** The inner content height `Behavior` is always enabled to smoothly animate all transitions (open/close, morphs, and search filtering).
*   **Problem:** On state changes (dock ↔ launcher), `targetHeight` jumps instantly (e.g. from 52px to ~400px during open). Without animation, the panel snaps instantly while content is crossfading — visually jarring.
*   **Pattern:** Keep the height Behavior on `drawerContent` always active with a single token (`MatusAnim.DefaultSpatial`) — identical to the mirrored `drawerHeight` Behavior in `DrawerBackground`, so a springing content height and the background retract never desync.
*   **Springs are intentional:** The pair springs in the Expressive scheme. Earlier revisions carried a spring-suppression guard (effects curve while the reveal slide was in flight) because the old retract glued the rounding to the moving clip edge — overshoot sliced it early. The shape-pinned retract (§5.7) fixed that root cause, so the guard was removed as overcomplication; the only remaining invariant is the pair identity (same token in both files).
*   **Result:** A single, continuous, smooth transition on open, close, and search filtering with no layout discontinuities and no height/Y fight.

### 5.5 Synchronous Initial Open Population
> **RULE:** The open height transition from dock to launcher is animated smoothly by the always-enabled height `Behavior`, bypassing the repopulate delay.
*   **Pattern:** When the launcher opens, the content is populated immediately (`present()` → `launcherContent.reset()` runs synchronously in the same event-frame as `isOpen = true`, view search entries updated via the forced `refresh()`). This sets the `targetHeight` to the full launcher size from the very first frame.
*   **Result:** The `Behavior on height` animates a single, continuous, smooth expansion from dock height (52px) to full launcher height (~400px) with effects easing, avoiding any layout discontinuities or double height jumps.

### 5.7 Standalone Close = Dock Close (no height retention)
*   **History:** An earlier `closingLauncher` retention flag froze `targetHeight` at the launcher's open height during a standalone close (dock absent/inactive), so the hide rode only the background's flat clip retract — the launcher's rounded top was instantly replaced by a flat horizontal cut that slid down. The dock-enabled close looked completely different because it morphs the real height with its rounding intact.
*   **Rule:** Standalone close must take the same path as the dock close: `targetHeight` drops to `Theming.dockHeight` immediately and the height Behavior animates the real geometry down while `revealProgress` tucks the remaining sliver under. No Y-glitch: the slide offset consumes the *animated* `drawerContent.height`, which stays continuous.
*   **Shape-pinned retract (jelly flattening):** Where a retracting clip is used (dock smart-hide, reveal tails, waterdrop bar), pin the shape at full height inside the clip (`height: shapeHeight`, anchored to the screen edge) — shapes never move (see `DrawerBackground.drawerShapes`, `BarBackground.waterdropBarContent`). The traveling clip edge is the only animated geometry: it flattens the body first and slices the far-end rounding only in the final stretch, giving a jelly-flattening look instead of the old sheet-dismiss ride (where `Math.min(shapeHeight, clipHeight)` glued the rounding to the moving edge). The concave bridge fillets (`RoundCorner`) stay full-size and immobile — each sits in its own tiny clip window whose height is the clip edge's distance past the fillet's own anchor offset: `max(0, min(size, edgeDistance − offset))` (bar fillet offset = `topThickness − 1`; drawer fillet offset = `0`). No slack tuning — strict mask clipping. Never fade or shrink them — the cut must read as clipping.

---

## 6. Connected Overlay Panels

The `BarPopout` supports a `connectedMode` where the panel visually merges with the status bar instead of floating. This mode utilizes a specialized "Sliding Curtain" animation to create a seamless physical connection.

### 6.1 The Sliding Curtain Pattern
> **RULE:** Never translate (`y` animate) a connected panel to slide it open. Translating the panel physically detaches its top anchor points (the concave rounded corners) from the bar, leaving a visible gap during the animation.
*   **Pattern:** Instead of moving the panel, lock the container's Y-position (`animatedWrapper.y = 0`) so the top anchor remains perfectly glued to the bar. To create the slide effect, animate the container's `height` from `0` to `contentHeight`. 
*   Simultaneously, animate the inner content (`contentSlot.y`) from `-contentHeight` to `0` inside a clipped viewport. This creates the exact illusion of the content sliding down in sync with the growing bottom edge of the panel.

### 6.2 Smart Content Overshoot
*   **Problem:** If the base panel uses an overshoot curve (e.g., `MatusMotion.curveFastSpatial`), the panel's bottom edge will stretch downward, but if the content doesn't stretch with it, it looks detached. 
*   **Pattern:** Drive both the `animatedWrapper.height` and `contentSlot.y` using a single, unified `_contentSpatialProgress` value that employs a spatial spring (`MatusMotion.curveDefaultSpatial`). 
*   Because QML `NumberAnimation` naturally evaluates the bezier curve past `1.0` during a bounce, `animatedWrapper.height` natively stretches past `contentHeight`, and `contentSlot.y` natively pushes past `0`. The result is a heavy, bouncy bottom-edge snap (replicating the Drawer's expansion) while the top edge remains flawlessly locked to the bar without requiring complex overshoot offset calculations.
* *Note:* Both connected and floating modes share the same spatial-curve height-curtain animation (overshoot supported in both). The modes differ only in geometry and masking: connected locks `animatedWrapper.y = 0` to glue to the bar (no top shadow buffer, hugging mask shapes), while floating uses `y = 20` with full shadow padding and a rounded-rectangle background.

### 6.3 Connected Shadow Clipping
*   **Problem:** The `MultiEffect` shadow on `panelMaskShapes` is omnidirectional. In connected mode, the panel's top edge is glued to the bar. If the content window has 20px top padding (the standard shadow buffer), the upward shadow renders into that padding region — and since the content window is on `WlrLayershell.Overlay` (above the bar), the shadow paints **over** the bar surface.
*   **Rule:** In connected mode, the window top margin must be `barBottomY` (not `barBottomY - 20`) and `animatedWrapper.y` must be `0` (not `20`). This eliminates the top shadow buffer entirely — the Wayland surface clips the upward shadow at its boundary. Side and bottom shadows retain their 20px buffers from the x-offset and window height. Floating mode keeps full 20px padding on all sides.

---

## 7. Process-Level Scroll Tuning

> **RULE:** The wheel-flick deceleration knob lives in `shell.qml` as a `pragma Env` directive, not in `Theming.qml`. It is a Qt process env var, not a QML animation token.

*   **Directive:** `//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000` (`shell.qml:6`).
*   **Scope:** **Shell-wide** — affects *every* `Flickable` in the process (Control Center, Notifications, Media Player, Hub, bar lists, drawers), not just the surface it was added for. Qt's default is `1500`. The higher value makes wheel-flick scrolling come to rest faster (snappier stop, less coasting).
*   **Why a `pragma Env` and not a token:** `QT_QUICK_FLICKABLE_WHEEL_DECELERATION` must be set before the QML engine boots; it cannot be read from a runtime QML property. The `//@` form lets Quickshell apply it on reload.
*   **Tuning:** If a panel feels like it stops too abruptly (or coasts too long) after a mouse-wheel flick, this is the single knob. Changing it retunes all panels simultaneously — there is no per-Flickable override via this env var.

---

## 8. Wallpaper Parallax

`WallpaperContent.qml` pans an oversized wallpaper container (`width/height = screen * parallaxZoom`) across its overscan slack as the user switches workspaces or opens foreground panels. All pan motion is expressed as **fractions (0–1)** of the slack, never pixels — fraction space stays zoom-independent and clamps naturally at the image edges.

### 8.1 Fixed Workspace Chunk
*   **Rule:** The workspace→fraction mapping uses a fixed `parallaxChunkSize` (10), deliberately **decoupled** from the MaterialWorkspaces pager (which wraps at 6). Deriving the total from live workspace/window state makes the pan target jump on window events; a fixed count keeps the step stable regardless of how many workspaces exist.
*   Per-screen workspace id comes from `Hyprland.monitorFor(modelData)?.activeWorkspace?.id`, with special/negative ids clamped to position 0.

### 8.2 Latched Pan Fractions
> **RULE:** Pan fractions are seeded by a binding once at creation, then written **only** by the `onParallaxNudge*Changed` / `onParallaxWorkspaceFractionChanged` handlers. Never leave them on a live binding.
*   **Why:** The settle classification (below) must be decided *before* the pan target moves. On a live binding, QML gives no ordering guarantee between the fraction binding re-evaluating (which starts the Behavior animation) and the handler running (which classifies the motion) — the animation can start with the wrong duration.
*   The handlers recompute the same expression the seed binding used, so the latch is a write-ordering device, not extra logic.

### 8.3 Settle Classification (Per-Axis)
*   **Rule:** A *decrease* in nudge magnitude means release (popout/launcher closing) → animate over the longer `parallaxSettleDuration` (900ms × `MatusConfig.animation.speedScale`); an increase/equal nudge or a workspace switch keeps the regular `MatusMotion.durationLong4` pan.
*   **Per-axis flags are mandatory** (`parallaxSettlingX` / `parallaxSettlingY`): a side popout can be swapped for a middle one synchronously (`BarPopout.qml` closes the old and opens the new in the same turn), changing X and Y together — a single shared flag gets overwritten by whichever handler runs last and mis-times the other axis's animation.
*   `parallaxPrevNudgeX/Y` are seeded in `Component.onCompleted` so a wallpaper window spawned while a popout is already open (monitor hotplug) doesn't misclassify its first close.

### 8.4 Non-Overshoot Curves + Snap Toggle
*   **Rule:** Pan `Behavior`s use `MatusMotion.curveStandardDecel` — never an overshoot/spring curve. An overshoot pans past the overscan slack and reveals the wallpaper edge (base color) at the screen border.
*   The `Behavior`s are `enabled: parallaxActive`, so toggling the feature snaps the container back to fill instantly instead of animating a zoom-out.

### 8.5 Bar-Screen Nudge Gating
*   `MatusOverlays.activeOverlay` and `drawersContent` are global singletons, but the unified shell hosts popouts and the launcher **only on the bar screen**. The nudge terms are therefore gated by `parallaxIsBarScreen: MatusOverlays.barContent?.screen === modelData` — without this gate, opening a popout nudges every monitor's wallpaper.
*   **Engagement timing:** the nudge follows the overlay's *logical* open state (`activeOverlay.isOpen`), not the registry slot's lifetime. The slot survives until `finishSlide()` because the popout background still needs it through the close animation — keying the nudge off the slot would delay the wallpaper settle until the panel has fully disappeared, while opening engages the nudge instantly. `isOpen` flips at close-start, so the settle runs concurrently with the panel sliding away (the launcher path already works this way: `launcherActive` reads `launcherLoader.item.isOpen` directly).
*   Overlay nudges are one *half workspace-step* (`1 / (parallaxChunkSize - 1) / 2` in fraction space), computed zoom-independently; direction follows the depth rule (wallpaper shifts opposite to the panel's entry edge, from the centered 0.5 Y baseline).

### 8.6 Extra Zoom Option
*   `MatusConfig.wallpaper.parallaxExtraZoom` scales the wallpaper container (center origin) while the **launcher** is open (bar screen only), zooming in on top of the pan nudge (studied from pedro's launcher wallpaper zoom). Amount comes from `parallaxExtraZoomAmount` (default 1.05, Hub slider 1–10%). The middle popout was deliberately excluded — zooming there felt odd with the centered modal layout.
*   It animates the single `scale` property, never `width`/`height`: a size animation re-derives `x`/`y` every frame, restarting the pan Behaviors continuously so the pan visibly chases the zoom (staggered instead of seamless). It lives entirely under `parallaxActive` — no parallax, no animated zoom.

---

## 9. Cookie Clock Setting Morphs

The cookie clock (`Modules/Background/BackgroundWidgets/Clock/CookieClock.qml`) morphs every setting change end4-style: **purely declarative Behaviors for geometry, shape, and fades** — the ambient-rotation toggle is the one deliberate imperative config-change handler (it owns the spin/settle animation control). All other config writes re-evaluate bindings; Behaviors do the rest. Studied from pctrade/end4-pC (`ShapeCanvas` + `FadeLoader` + geometry `Behavior`s).

### 9.1 The Three Mechanisms (and when to use each)
*   **Shape morph** — comes free from the M3Shapes plugin's built-in 350ms M3 morph (`MaterialShape.shape` write). end4 hand-rolls the same spec (Canvas + JS polygon `Morph`, 350ms fast-spatial); do NOT port it.
*   **Show/hide → opacity fade.** The `FadeGroup` inline component is the end4 `FadeLoader` pattern: `opacity: shown ? 1 : 0`, `visible: opacity > 0`, `MatusAnim.DefaultEffects` (200ms — identical bezier to end4's `elementMoveFast`). Used for hands (`shown: hand.style !== "hide"`), date indicator, and crossfading dial-mark/date style groups (constant `model:`s — never `model: active ? N : 0`, that destroys items before they can fade).
*   **Style switch → geometry morph.** Hand rects animate `x`/`height`/`width`/`scale` with the `MorphAnim` inline component (300ms `curveEmphasized` — end4's `elementResize`). Hour fill↔hollow is **not** a crossfade: one border-always rect (border color = hand color, so it's invisible when filled) whose fill alpha (`fillColorAlpha`) fades 0↔1. Classic minute hand is end4's flat bar: width 5, `radius: height / 2`, x shifted −15 so the tail extends past the pivot.

### 9.2 Gotchas
*   Centered floating content (`TimeColumn`) can't sit inside a zero-size `FadeGroup` (`anchors.centerIn` collapses); apply the fade triple inline on the item itself and drive the end4 zoom-settle off opacity: `scale: 1.4 - 0.4 * opacity` (grow away on fade-out, shrink in on fade-in).
*   Convention linter: plain bindings (e.g. `rotation:`) must be declared before `Behavior` blocks (child objects) — see section-order rule in the refactor-readability skill.
