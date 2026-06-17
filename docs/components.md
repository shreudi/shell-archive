## Shared Components

### When to read this doc

- Using an existing component and need to know its API
- Deciding whether to extract a new shared component or keep UI module-local
- Understanding what building blocks are available before building new UI

### M3 Visual Design Rules

Components follow Material 3 Expressive design principles:

- **No borders** — M3 components use clean color separation instead of borders. Visual hierarchy comes from the surface color tier system (`surfaceContainer` → `surfaceContainerHigh` → `surfaceContainerHighest`).
- **Border exceptions** — Text inputs retain borders for clear input boundaries.
- **Active/connected state** — Uses background color shift to `primaryContainer` instead of border highlights.
- **All tokens are scalable** — Font sizes, spacing, radius, and padding respond to user scale settings. See `docs/design-tokens.md` for the full token system.

---

### Component API Reference

Components are listed in rough order of usage frequency. All are imported via `import qs.Components`.

#### MatusBarWidget

Base `MouseArea` + `MatusTooltip` wrapper. All bar widgets use this as their root element. It provides built-in hover handling, click forwarding, and tooltip wiring so individual bar widgets don't need to manage any of that themselves.

#### MatusButton

General-purpose icon + text button with active state. Use for action buttons in panels, quick actions, and dialogs. It manages and animates its own `implicitWidth` smoothly when content changes (like toggling an icon on loading/submission states).

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `iconName` | `string` | `""` | Material Symbols icon name |
| `text` | `string` | `""` | Label text |
| `active` | `bool` | `false` | When `true`, uses primary container colors |
| `showIcon` | `bool` | `true` | Show/hide the icon |
| `showText` | `bool` | `true` | Show/hide the label |
| `textAlignment` | `int` | `Text.AlignLeft` | Label horizontal alignment (`Text.AlignLeft`, `Text.AlignHCenter`, `Text.AlignRight`) |
| `buttonHeight` | `real` | `40` | Button height (via `implicitHeight`) |
| `customColor` | `var` | `null` | Custom background override color |
| `customTextColor` | `var` | `null` | Custom text/icon override color |
| `animateIconRotation` | `bool` | `false` | Enable infinite rotation animation on the icon (for spinners) |

| Signal | Description |
|--------|-------------|
| `clicked()` | Emitted on click |

The button does not set `Layout.fillWidth` — the caller controls sizing. Use `Layout.fillWidth: true` in layouts where the button should expand. If placed inside standard layouts, it automatically wraps and aligns to `implicitWidth` (which dynamically matches the text and icon width).

**Evenly distributing space:** When placing multiple buttons side-by-side inside a `RowLayout` and they need to have exactly equal/even widths, set `Layout.preferredWidth: 1` in addition to `Layout.fillWidth: true` to prevent the layout from sizing them proportionally based on their varying text lengths.

```qml
MatusButton {
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    iconName: "settings"
    text: "Settings"
    onClicked: openSettings()
}

MatusButton {
    Layout.fillWidth: true
    Layout.preferredWidth: 1
    iconName: activeService ? "check" : "close"
    text: "Toggle"
    active: activeService
    textAlignment: Text.AlignHCenter
    onClicked: activeService.toggle()
}
```

#### MatusConfirmPopup

