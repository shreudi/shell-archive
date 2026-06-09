## Panel Height Animation and Layout

Patterns for QML PanelWindow height management, animated content resize, and layout in Wayland compositors. This doc focuses specifically on height-based animations (detail expansion, panel content resize). For the global animation token system (easing curves, durations, overshoot), see `docs/global-animation.md`.

### When to read this doc

- Building any panel that expands/collapses content (Control Center, Settings, notifications)
- Adding detail expansion to a section (network detail, bluetooth detail, audio mixer)
- Animating a Rectangle or Item that clips its children
- Using Loaders that load/unload content during height animations
- Debugging jitter, bounce, or desync during panel animations
- Debugging content being clipped at the bottom of a container

---

### 1. Fixed-surface pattern

**Problem:** Wayland compositor surface resize is asynchronous. When a PanelWindow resizes on every animation frame, the compositor acknowledges the new size one frame later, causing visible jitter between the content and the window surface.

**Solution:** Pre-size the PanelWindow to its max needed height when the panel opens. Never resize the surface during animations. Only animate content *inside* the fixed surface.

**How:**
- Set `PanelWindow.implicitHeight` to a pre-computed `_sessionMaxHeight` when the panel opens
- `_sessionMaxHeight` = max possible content height the panel will ever need in this session
- Animate inner elements (Rectangle height, Item height) — never the PanelWindow itself
- The PanelWindow stays at a constant size for the entire open session

**Example:** Control Center sets `_sessionMaxHeight = collapsedHeight + maxDetailHeight` on `open()`. All expand/collapse animations happen inside a fixed-size surface.

**Surface buffer:** Always add a small buffer to `_sessionMaxHeight` beyond the max expected content rect height. This prevents the content rect's bottom border from being clipped by the PanelWindow surface edge. A buffer of `popupPadding` (14px) is sufficient — the extra space is transparent and invisible.

**Overshoot buffer (only when `MatusConfig.animOvershootEnabled`):** When overshoot is enabled, the content rect scales past 1.0 during the bounce, extending beyond its normal bounds on the side opposite the `transformOrigin`. The buffer size is computed as `Theming.panelOvershootBuffer` (scales with `animOvershootStrength`, default 30px at 100%). To prevent clipping:

The buffer placement depends on which bar section the panel's toggle widget occupies (see `docs/bar.md` section 4):

| Section | Buffer placement | `contentRect.x` | `transformOrigin` | Window width |
|---------|-----------------|-----------------|-------------------|--------------|
| Right   | LEFT of visible content | `_overshootBuffer` | `Item.TopRight` | `panelWidth + buffer` |
| Left    | RIGHT of visible content | `0` | `Item.TopLeft` | `panelWidth + buffer` |
| Middle  | BOTH sides | `_overshootBuffer` | `Item.Top` | `panelWidth + buffer * 2` |

Implementation pattern in each panel (ControlCenter, NotificationPanel):

```qml
property string _anchorSection: "right"  // set in open() via getSectionForWidget()

readonly property int _effectiveOvershoot: _anchorSection === "middle"
    ? _overshootBuffer * 2 : _overshootBuffer
readonly property int _contentX: _anchorSection === "right" || _anchorSection === "middle"
    ? _overshootBuffer : 0
readonly property int _transformOrigin: _anchorSection === "right"
    ? Item.TopRight : _anchorSection === "left" ? Item.TopLeft : Item.Top
```

1. Set `_anchorSection` from `barWindow.getSectionForWidget("...")` in `open()`
2. Widen the `PanelWindow` surface by `_effectiveOvershoot`
3. Set `contentRect.x = _contentX` and `contentRect.transformOrigin = _transformOrigin`
4. Call `barWindow.getSectionAnchorX(_anchorSection, panelWidth, overshootBuffer)` to get the correct `WlrLayershell.margins.left` — the function already accounts for the buffer placement per section

The buffer scales with overshoot strength — higher strength means more bounce, so more buffer is needed.

---

### 2. Swipe buffer (notification popups)

**Problem:** Swipeable popups can move far left while fading out. The default overshoot buffer only covers scale bounce, so the card clips before it becomes invisible.

**Solution:** Add a dedicated **swipe buffer** that extends the surface to the left and keeps the right edge aligned. This is separate from overshoot and can be much larger (up to the card width).

See: `docs/panel-swipe-buffer.md` for the full pattern and rationale.

---

### 3. Single animation source

**Problem:** When a clipping container and its child both animate their heights independently, they desync by at least one frame. The content moves, but the clip rectangle lags behind (or vice versa), creating visible lag.

**Solution:** Only one thing animates — the innermost element. Everything else follows via direct bindings.

**How:**
- The innermost animated element (e.g. `MatusDetailHost`) drives its own height via `Behavior on height`
- The clipping container reads `childImplicitHeight` (or `childImplicitHeight + padding`) as a plain binding — no `Behavior`, no `NumberAnimation`
- The QML layout engine reflows siblings every frame as the animated element changes, keeping everything in sync automatically

