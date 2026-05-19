## Shared Components

Catalog of reusable UI building blocks in `Components/`. Import via `import qs.Components`.

### M3 Visual Design Rules

Components follow Material 3 Expressive design principles:

- **No borders** — M3 components use clean color separation instead of borders. Visual hierarchy comes from the surface color tier system (`surfaceContainer` → `surfaceContainerHigh` → `surfaceContainerHighest`).
- **Border exceptions** — Text inputs retain borders for clear input boundaries.
- **Active/connected state** — Uses background color shift to `primaryContainer` instead of border highlights.
- **All tokens are scalable** — Font sizes, spacing, radius, and padding respond to user scale settings. See `docs/design-tokens.md` for the full token system.

### When to read this doc

- Using an existing component and need to know its API
- Deciding whether to extract a new shared component or keep UI module-local
- Understanding what building blocks are available before building new UI

---

### Component API reference

#### MatusButton

General-purpose icon + text button with active state. Use for action buttons in panels, quick actions, and dialogs.

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `iconName` | `string` | `""` | Material Symbols icon name |
| `text` | `string` | `""` | Label text |
| `active` | `bool` | `false` | When `true`, uses primary container colors |
| `showIcon` | `bool` | `true` | Show/hide the icon |
| `showText` | `bool` | `true` | Show/hide the label |
| `textAlignment` | `int` | `Text.AlignLeft` | Label horizontal alignment (`Text.AlignLeft`, `Text.AlignHCenter`, `Text.AlignRight`) |
| `buttonHeight` | `real` | `40` | Button height (via `implicitHeight`) |

| Signal | Description |
|--------|-------------|
| `clicked()` | Emitted on click |

The button does not set `Layout.fillWidth` — the caller controls sizing. Use `Layout.fillWidth: true` in layouts where the button should expand.

```qml
MatusButton {
    Layout.fillWidth: true
    iconName: "settings"
    text: "Settings"
    onClicked: openSettings()
}

MatusButton {
    iconName: activeService ? "check" : "close"
    text: "Toggle"
    active: activeService
    textAlignment: Text.AlignHCenter
    onClicked: activeService.toggle()
}
```

#### MatusIconButton

Icon-only button. Used for compact bar widgets and inline actions.

#### MatusToggleSwitch

Animated toggle switch. Used in settings rows and control rows.

#### MatusSettingsRow

Icon + title/subtitle row with a right-side content slot. Used in the Settings panel.

#### MatusSlider

M3 Android-style slider primitive. Based on `T.Slider` from `QtQuick.Templates` with a thin vertical thumb, two-part track (filled + empty with asymmetric rounded ends), and optional floating track icon.

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| `variant` | `enum` | `S` | Size variant: `XS` (16px track, compact rows), `S` (24px track, standalone), `M` (40px track, large) |
| `active` | `bool` | `true` | When `true`, uses primary colors; when `false`, outlineVariant |
| `icon` | `string` | `""` | Optional Material Symbol that floats inside the track and swaps position with the handle |
| `insetIcon` | `bool` | `false` | When `true`, pin the icon near the track start instead of swapping with the handle |
| `from` | `real` | `0` | Minimum value (inherited from `T.Slider`) |
| `to` | `real` | `100` | Maximum value (inherited from `T.Slider`) |
| `value` | `real` | `0` | Current value (inherited from `T.Slider`) |
| `stepSize` | `real` | `0` | Value snap step (inherited from `T.Slider`) |
| `enabled` | `bool` | `true` | Interactive state (inherited from `T.Slider`) |
| `pressed` | `bool` | `false` | Whether the user is pressing (inherited from `T.Slider`) |
| `horizontal` | `bool` | `true` | Orientation (inherited from `T.Slider`) |

| Signal | Description |
|--------|-------------|
| `moved()` | Emitted when the slider is interactively moved by the user (inherited from `T.Slider`) |

**Visual details:**
- Track: two rectangles — filled (primary) and empty (surfaceContainerHighest) — with asymmetric rounded ends
- Handle: thin vertical bar (4px resting, 2px pressed) with animated width on press/release
- Position: animated on release using `durationMedium1` + `easingStandardDecel`
- Track icon: floats on the filled side, swaps to empty side when handle is near start
- All dimensions scale with `paddingMultiplier`; all radii use `Theming.radius*` tokens
- Colors: disabled state uses `outlineVariant` + `opacityDisabled`

```qml
MatusSlider {
    Layout.fillWidth: true
    variant: MatusSlider.Variant.S
    from: 0
    to: 100
    value: currentVolume
    active: !muted
    icon: "volume_up"
    onMoved: audioService.setVolume(Math.round(value))
}
```

#### MatusSliderRow

Label + slider + icon row. Uses `MatusSlider` internally. Used for numeric settings (volume, brightness, timeouts).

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
| `iconClickable` | `bool` | `false` | Enable click on the icon circle |
| `trackIcon` | `string` | `""` | Optional icon that floats inside the slider track |

| Signal | Description |
|--------|-------------|
| `sliderValueChanged(int newValue)` | Emitted on user interaction |
| `iconClicked()` | Emitted when icon circle is clicked |
| `resetClicked()` | Emitted when reset button is clicked |
| `expandClicked()` | Emitted when expand chevron is clicked |

#### MatusControlRow

Toggle + expandable detail row. Used in the Control Center for audio/network/bluetooth sections.

#### MatusResetButton

Reset-to-default button. Used alongside sliders in settings.

#### MatusTooltip

Hover/click tooltip popup. Used by `MatusBarWidget` for bar widget tooltips.

#### MatusBarWidget

Base `MouseArea` + `MatusTooltip` wrapper. All bar widgets use this as their root element.

#### MatusPanelAnimation

Shared panel open/close animation state. Used by Control Center and Settings panels.

#### MatusDetailHost

Animated detail panel host with retained state. Used for expandable detail views in the Control Center.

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

#### MatusOsdText

Text-only OSD overlay. Shows icon + label text (suspend countdown, notifications).

---

### When to extract a new component

Extract to `Components/` when a UI pattern appears in 3+ places across modules. Before extracting, check if an existing component can be extended with a new property instead.

Components should accept props and emit signals — they should not access services directly. Service interaction belongs in the module that uses the component.