Unified, highly configurable modal dialog overlay. Supports optional text input fields, password echo modes, cancel buttons, loading spinner actions, custom confirmation color schemes, and full panel transparency configurations. Automatically adjusts its height to match child layout elements, preventing content overflow. Extends `Item` as a container wrapping a Wayland `PanelWindow`.

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `barWindow` | `var` | `null` | Reference to the bar window (for screen mappings) |
| `isOpen` | `bool` | `false` | Modal open visibility state |
| `title` | `string` | `""` | Main header title |
| `subtitle` | `string` | `""` | Subtitle |
| `description` | `string` | `""` | Informational description |
| `confirmLabel` | `string` | `"Confirm"` | Text on the confirm button |
| `cancelLabel` | `string` | `"Cancel"` | Text on the cancel button |
| `showCancel` | `bool` | `true` | Show/hide cancel action |
| `showConfirm` | `bool` | `true` | Show/hide confirm action |
| `confirmColor` | `color` | `Theming.primary` | Background color for confirm button |
| `confirmTextColor` | `color` | `Theming.primaryOn` | Text/icon color for confirm button |
| `confirmEnabled` | `bool` | `true` | Interactive state of the confirm button |
| `isSubmitting` | `bool` | `false` | Show button loading spinner and block layout inputs |
| `errorMessage` | `string` | `""` | Custom error message text |
| `showInput` | `bool` | `false` | Show/hide text input field |
| `inputLabel` | `string` | `""` | Input field label |
| `inputText` | `string` | `""` | Current text value in the input field |
| `inputPasswordToggle` | `bool` | `false` | Show/hide password visibility eye toggle icon |
| `inputPasswordVisible`| `bool` | `false` | Toggle plaintext password visibility |
| `inputEchoMode` | `int` | `TextInput.Password` / `Normal` | Echo display style |
| `modalWidth` | `int` | `400` | Width of the dialog card |
| `closeOnConfirm` | `bool` | `true` | Auto-close the popup immediately on confirm |

| Signal | Description |
|--------|-------------|
| `confirmed()` | Emitted when the confirm button is clicked or return key is pressed in input |
| `cancelled()` | Emitted when cancel is clicked, background clicked, or ESC is pressed |

| Function | Description |
|----------|-------------|
| `show(string title, string subtitle, string description, string btnLabel)` | Renders and displays the modal window |
| `close()` | Dismisses and hides the modal window |
| `forceFocusInput()` | Focuses the input text field (useful for passwords) |

```qml
// Simple confirmation dialog
MatusConfirmPopup {
    id: confirmPopup
    barWindow: root.barWindow
    confirmColor: Theming.error
    confirmTextColor: Theming.errorOn
    onConfirmed: deleteItem()
}

// Text input connection dialog
MatusConfirmPopup {
    id: wifiPasswordPopup
    barWindow: root.barWindow
    showInput: true
    inputPasswordToggle: true
    confirmColor: Theming.primary
    confirmTextColor: Theming.primaryOn
    title: "Wi-Fi Password"
    subtitle: root.ssid
    inputLabel: "Password"
    confirmLabel: isSubmitting ? "Connecting..." : "Connect"
    confirmEnabled: inputText.length > 0 && !isSubmitting
    closeOnConfirm: false

    onConfirmed: {
        isSubmitting = true;
        MatusServices.MatusNetworkService.connectToWifi(root.ssid, inputText, root.bssid);
    }
}
```

#### MatusIconButton

Icon-only button, used for compact bar widgets and inline actions. Same ripple effect as `MatusButton`.

#### MatusToggleSwitch

Animated toggle switch, used in settings rows and control rows.

#### MatusSettingsRow

Icon + title/subtitle row with a right-side content slot. Used in the Settings panel.

#### MatusControlRow

Toggle + expandable detail row. Used in the Control Center for audio/network/bluetooth sections.

#### MatusSlider

M3 Android-style slider primitive. Based on `T.Slider` from `QtQuick.Templates` with a thin vertical thumb, two-part track (filled + empty with asymmetric rounded ends), and optional floating track icon.

**Variants** — each variant defines a track height, handle size, shape, and icon sizing:

| Variant | Track (px × padMult) | Handle (px × padMult) | Shape | Use case |
|---------|---------------------|----------------------|-------|----------|
| `XXS` | 10 | 18 | radiusSm | Settings panel sliders (compact rows) |
| `XS` | 16 | 28 | radiusSm | Small standalone sliders |
| `S` | 24 | 36 | radiusSm | Default standalone sliders |
| `M` | 36 | 44 | radius | Control Center media sliders (large) |

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `variant` | `enum` | `S` | Size variant (see table above) |
| `active` | `bool` | `true` | When `true`, uses primary colors; when `false`, outlineVariant |
| `icon` | `string` | `""` | Material Symbol for the track icon |
| `iconMode` | `enum` | `None` | Icon placement: `None` (no track icon), `Inset` (pinned at track start) |
| `iconClickable` | `bool` | `false` | Enable click on the track icon |
| `from` | `real` | `0` | Minimum value (inherited from `T.Slider`) |
| `to` | `real` | `100` | Maximum value (inherited from `T.Slider`) |
| `value` | `real` | `0` | Current value (inherited from `T.Slider`) |
| `stepSize` | `real` | `0` | Value snap step (inherited from `T.Slider`) |
| `enabled` | `bool` | `true` | Interactive state (inherited from `T.Slider`) |
| `pressed` | `bool` | `false` | Whether the user is pressing (inherited from `T.Slider`) |
| `horizontal` | `bool` | `true` | Orientation (inherited from `T.Slider`) |

| Signal | Description |
|--------|-------------|
| `iconClicked()` | Emitted when the track icon is clicked (requires `iconClickable`) |
| `moved()` | Emitted when the slider is interactively moved (inherited from `T.Slider`) |

**Visual details:**
- Track: two rectangles — filled (primary) and empty (surfaceContainerHighest) — with asymmetric rounded ends
- Handle: thin vertical bar (3–4px resting, 2px pressed) with animated width on press/release
- Position: animated on release using `plainDurationMedium1` + `plainEasingStandardDecel`
- Track icon (Inset mode): pinned at track start, color transitions from dim to bright based on `visualPosition`
- All dimensions scale with `paddingMultiplier`; all radii use `Theming.radius*` tokens
- Colors: disabled state uses `outlineVariant` + `opacityDisabled`

```qml
MatusSlider {
    Layout.fillWidth: true
    variant: MatusSlider.Variant.XXS
    from: 0
    to: 100
    value: currentVolume
    active: !muted
    onMoved: audioService.setVolume(Math.round(value))
}
```

#### MatusSliderRow

Label + slider + icon row. Uses `MatusSlider` internally. Used for numeric settings (volume, brightness, timeouts) in both the Control Center and Settings panel.

**Row height** is determined by `mode` and (for Compact mode) `sliderVariant`:

| Mode | Height source | Value (px × padMult) | Used by |
|------|--------------|---------------------|----------|
| Compact | variant-aware `_compactHeight` | XXS=40, XS=44, S=52, M=56 | CC media sliders |
| Title | `Theming.rowHeightSliderTall` | 60 | Settings (NightLight, Idle) |
| TitleSubtitle | `Theming.rowHeightSliderXtall` | 82 | Settings (Appearance, Animation) |

Compact mode rows are variant-aware because the slider IS the row (no text overhead). Title and TitleSubtitle modes use fixed tokens because text content dominates the height regardless of slider size.

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `title` | `string` | `""` | Row title |
| `subtitle` | `string` | `""` | Row subtitle |
| `mode` | `enum` | `TitleSubtitle` | Row layout mode: `Compact` (no labels), `Title` (title only), `TitleSubtitle` (title + subtitle) |
| `iconName` | `string` | `""` | Material Symbol for the left icon circle |
| `value` | `int` | `0` | Current slider value |
| `minValue` | `int` | `0` | Minimum slider value |
| `maxValue` | `int` | `100` | Maximum slider value |
| `sliderEnabled` | `bool` | `true` | Interactive state |
| `active` | `bool` | `true` | Visual active state (icon circle + track color) |
| `unit` | `string` | `""` | Value suffix (e.g. `"% "`, `"K"`) |
| `defaultValue` | `var` | `undefined` | When set, shows reset button if value differs |
| `expandable` | `bool` | `false` | Show expand chevron |
| `expanded` | `bool` | `false` | Chevron rotation state |
| `iconClickable` | `bool` | `false` | Enable click on the icon circle or track icon |
| `sliderVariant` | `enum` | `XS` | `MatusSlider.Variant` passed to the inner slider |
| `sliderIconMode` | `enum` | `None` | `MatusSlider.IconMode` passed to the inner slider |
| `trackIcon` | `string` | `""` | Icon that floats inside the slider track (for Inset mode) |
| `rowHeightOverride` | `int` | `0` | Manual height override (0 = use mode-based defaults) |
| `updateOnRelease` | `bool` | `false` | When `true`, `sliderValueChanged` only fires on mouse release instead of every drag frame. Use for sliders that trigger expensive writes (Process spawns, I2C/DDC, hyprsunset restart). Visual position and label text still update in real-time during drag. |