**Example:** `MatusDetailHost` animates from `0` to `detailHeight`. The parent `contentRect.height` binds directly to `contentInner.implicitHeight + padding * 2`. No second animation needed.

---

### 4. Padding inclusion rule

**Problem:** A Rectangle clips a Column that uses `anchors.fill: parent` with `anchors.margins`. If the Rectangle's height equals the Column's `implicitHeight` (without padding), the Column is always 2×padding pixels too short. Bottom content gets clipped.

**Solution:** The clipping container's height must include the padding on both sides.

**The correct chain:**
```
Rectangle.height = Column.implicitHeight + topPadding + bottomPadding
Column.height (via anchors.fill) = Rectangle.height - topPadding - bottomPadding
                                    = Column.implicitHeight  (exact fit)
```

**Applies whenever:**
- A Rectangle (or any Item with `clip: true`) wraps a Column
- The Column uses `anchors.fill: parent` with `anchors.margins`
- The Rectangle's height is driven by the Column's content size

---

### 5. Retained state for animated loaders

**Problem:** When a Loader unloads its content the instant the section changes (e.g. user closes a detail panel), the content disappears immediately even though a collapse animation is still running. The user sees an empty rectangle shrinking.

**Solution:** Keep the Loader active during the collapse animation using a retained section string that only clears when the animation finishes.

**How:**
- `_retainedSection` is set to the current section when it becomes active
- `_retainedSection` only clears when `height <= 0.5` (collapse animation finished)
- Loader stays `active` while `_retainedSection !== ""`
- This lets the content render its final frames as it collapses

**Example:** `MatusDetailHost` in `Components/MatusDetailHost.qml` implements this pattern.

---

### 6. Motion curve tokens and durations

For height-based animations (detail expansion/collapse), use motion curve tokens from `Core/Theming.qml`. See `docs/global-animation.md` for the full token system reference.

**Expand vs collapse:** Use **Spatial** motion curves for expand (overshoots upward, natural bounce). Use **Effects** motion curves for collapse (no overshoot below 0, clean exit). Collapse should use a shorter duration than expand for snappy dismissal.

**Why different curves for collapse:** A spatial motion curve overshoots the target value. For collapse (height → 0), this would push height below 0, which QML clamps. The overshoot phase is invisible but the settle phase still runs, making the animation feel like it finishes early with a dead pause. Effects curves don't overshoot, so collapse reaches 0 cleanly. This also prevents "double bounce" when switching between sections — only the expanding section bounces, the collapsing one exits smoothly.

**Direction tracking:** Use a `_expanding` property set in `onExpandedChanged` (or `on_IsActiveChanged`) to capture direction before the height binding re-evaluates. The Behavior reads `_expanding` to select the correct motion curve and duration.

**Recommended tokens for detail host expand/collapse:**
- Expand: `motionCurveFastSpatial` + `motionDurationFastSpatial` (350ms)
- Collapse: `motionCurveFastEffects` + `plainDurationShort4` (200ms)

**Recommended tokens for card container transform (NotificationCard):**
- Expand: `motionCurveFastSpatial` + `motionDurationFastSpatial` (350ms)
- Collapse: `motionCurveFastEffects` + `plainDurationShort4` (200ms)

**Important:** When multiple properties animate in the same visual chain, use identical timing on all of them. Different durations on the same visual chain cause desync.

---

### 7. Crossfading same-height sections

**Problem:** When switching between two detail panels (e.g. wifi detail open → user taps bluetooth), you need the old panel to collapse and the new one to expand without content below jumping around.

**Solution:** Place all detail hosts for the same area inside a single Column. When both have the same height, one shrinks while the other grows — the total Column height stays near-constant, so items below don't shift.

**How:**
- Use separate `MatusDetailHost` instances for each section in the same Column
- When sections have equal `detailHeight`, the crossfade is seamless
- When sections have different heights, the single-animation-source pattern (rule 2) keeps the container in sync
- Pass the centralized `_detailHeightForSection(section)` function down to section components so each DetailHost gets the correct per-section height instead of a flat default value

---

### 8. Circular dependency avoidance

