## Panel Swipe Buffer

Guidance for padding panel surfaces when expressive motion or large drag offsets can push content outside its normal bounds.

### When to use

- A `PanelWindow` or popup scales past `1.0` (overshoot) and clips against its surface
- A draggable panel can move beyond its normal bounds (e.g. swipe-left dismissal)
- Any panel with `transformOrigin` not centered (TopRight, TopLeft) and overshoot enabled

### Core rule

Always allocate **invisible surface padding** beyond the content size and align the visible content to the correct edge. This keeps the visual bounds stable while allowing overshoot/drag to happen off-screen without clipping.

### Standard overshoot buffer

Use the existing buffer token when overshoot is enabled:

- `Theming.panelOvershootBuffer` (scales with `MatusConfig.animOvershootStrength`)

**Pattern:**

1. Increase `PanelWindow.implicitWidth/implicitHeight` by the buffer amount
2. Increase container `width/height` by the same amount
3. Shift the visible content by the buffer amount to keep the right/top edges aligned

This is the pattern used by Control Center and Notification Panel.

### Asymmetric buffer for swipeable popups

Swipeable notification popups need **more left padding** because the card can be dragged far left while fading out. The buffer must cover the full travel so the card does not clip before it becomes invisible.

**Pattern used in `NotificationPopup.qml`:**

```qml
readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
// Extra left buffer prevents clipping when swiping far left (fade-to-invisible).
// Using cardWidth ensures the card can travel almost fully off-screen without clipping.
readonly property int _leftSwipeBuffer: Math.max(_overshootBuffer * 4, cardWidth)
readonly property int _rightSwipeBuffer: _overshootBuffer

implicitWidth: cardWidth + _leftSwipeBuffer + _rightSwipeBuffer
contentItem.width: cardWidth + _leftSwipeBuffer + _rightSwipeBuffer
contentCard.x: _leftSwipeBuffer

WlrLayershell.margins.left = screenW - cardWidth - barPadding - _leftSwipeBuffer
```

**Why asymmetry:**

- Right side only needs standard overshoot padding for scale bounce
- Left side must accommodate large swipe distance until opacity reaches ~0

### Notes

- Always keep visual alignment stable (right edge stays pinned)
- Buffers should be invisible — do not change visible size or layout metrics
- If content still clips, increase the relevant buffer (usually the swipe direction)