| Signal | Description |
|--------|-------------|
| `sliderValueChanged(int newValue)` | Emitted on user interaction — continuously during drag (default) or on release only (`updateOnRelease: true`) |
| `iconClicked()` | Emitted when icon circle or track icon is clicked |
| `resetClicked()` | Emitted when reset button is clicked |
| `expandClicked()` | Emitted when expand chevron is clicked |

```qml
// CC media slider — Compact + M variant
MatusSliderRow {
    mode: MatusSliderRow.Mode.Compact
    sliderVariant: MatusSlider.Variant.M
    sliderIconMode: MatusSlider.IconMode.Inset
    trackIcon: "volume_up"
    iconClickable: true
    value: audioService.outputVolume
    active: !audioService.outputMuted
    unit: "%"
    expandable: true
    onSliderValueChanged: v => audioService.setOutputVolume(v)
    onIconClicked: audioService.toggleOutputMute()
}

// Settings slider — Title + XXS variant (release-only for heavy writes)
MatusSliderRow {
    mode: MatusSliderRow.Mode.Title
    title: "Night Temperature"
    iconName: "bedtime"
    sliderVariant: MatusSlider.Variant.XXS
    value: MatusConfig.nightLightNightTemp
    minValue: 2500
    maxValue: 6500
    unit: "K"
    defaultValue: MatusConfig.defaults.nightLightNightTemp
    updateOnRelease: true
    onSliderValueChanged: v => {
        MatusConfig.nightLightNightTemp = v;
        MatusNightLightService.applySettings();
    }
    onResetClicked: MatusConfig.nightLightNightTemp = MatusConfig.defaults.nightLightNightTemp
}

// Settings slider — TitleSubtitle + XXS variant
MatusSliderRow {
    title: "Font size"
    subtitle: "Scale all text sizes"
    iconName: "text_fields"
    sliderVariant: MatusSlider.Variant.XXS
    value: MatusConfig.fontScale
    minValue: 0
    maxValue: 10
    defaultValue: MatusConfig.defaults.fontScale
    onSliderValueChanged: v => MatusConfig.fontScale = v
}
```

#### MatusResetButton

Reset-to-default button, used alongside sliders in settings.

#### MatusTooltip

Hover/click tooltip popup, used by `MatusBarWidget` for bar widget tooltips.

#### MatusPanelAnimation

Shared panel open/close animation state, used by Control Center and Settings panels. See `docs/global-animation.md` section 6 for details.

#### MatusPillBarWidget

Shared pill-shaped bar widget shell. Handles the background, hover/press overlays, and ripple effects, centering its children vertically inside an inner RowLayout. Used as the base shell for complex bar widgets (like Workspaces).

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `tooltipContent` | `alias` | — | Forwarded tooltip content component |

| Signal | Description |
|--------|-------------|
| `clicked()` | Emitted when the pill is clicked |
| `pressed(real mouseX, real mouseY)` | Emitted when the pill is pressed (starts the ripple) |

#### MatusDetailHost