**Problem:** Making `item.implicitHeight` read from a property that depends on `item.height` (or its parent's height) creates a circular binding loop. QML resolves this with stale values — the first read captures the property's default instead of its actual value, causing incorrect heights.

**Solution:** Always compute implicit height from leaf children upward. Never read back from a property that depends on the result.

**Correct:**
```qml
implicitHeight: contentInner.implicitHeight + padding * 2
```

**Incorrect:**
```qml
implicitHeight: contentRect.height  // contentRect.height depends on this property!
```

**Symptoms of circular dependencies:**
- Height is stuck at the initial default value
- First open shows wrong size, subsequent opens are correct
- Height updates are one frame delayed
- Unpredictable behavior during animations

---

### 9. Deferred Layout in Invisible Windows

**Problem:** In QML, visual layout containers (such as `Column`, `ColumnLayout`, and repeaters) inside an invisible window (`visible: false`) do not calculate or update their `implicitHeight` values. This specifically becomes an issue when a user changes scaling or spacing settings while the panel window is closed (invisible). If you read `implicitHeight` immediately before making the window visible (e.g., inside `open()`), it returns a stale height from before the scale adjustment. Once the window becomes visible, QML runs the layout pass and updates the height, but any imperative assignments done in `open()` are locked, causing clipping on the first open. Subsequent opens work fine because the layout has already run while visible.

**The QML `Binding` Trap:** Using a QML `Binding` element with a `when` condition (e.g., `when: root.expandedSection === ""`) to update height will cause QML to **restore** the property to its pre-binding default when the condition becomes false (when expanding a detail section). This shrinks the window surface and clips the expanded contents.

**Solution:** Keep the baseline imperative capture in `open()`, make `_sessionMaxHeight` a read-only property binding, and use a `Connections` block combined with a `Timer` to debounce the layout changes. Debouncing is critical because during collapse animations, `implicitHeight` changes on every frame; updating the properties immediately would force the window surface to resize continuously, causing compositor resize stutter (Section 1). The timer ensures the window only resizes in a single step after the layout has settled:

```qml
    Connections {
        function onImplicitHeightChanged() {
            if (root.expandedSection === "") {
                heightUpdateTimer.restart();
            }
        }

        target: contentLoader.item ? contentLoader.item : null
        ignoreUnknownSignals: true
    }

    Timer {
        id: heightUpdateTimer

        interval: 200 // matches the detail collapse duration (200ms)
        repeat: false
        onTriggered: {
            if (root.expandedSection === "" && contentLoader.item) {
                root._collapsedContentHeight = contentLoader.item.implicitHeight;
            }
        }
    }
}

---

### 10. List Delegate Height Animations & Binding Loop Prevention

**Problem:** In list views (like `NotificationPanel`'s history list), individual delegates (`NotificationCard`) need to dynamically expand and collapse to show extra content (body text, action buttons) in response to click events. Using a top-level `ColumnLayout` inside the delegate whose height is bound to its children's height causes the QML Layouts engine to recalculate layout dimensions in reverse, triggering infinite height binding loop warnings (`Binding loop detected for property "height"`).

**Solution:** Avoid using `ColumnLayout` as the top-level card layout when a parent's height is derived from its kids' heights. Instead, use a standard QML `Column`. Standard columns position items sequentially downwards without back-propagating height constraints, which completely resolves binding loops.

**Pattern (The Sliding Curtain Viewport):**
1. Bind the root card `implicitHeight` / `height` directly to the `Column`'s `implicitHeight` plus symmetric padding.
2. Wrap the expanding details (body text, action buttons) in an `Item` (`detailContainer`) acting as the viewport:
   * Width: `parent.width`
   * Height: `root.expanded ? root._detailContentHeight : 0`
   * Clip: `true`
   * `Behavior on height`: Animates only this viewport container's height.
3. Place a standard `Column` (`detailLayout`) inside the viewport item to act as the stable child. The `implicitHeight` of this column determines the exact pixel height (`root._detailContentHeight = detailLayout.implicitHeight`), preventing squishing or layout reflow during animation.
4. Position elements inside the stable child using explicit offsets (`x` properties) instead of `Layout.leftMargin` properties.

**Example implementation in `NotificationCard.qml`:**
```qml
Item {
    id: root

    property bool expanded: false
    readonly property real _detailContentHeight: detailLayout.implicitHeight

    // Card height reactively follows the detail container's height
    height: contentLayout.implicitHeight + Theming.spacing * 2
    clip: true

    Rectangle {
        id: contentCard
        anchors.fill: parent

        Column {
            id: contentLayout
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Theming.spacing
            spacing: 0

            RowLayout {
                id: headerRow
                width: parent.width
                // header row content (icon, title, close)
            }

            // Viewing curtain - animates height
            Item {
                id: detailContainer
                width: parent.width
                height: root.expanded ? root._detailContentHeight : 0
                clip: true

                Behavior on height {
                    NumberAnimation {
                        duration: root._expanding ? Theming.motionDurationFastSpatial : Theming.plainDurationShort4
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: root._expanding ? Theming.motionCurveFastSpatial : Theming.motionCurveFastEffects
                    }
                }

                // Stable layout - height does not squish
                Column {
                    id: detailLayout
                    width: parent.width
                    spacing: Theming.spacing

                    Text {
                        id: bodyText
                        x: Theming.iconCircleSize + Theming.spacingMd
                        width: parent.width - x
                        // body content
                    }

                    NotificationActions {
                        x: Theming.iconCircleSize + Theming.spacingMd
                        width: parent.width - x
                        // action buttons
                    }
                }
            }
        }
    }
}
```
        }
    }
```

Implementation reference: `Modules/ControlCenter/ControlCenter.qml`.
