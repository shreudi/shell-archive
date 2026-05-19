## Shared Components

Catalog of reusable UI building blocks in `Components/`. Import via `import qs.Components`.

### M3 Visual Design Rules

Components follow Material 3 Expressive design principles:

- **No borders** — M3 components use clean color separation instead of borders. Visual hierarchy comes from the surface color tier system (`surfaceContainer` → `surfaceContainerHigh` → `surfaceContainerHighest`).
- **Border exceptions** — Text inputs retain borders for clear input boundaries.
- **Active/connected state** — Uses background color shift to `primaryContainer` instead of border highlights.
- **All tokens are scalable** — Font sizes, spacing, radius, and padding respond to user scale settings. See `docs/m3-refactor-plan.md` for the full token system.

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

#### MatusSliderRow

Label + slider + icon row. Used for numeric settings (volume, brightness, timeouts).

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