Animated detail panel host with retained state, used for expandable detail views in the Control Center and Settings panel. See `docs/global-animation.md` section 7 for details.

**Viewport reveal clipping:** To prevent child layouts from squishing, warping, or sliding upward during open/close animations, the internal `Loader`'s height is kept fixed at `root.detailHeight`. The `MatusDetailHost` has `clip: true` and animates its own height, acting as a sliding curtain over the stable child view. This is critical for layout elements anchored to the bottom (like connection status bars), letting them clip off cleanly at their absolute position instead of moving up over top content.

**Important Quickshell Loader caveat:** Always use `source:` (URL to a separate .qml file) rather than `sourceComponent:` (inline Component) for the loaded content. In Quickshell, loaded a component's `id:` is NOT accessible from Repeater delegates inside that loaded component — property bindings to the loaded component's ids fail from delegate context. Using a separate .qml file with `source:` avoids this by giving the loaded component its own root scope. Pass callbacks through model data properties (e.g., `_onAdd`, `_onClose`) rather than relying on id references.

**Spacing jump gotcha — two patterns depending on context:**

When `MatusDetailHost` is placed inside a `Column` with `spacing`, the parent Column instantly removes the spacing when `MatusDetailHost` becomes `visible: false` at the end of collapse, causing a visible layout jump.

**Pattern A — Outer Rectangle bubble (preferred for CC rows):** Replace the wrapper `Column` with a single `Rectangle` whose `height` tracks the inner `Column`'s `implicitHeight`. This gives one seamless rounded card that stretches as the detail animates — no seams, no timing bugs. Set `color: "transparent"` on the row and detail content so the outer Rectangle is the sole background:

```qml
Rectangle {
    width: parent.width
    height: pairCol.implicitHeight
    radius: Theming.radius
    color: Theming.surfaceContainerHigh

    Column {
        id: pairCol
        width: parent.width
        spacing: 0

        MatusControlRow { color: "transparent"; ... }
        MatusDetailHost { ... }
    }
}
```

Applied in: `ConnectivitySection.qml`, `MediaSection.qml`.

**Pattern B — Item wrapper with `implicitHeight: childrenRect.height` (for card-embedded hosts):** When the detail host lives inside a card that already has its own outer Rectangle (like `LayoutSection.qml`), wrap the always-visible sibling and the detail host together in an `Item` with both `height` and `implicitHeight` set to `childrenRect.height`. A `Column { spacing: 0 }` sits inside to do the actual layout. Using `Item` is required because `implicitHeight` is read-only on `Column`. The override is critical — without it, `MatusDetailHost`'s animated `height` is not reflected in the column's size, causing the parent card to shrink and eat its bottom padding:

```qml
Item {
    width: parent.width
    height: childrenRect.height
    implicitHeight: childrenRect.height // required — Column.implicitHeight is read-only

    Column {
        width: parent.width
        spacing: 0

        Item { ... }          // always-visible sibling
        // If a visual gap is needed between the sibling and the detail host, insert
        // a permanent spacer Item here. Because spacing is 0, a permanent spacer
        // provides the gap without causing a layout jump on collapse.
        Item { height: Theming.spacing }
        MatusDetailHost { ... }
    }
}
```

Applied in: `LayoutSection.qml`, `MediaPlayerContent.qml`.

#### MatusOsdProgress

Progress bar OSD overlay. Shows icon + animated progress bar + label text.

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `iconName` | `string` | `""` | Material Symbols icon name |
| `value` | `real` | `0` | Progress value (0–1 range, clamped internally) |
| `label` | `string` | `""` | Right-side text (caller formats e.g. `"50%"`, `"Mute"`) |
| `showIcon` | `bool` | `true` | Toggle icon visibility |
| `showLabel` | `bool` | `true` | Toggle label visibility |

Fixed `implicitWidth: 400` for consistent OSD sizing. The caller is responsible for domain logic (e.g. muted state → zero the value, swap the icon, show "Mute" label).

```qml
MatusOsdProgress {
    iconName: muted ? "volume_off" : "volume_up"
    value: muted ? 0 : volume / 100
    label: muted ? "Mute" : Math.round(volume) + "%"
}
```

#### MatusCircularProgress

M3-style circular progress indicator using `QtQuick.Shapes`. Supports determinate progress (0–1 value) and indeterminate spinning modes. Used internally by the Power Panel's battery gauge, generic enough for any circular progress use case.

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `value` | `real` | `0` | Determinate progress (0–1 range, mapped to 0–360° sweep) |
| `indeterminate` | `bool` | `false` | When `true`, shows a spinning 270° arc via `RotationAnimator` |
| `size` | `real` | `Theming.progressSize` | Outer diameter of the circle |
| `thickness` | `real` | `Theming.progressThickness` | Stroke width of the arc |
| `indicatorColor` | `color` | `Theming.primary` | Active arc stroke color |
| `trackColor` | `color` | `Theming.surfaceContainerHighest` | Full-circle track stroke color |
| `stopColor` | `color` | `indicatorColor` | Color of the stop dot at the arc endpoint |
| `showStopIndicator` | `bool` | `true` | Toggle the stop dot at the arc's leading edge |
| `contentItem` | `alias` | — | `sourceComponent` alias for a centered content overlay (icon/text inside the circle) |

**Visual details:**
- Uses `Shape` with `CurveRenderer` for anti-aliased arcs — three `ShapePath` layers: track (360°), active arc (sweepAngle), and stop dot (circle at arc endpoint)
- Sweep angle animates on value change via `Behavior` on `_sweepAngle` with `plainDurationMedium2` + `plainEasingStandard`
- Indeterminate mode uses `RotationAnimator` on the Shape node with `plainDurationExtraLong2` (800ms) infinite loop
- The stop dot is hidden when `showStopIndicator` is false, when sweep is 0°, or when sweep is 360° (full circle)
- All dimensions scale with `paddingMultiplier` via Theming tokens

```qml
MatusCircularProgress {
    value: batteryPercentage / 100
    indicatorColor: batterySection._iconColor
    trackColor: Theming.withAlpha(batterySection._iconColor, Theming.opacityHover)
    size: Theming.iconCircleSize * 2.5
    thickness: Theming.progressThickness + 2
    showStopIndicator: false

    contentItem: Text {
        text: "battery_full"
        color: Theming.primary
        font.family: Theming.fontFamilyIcon
        font.pixelSize: Theming.iconSizeXl
    }
}
```

#### MatusConnectedButton

M3 connected segmented button group. Used for mutually exclusive mode selections (e.g. bar shape: Flat / Hugging, screen corners: Off / Always / Auto).

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `model` | `var` | `[]` | Array of strings or objects with `text` property |
| `currentIndex` | `int` | `0` | Index of the selected segment |

| Signal | Description |
|--------|-------------|
| `selected(int index)` | Emitted when a segment is clicked |

**Visual details (M3 connected button style):**
- Selected segment: `primary` background, `primaryOn` text + ripple; hover/press via color mixing with `primaryOn` (0.87 / 0.7 ratio)
- Unselected segments: `secondaryContainer` background, `secondaryContainerOn` text + ripple; hover/press via color mixing with `secondaryContainerOn` (0.9 / 0.54 ratio)
- Radius: pill (`height / 2`) on outer edges and selected segment edges; `Theming.radiusTrack` on interior unselected edges — selected segment morphs its corners to pill shape
- 2px spacing between segments
- Color transitions animated via `motionDurationFastEffects`; ripple via `MatusRipple`; radius transitions via `plainDurationShort3` + `plainEasingStandardDecel`
- `implicitHeight` follows `Theming.rowHeightSlim`

```qml
MatusConnectedButton {
    model: ["Flat", "Hugging"]
    currentIndex: MatusConfig.barMode === "hugging" ? 1 : 0
    onSelected: function(index) {
        MatusConfig.barMode = index === 0 ? "flat" : "hugging";
    }
}
```

#### MatusRipple

Shared ripple overlay component. Used internally by `MatusButton`, `MatusIconButton`, `MatusConnectedButton`, and `ControlCenterToggle`. Attach with `anchors.fill: parent` and call `triggerRipple(mouse.x, mouse.y)` on mouse press.

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `rippleColor` | `color` | `Theming.primary` | Ripple fill color |
| `cornerRadius` | `real` | `0` | Rounded-rect mask radius (clips ripple to parent shape) |
| `rippleEnabled` | `bool` | `true` | Enable/disable ripple |

| Function | Description |
|----------|-------------|
| `triggerRipple(real px, real py)` | Start a ripple from the given pixel coordinates |

**Implementation details:**
- Uses `ShaderEffect` with `Shaders/qsb/ripple.frag.qsb` for GPU-accelerated rendering
- Ripple expands from click point to max corner distance over `plainDurationLong2` (500ms) with `Easing.OutQuad`, then fades out after a `plainDurationMedium2` (300ms) pause

```qml
MatusRipple {
    anchors.fill: parent
    rippleColor: isSelected ? Theming.primaryOn : Theming.secondaryContainerOn
    cornerRadius: parent.radius
}
```

#### RoundCorner

Quarter-circle Shape element used to create curved corners on panel edges. Used by the bar's hugging mode to create smooth screen-edge curves.

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `corner` | `CornerEnum` | `TopLeft` | Which corner: `TopLeft`, `TopRight`, `BottomLeft`, `BottomRight` |
| `implicitSize` | `int` | `Theming.radiusLg` | Pixel radius of the quarter circle |
| `color` | `color` | `Theming.surface` | Fill color |

**Visual details:**
- Uses `Shape.CurveRenderer` for anti-aliased rendering — never use `layer.enabled` for this
- `PathAngleArc` + `PathLine` to draw a 90-degree arc forming a quarter circle
- Automatically anchors to the parent corner based on the `corner` property
- Reusable for any panel that needs curved edges against screen boundaries

```qml
RoundCorner {
    corner: RoundCorner.CornerEnum.TopLeft
    implicitSize: MatusConfig.barHuggingStrength
    color: Theming.surface
}
```

#### MatusOsdText

Text-only OSD overlay. Shows icon + label text (suspend countdown, notifications).

#### MatusWaveSlider

A custom media seek bar/slider component that renders a dynamically generating sine wave based on playback state, phase, wavelength, amplitude, and playhead position. It decouples drag interactions from immediate service writes, emitting updates on mouse release to avoid playback seek fighting and stutter.

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `value` | `real` | `0` | Current progress value |
| `from` | `real` | `0` | Minimum value |
| `to` | `real` | `100` | Maximum value |
| `isPlaying` | `bool` | `false` | When `true`, wave phase animates continuously |
| `seekEnabled` | `bool` | `true` | Enables/disables mouse interaction |
| `lineWidth` | `real` | `2 * Theming.paddingMultiplier` | Wave line stroke width |
| `wavelength` | `real` | `20 * Theming.paddingMultiplier` | Wave period length |
| `amplitude` | `real` | `1.6 * Theming.paddingMultiplier` | Wave height amplitude |
| `trackColor` | `color` | — | Background track color |
| `fillColor` | `color` | `Theming.primary` | Active wave/fill color |
| `playheadColor` | `color` | `Theming.primary` | Playhead indicator color |

| Signal | Description |
|--------|-------------|
| `seekRequested(real position)` | Emitted when dragging is finished and mouse is released |

---

### When to extract a new component

Extract to `Components/` when a UI pattern appears in 3+ places across modules. Before extracting, check if an existing component can be extended with a new property instead.

Components should accept props and emit signals — they should not access services directly. Service interaction belongs in the module that uses the component.
