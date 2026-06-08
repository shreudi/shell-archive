---
name: frontend-design
description: Create M3 Expressive-compliant Quickshell (QML) components and interfaces for Matushell. Specialized for this project's architecture — uses existing components from qs.Components, theming tokens from qs.Core, and animation tokens from the spring-based motion system. Follows Material Design 3 Expressive with Matugen-generated Material You colors.
---

# Frontend Design Skill

This skill guides the creation of QML interfaces for Matushell, following Material Design 3 Expressive conventions with the project's token-driven design system.

## M3 Expressive Design Principles

Matushell follows **Material Design 3 Expressive** — a design language built on clean surface hierarchy, spring-based motion with overshoot, and dynamic color from the user's wallpaper.

### Visual rules

- **No borders** — Visual hierarchy comes from surface color tiers (`surface` → `surfaceContainer` → `surfaceContainerHigh` → `surfaceContainerHighest`). Borders are only for text inputs.
- **Active/connected state** — Background color shift to `primaryContainer` instead of borders or outlines.
- **All tokens are scalable** — Font sizes, spacing, radius, and padding respond to user scale settings (0–10, default 5). Every visual value must use a `Theming.*` token.
- **Spring-based motion** — M3 springs approximated with cubic bezier curves. Expressive mode overshoots; Standard mode is clean. The scheme is a product-level toggle.
- **Surface tier hierarchy** — Components stack visually using the surface color system, not elevation or borders:
  ```
  surfaceDim < surface < surfaceContainer < surfaceContainerHigh < surfaceContainerHighest < surfaceBright
  ```

### Color system

Colors are generated from the user's wallpaper via Matugen (Material You). They auto-switch between light and dark palettes. Never hardcode colors — always use `Theming.*` tokens.

| Role | Token | Usage |
|---|---|---|
| Primary | `Theming.primary` / `Theming.primaryOn` | Active elements, FABs, CTAs |
| Primary container | `Theming.primaryContainer` / `Theming.primaryContainerOn` | Active state backgrounds, selected chips |
| Secondary | `Theming.secondary` / `Theming.secondaryOn` | Less prominent elements |
| Secondary container | `Theming.secondaryContainer` / `Theming.secondaryContainerOn` | Unselected segmented buttons |
| Tertiary | `Theming.tertiary` / `Theming.tertiaryOn` | Alternative accent |
| Surface | `Theming.surface` / `Theming.surfaceOn` | Base backgrounds, bar, panels |
| Surface container | `Theming.surfaceContainer` / ... | Card/row backgrounds |
| Surface container high | `Theming.surfaceContainerHigh` | Elevated cards, detail panels |
| Surface variant | `Theming.surfaceVariant` / `Theming.surfaceVariantOn` | Subtle labels, secondary text |
| Outline | `Theming.outline` / `Theming.outlineVariant` | Disabled indicators, dividers |
| Error | `Theming.error` / `Theming.errorOn` | Error states, destructive actions |
| Scrim | `Theming.scrim` | Overlay backgrounds |

Use `Theming.withAlpha(color, opacity)` for semi-transparent colors:
```qml
color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
color: Theming.withAlpha(Theming.primary, Theming.opacityHover)
```

---

## M3 Component Research

Before building a new M3 component, research existing implementations in reference Quickshell projects. The end4 shell has the most comprehensive M3 Expressive component library ported to Quickshell.

### Research workflow

1. **Fetch the reference repo** (if not already fetched):
   ```bash
   npx opensrc fetch https://github.com/pctrade/end4-pC
   ```

2. **Launch an explore subagent** to search the fetched source for relevant components:
   - Search `~/.opensrc/repos/github.com/pctrade/end4-pC/` for QML files matching the component type
   - Look for patterns: color usage, animation curves, state management, visual structure
   - Return the relevant file paths, key implementation details, and M3 patterns used

3. **Adapt, don't copy** — Reference implementations use different theming systems. Adapt:
   - Replace their theme tokens with `Theming.*` tokens
   - Replace their color references with Matushell's surface tier system
   - Replace their animation curves with `Theming.motionCurve*` tokens
   - Follow Matushell's props/signals API conventions (no service imports in components)

4. **If end4 doesn't have it**, try other repos:
   - DankMaterial: `npx opensrc fetch https://github.com/AvengeMedia/DankMaterialShell`
   - Caelestia: `npx opensrc fetch https://github.com/caelestia-dots/shell`

### What's available in end4

end4's shell has M3 Expressive implementations for common components:

- **Chips** (input, filter, suggestion, assist)
- **Checkboxes**
- **Connected/segmented buttons**
- **Material shape paths**
- **Cards** (elevated, filled, outlined)
- **FABs** (floating action buttons)
- **Bottom sheets**
- **Navigation bars/rails**
- **Dialogs**
- **Snackbars**
- **Text fields**
- **Dropdown menus**
- **Tooltips**
- **Switches**
- **Sliders**
- **Progress indicators**
- **Toggle buttons**
- **Lists** (1-line, 2-line, 3-line)

Search for these in `~/.opensrc/repos/github.com/pctrade/end4-pC/` using the explore subagent. Use keywords like the component name (e.g. "chip", "checkbox", "fab", "snackbar") to find the relevant QML files.

---

## Required Imports

Standard import order (enforced by lint): QtQuick > Qt* > Quickshell > qs.* > relative.

```qml
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Core
import qs.Components
import qs.Services
```

Module-internal imports use relative paths:
```qml
import "../../../Services" as MatusServices
import "../"
```

---

## Typography

### Font families

| Token | Value | Usage |
|---|---|---|
| `Theming.fontFamily` | `"Google Sans"` | All body text, labels, titles |
| `Theming.fontFamilyIcon` | `"Material Symbols Rounded"` | All icons |
| `Theming.fontFamilyMono` | `"Google Sans Code"` | Monospace (reserved) |

### Font size tokens (scaled by fontMultiplier)

| Token | Base | Usage |
|---|---|---|
| `Theming.fontSizeSmallest` | 10 | Extra small badge/count overlay text |
| `Theming.fontSizeSmaller` | 12 | AM/PM, calendar details |
| `Theming.fontSizeSmallie` | 13 | Mini status row text, sub-labels |
| `Theming.fontSizeSmall` | 15 | Standard buttons, input labels, default body text |
| `Theming.fontSizeNormal` | 16 | Normal body text, lyrics text, chat bubble text |
| `Theming.fontSizeLarge` | 17 | Main status clock, settings sections |
| `Theming.fontSizeLarger` | 19 | Section headers, list headings |
| `Theming.fontSizeHuge` | 22 | Window titles, main dialog headings |
| `Theming.fontSizeHugeass` | 23 | Major control actions, clock layouts |
| `Theming.fontSizeTitle` | 26 | Main lockscreen and OSD overlay headings |

### Icon size tokens (scaled by fontMultiplier)

| Token | Base | Usage |
|---|---|---|
| `Theming.iconSizeSm` | 16 | Chevrons, button icons, small indicators |
| `Theming.iconSize` | 18 | Device icons, signal icons |
| `Theming.iconSizeMd` | 20 | Medium icons |
| `Theming.iconSizeLg` | 24 | Large icons, list leading icons |
| `Theming.iconSizeXl` | 32 | Hero icons (empty states) |

### Icon usage

```qml
Text {
    text: "settings"
    color: Theming.surfaceOn
    font.family: Theming.fontFamilyIcon
    font.pixelSize: Theming.iconSize
}
```

Material Symbols names use snake_case: `"volume_up"`, `"wifi_off"`, `"network_wifi"`, `"bluetooth"`, `"settings"`, `"bedtime"`, etc.

---

## Spacing, Radius, Dimensions

### Spacing tokens (scaled by spacingMultiplier)

| Token | Base | Usage |
|---|---|---|
| `Theming.spacingSm` | 4 | Tight gaps between sub-elements |
| `Theming.spacing` | 8 | Standard gaps |
| `Theming.spacingMd` | 12 | Section padding, row margins |
| `Theming.spacingLg` | 16 | Panel-level gaps |
| `Theming.spacingXl` | 20 | Panel margins |

Tight layouts (`spacing: 0`, `1`, or `2`) are allowed inline for visually grouped sub-element columns.

### Radius tokens (scaled by radiusMultiplier)

| Token | Base | Usage |
|---|---|---|
| `Theming.radiusTrack` | 4 | Slider tracks, progress bars |
| `Theming.radiusHandle` | 5 | Slider handles |
| `Theming.radiusSm` | 8 | Tooltips, text inputs |
| `Theming.radius` | 12 | Cards, buttons, rows, list items |
| `Theming.radiusLg` | 20 | Panels, modals |
| `Theming.radiusPill` | 999 | Pills, scan buttons, connected buttons |

### Dimension tokens (scaled by paddingMultiplier)

| Token | Base | Usage |
|---|---|---|
| `Theming.rowHeight` | 48 | Standard row/card height |
| `Theming.rowHeightSlim` | 40 | Button height |
| `Theming.rowHeightTall` | 56 | Control/toggle row height |
| `Theming.rowHeightXtall` | 72 | Row with subtitle |
| `Theming.iconCircleSize` | 32 | Icon circle diameter |
| `Theming.barHeight` | 35 | Status bar height |
| `Theming.panelPadding` | 14 | Panel inner padding |

### Opacity tokens (unscaled)

| Token | Value | Usage |
|---|---|---|
| `Theming.opacityHover` | 0.08 | Hover state overlay |
| `Theming.opacityPress` | 0.12 | Press state overlay |
| `Theming.opacityDisabled` | 0.38 | Disabled elements |
| `Theming.opacityHint` | 0.6 | Secondary/hint elements |
| `Theming.opacitySecondary` | 0.7 | Scrollbar, muted text |
| `Theming.opacityScrim` | 0.4 | Overlay backgrounds |

---

## Animation System

Matushell uses M3's spring-based motion system, approximated with cubic bezier curves in QML via `Easing.BezierSpline`.

### Motion schemes

| Scheme | Setting | Character |
|---|---|---|
| **Expressive** | `MatusConfig.animOvershootEnabled = true` (default) | Spatial springs overshoot and bounce into place |
| **Standard** | `MatusConfig.animOvershootEnabled = false` | Spatial springs ease into place, no overshoot |

The scheme is a product-level toggle — swapping it changes ALL spatial motion tokens at once. Effects tokens are identical in both schemes.

### Choosing the right token

Pick by **component scale** (what's being animated) and **property type** (what's changing):

| Component scale | Spatial (movement, size, corners) | Effects (opacity, color) |
|---|---|---|
| Small UI (buttons, cards, tooltips, popups) | `motionCurveFastSpatial` | `motionCurveFastEffects` |
| Partial-screen (panels, modals) | `motionCurveDefaultSpatial` | `motionCurveDefaultEffects` |
| Full-screen | `motionCurveSlowSpatial` | `motionCurveSlowEffects` |

**Always pair the curve with its duration token:**

| Curve token | Duration token | Base |
|---|---|---|
| `Theming.motionCurveFastSpatial` | `Theming.motionDurationFastSpatial` | 350ms |
| `Theming.motionCurveDefaultSpatial` | `Theming.motionDurationDefaultSpatial` | 500ms |
| `Theming.motionCurveFastEffects` | `Theming.motionDurationFastEffects` | 150ms |
| `Theming.motionCurveDefaultEffects` | `Theming.motionDurationDefaultEffects` | 200ms |

### Animation usage patterns

**Spatial spring (panel slide, card expand):**
```qml
Behavior on scale {
    enabled: panelAnim._animating
    NumberAnimation {
        duration: Theming.motionDurationFastSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theming.motionCurveFastSpatial
    }
}
```

**Effects spring (opacity, color fade):**
```qml
Behavior on opacity {
    NumberAnimation {
        duration: Theming.motionDurationFastEffects
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theming.motionCurveFastEffects
    }
}
```

**Plain duration (non-spring transitions):**
```qml
Behavior on color {
    ColorAnimation {
        duration: Theming.plainDurationShort3
    }
}
```

**Plain easing (specific enter/exit patterns):**
```qml
Behavior on x {
    NumberAnimation {
        duration: Theming.plainDurationMedium2
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theming.plainEasingEmphasizedDecel
    }
}
```

### Expand/collapse rule

When animating height in lists (detail sections, cards), use **spatial** for expand but **effects** for collapse:

- **Expand:** `motionCurveFastSpatial` + `motionDurationFastSpatial` (350ms)
- **Collapse:** `motionCurveFastEffects` + `plainDurationShort4` (200ms)

Collapse uses effects curves because spatial springs would push height below 0 (clamped), causing invisible overshoot followed by a dead pause. Collapse duration is shorter for snappy dismissal.

### Plain duration tiers

Use for non-spring transitions (color changes, simple fades, non-animating UI):

| Tier | Tokens | Range | Usage |
|---|---|---|---|
| Short | `plainDurationShort1`–`4` | 50–200ms | Micro-interactions, toggle switches |
| Medium | `plainDurationMedium1`–`4` | 250–400ms | General transitions |
| Long | `plainDurationLong1`–`4` | 450–600ms | Expressive transitions |
| Extra Long | `plainDurationExtraLong1`–`4` | 700–1000ms | Ambient, non-user-driven |

### Plain easing families

| Family | Tokens | Usage |
|---|---|---|
| Standard | `plainEasingStandard` / `Decel` / `Accel` | General enter/exit |
| Emphasized | `plainEasingEmphasized` / `Decel` / `Accel` | Expressive enter/exit |

---

## Component Catalog

All components are imported via `import qs.Components`. Components accept props and emit signals — they never access services directly.

### MatusButton — Icon + text button

```qml
MatusButton {
    Layout.fillWidth: true
    iconName: "settings"
    text: "Settings"
    active: isActive
    onClicked: doSomething()
}
```

| Key props | Type | Description |
|---|---|---|
| `iconName` | `string` | Material Symbols icon name |
| `text` | `string` | Label text |
| `active` | `bool` | Uses `primaryContainer` colors when true |
| `showIcon` | `bool` | Toggle icon visibility |
| `showText` | `bool` | Toggle label visibility |
| `buttonHeight` | `real` | Override implicit height |
| Signal: `clicked()` | | Emitted on click |

### MatusIconButton — Icon-only button

```qml
MatusIconButton {
    iconName: "close"
    onClicked: panel.close()
}
```

Same ripple effect as `MatusButton`. Use for compact bar widgets and inline actions.

### MatusSlider — M3 Android-style slider

```qml
MatusSlider {
    Layout.fillWidth: true
    variant: MatusSlider.Variant.S
    from: 0
    to: 100
    value: currentVolume
    active: !muted
    icon: "volume_up"
    iconMode: MatusSlider.IconMode.Inset
    iconClickable: true
    onMoved: audioService.setVolume(Math.round(value))
    onIconClicked: audioService.toggleMute()
}
```

| Variant | Track | Handle | Use case |
|---|---|---|---|
| `XXS` | 10px | 18px | Settings panel (compact rows) |
| `XS` | 16px | 28px | Small standalone |
| `S` | 24px | 36px | Default standalone |
| `M` | 36px | 44px | CC media sliders |

### MatusSliderRow — Label + slider + icon row

```qml
MatusSliderRow {
    mode: MatusSliderRow.Mode.Compact
    sliderVariant: MatusSlider.Variant.M
    sliderIconMode: MatusSlider.IconMode.Inset
    trackIcon: "volume_up"
    iconClickable: true
    value: audioService.outputVolume
    active: !audioService.outputMuted
    expandable: true
    onSliderValueChanged: v => audioService.setOutputVolume(v)
    onIconClicked: audioService.toggleOutputMute()
}
```

| Mode | Height | Used by |
|---|---|---|
| `Compact` | Variant-aware | CC media sliders |
| `Title` | `rowHeightSliderTall` | Settings (title only) |
| `TitleSubtitle` | `rowHeightSliderXtall` | Settings (title + subtitle) |

### MatusControlRow — Toggle + expandable detail row

```qml
MatusControlRow {
    width: parent.width
    title: "Network"
    subtitle: netService.wifiConnected ? "Connected" : "Off"
    iconName: "network_wifi"
    active: netService.wifiEnabled
    expandable: true
    expanded: expandedSection === "network"
    onToggleClicked: netService.toggleWifi()
    onExpandClicked: expandRequested("network")
    onIconClicked: netService.toggleWifi()
}
```

### MatusSettingsRow — Icon + title/subtitle + right content slot

```qml
MatusSettingsRow {
    width: parent.width
    iconName: "dark_mode"
    title: "Theme"
    subtitle: "Dark mode"
    rightContent: MatusToggleSwitch {
        checked: Theming.currentTheme === "dark"
        onToggled: Theming.toggleTheme()
    }
}
```

### MatusToggleSwitch — Animated toggle

```qml
MatusToggleSwitch {
    checked: service.enabled
    onToggled: service.toggle()
}
```

### MatusConnectedButton — Segmented button group

```qml
MatusConnectedButton {
    model: ["Flat", "Hugging"]
    currentIndex: MatusConfig.barMode === "hugging" ? 1 : 0
    onSelected: function(index) {
        MatusConfig.barMode = index === 0 ? "flat" : "hugging";
    }
}
```

### MatusBarWidget — Base for bar widgets

All bar widgets use this as root for built-in `MouseArea` + `MatusTooltip` wiring:

```qml
MatusBarWidget {
    id: widget
    tooltipText: "Volume: " + volume + "%"
    // ... widget content
}
```

### MatusPanelAnimation — Panel open/close animation

```qml
MatusPanelAnimation {
    id: panelAnim
    isOpen: root.isOpen
    onCloseFinished: panelWindow.visible = false
}

Rectangle {
    opacity: panelAnim.panelOpacity
    scale: panelAnim.panelScale
    transformOrigin: Item.TopRight
    y: panelAnim.panelOffsetY
    layer.enabled: panelAnim._animating
}
```

Uses `motionCurveDefaultSpatial` + `plainDurationMedium1` (250ms). Bidirectional — same curve for open and close.

### MatusDetailHost — Animated detail expansion

```qml
MatusDetailHost {
    section: "network"
    expandedSection: root.expandedSection
    detailHeight: 300
    source: Qt.resolvedUrl("Widgets/NetworkDetail.qml")
    onItemChanged: if (item) item.barWindow = root.barWindow
}
```

Uses `motionCurveFastSpatial` for expand, `motionCurveFastEffects` for collapse. Always use `source:` (not `sourceComponent:`) for the loaded content.

### MatusCircularProgress — Circular progress indicator

```qml
MatusCircularProgress {
    value: batteryPercentage / 100
    indicatorColor: Theming.primary
    size: Theming.iconCircleSize * 2.5
    thickness: Theming.progressThickness + 2
}
```

### RoundCorner — Quarter-circle corner shape

```qml
RoundCorner {
    corner: RoundCorner.CornerEnum.TopLeft
    implicitSize: MatusConfig.barHuggingStrength
    color: Theming.surface
}
```

### MatusRipple — Click ripple effect

```qml
MatusRipple {
    anchors.fill: parent
    rippleColor: Theming.primary
    cornerRadius: parent.radius
}
// Call triggerRipple(mouse.x, mouse.y) in onMousePressed
```

### MatusOsdProgress / MatusOsdText — OSD overlays

```qml
MatusOsdProgress {
    iconName: muted ? "volume_off" : "volume_up"
    value: muted ? 0 : volume / 100
    label: muted ? "Mute" : Math.round(volume) + "%"
}
```

---

## Panel & Window Patterns

### PanelWindow setup

Every panel is a `PanelWindow` with a `matushell:` namespace:

```qml
PanelWindow {
    id: panelWindow
    color: "transparent"
    WlrLayershell.namespace: "matushell:settings"
    WlrLayershell.layer: WlrLayer.Overlay
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0

    Rectangle {
        anchors.fill: parent
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
        radius: Theming.radiusLg
    }
}
```

### Transparency

| Surface | Pattern |
|---|---|
| Panels, modals, popups | `Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)` |
| Bar background | `Theming.withAlpha(Theming.surface, MatusConfig.barTransparency)` |
| Lockscreen card | `Theming.withAlpha(Theming.surface, MatusConfig.lockTransparency)` |
| OSD | `Theming.withAlpha(Theming.scrim, Theming.opacityOsBg)` |

### Layer.enabled rules

- **Panel open/close animation:** `layer.enabled: panelAnim._animating`
- **Masking with MultiEffect:** `layer.enabled: visibleCondition`
- **Detail expand/collapse:** Do NOT use `layer.enabled`
- **Simple rectangles/scrim overlays:** Never use `layer.enabled`
- **Circular icon clipping:** Use `clip: true` on a `Rectangle` with `radius: width / 2`

---

## Common Layout Patterns

### Icon circle + text row

```qml
RowLayout {
    spacing: Theming.spacingMd

    Rectangle {
        width: Theming.iconCircleSize
        height: Theming.iconCircleSize
        radius: width / 2
        color: Theming.withAlpha(Theming.primary, Theming.opacityHover)

        Text {
            anchors.centerIn: parent
            text: "wifi"
            color: Theming.primary
            font.family: Theming.fontFamilyIcon
            font.pixelSize: Theming.iconSize
        }
    }

    ColumnLayout {
        Text {
            text: "Network"
            color: Theming.surfaceOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
        }
        Text {
            text: "Connected"
            color: Theming.surfaceVariantOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSmallie
        }
    }
}
```

### Panel content structure

```qml
Rectangle {
    anchors.fill: parent
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
    radius: Theming.radiusLg
    clip: true

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingSm

        // Title
        Text {
            text: "Panel Title"
            color: Theming.surfaceOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeLarger
            font.bold: true
        }

        // Sections composed here
    }
}
```

### List item / card row

```qml
Rectangle {
    width: parent.width
    height: Theming.rowHeight
    radius: Theming.radius
    color: mouseArea.containsMouse
        ? Theming.surfaceContainerHighest
        : Theming.surface

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingSm
        // ... content
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: doAction()
    }

    Behavior on color {
        ColorAnimation {
            duration: Theming.plainDurationShort3
        }
    }
}
```

### Active state highlight

```qml
Rectangle {
    color: isActive ? Theming.primaryContainer : Theming.surface
    // No border — the color shift IS the active indicator

    Text {
        text: "label"
        color: isActive ? Theming.primaryContainerOn : Theming.surfaceOn
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
    }
}
```

### Hover/press overlay (on top of content)

```qml
Rectangle {
    anchors.fill: parent
    radius: parent.radius
    visible: mouseArea.containsMouse || mouseArea.pressed
    color: mouseArea.pressed
        ? Theming.withAlpha(Theming.primaryOn, Theming.opacityPress)
        : Theming.withAlpha(Theming.primaryOn, Theming.opacityHover)
}
```

---

## Creating New Components

### Building a new M3 component

**Step 0: Research first.** Before writing any code:
1. Fetch end4: `npx opensrc fetch https://github.com/pctrade/end4-pC`
2. Launch an explore subagent to search `~/.opensrc/repos/github.com/pctrade/end4-pC/` for the component type
3. Study the implementation — understand how they handle states, colors, animations, visual structure
4. Plan the adaptation to Matushell's token system

Then proceed with creating the component following the conventions below.

### Global component (`Components/MatusName.qml`)

Use when a visual/interaction pattern appears across 3+ modules.

```qml
import QtQuick
import QtQuick.Layouts
import qs.Core

Item {
    id: root

    // Public API — properties in, signals out
    property string title: ""
    property bool active: false

    signal clicked()
    signal toggled(bool checked)

    // Implementation uses only Theming tokens
    implicitWidth: contentRow.implicitWidth + Theming.spacingMd * 2
    implicitHeight: Theming.rowHeightSlim

    Row {
        id: contentRow
        anchors.centerIn: parent
        spacing: Theming.spacingSm
        // ...
    }
}
```

Register in `Components/qmldir`:
```
MatusName 1.0 MatusName.qml
```

### Module-local component (`Modules/X/Components/Name.qml`)

Use when a pattern repeats within one module (2+ places). Plain name, no `Matus` prefix.

```qml
import QtQuick
import qs.Core

Rectangle {
    id: root

    property string title: ""
    property var items: []

    signal itemSelected(string id)

    width: parent.width
    height: Theming.rowHeight
    radius: Theming.radius
    color: Theming.surfaceContainer
}
```

Register in `Modules/X/qmldir`:
```
Name 1.0 Components/Name.qml
```

### Component rules

- **Never import services** — Components receive data via properties, communicate upward via signals
- **Always use Theming tokens** — No hardcoded visual values
- **Use `pragma ComponentBehavior: Bound`** when using `required property`
- **Set `implicitWidth`/`implicitHeight`** — Don't assume parent size
- **Don't set `Layout.fillWidth`** — The caller controls sizing

---

## What NOT to Do

| Anti-pattern | Why | Do instead |
|---|---|---|
| `font.pixelSize: 14` | Hardcoded, doesn't scale | `font.pixelSize: Theming.fontSizeNormal` |
| `spacing: 6` | Not a token | `spacing: Theming.spacingSm` or `Theming.spacing` |
| `radius: 16` | Not a token | `radius: Theming.radius` or `Theming.radiusLg` |
| `color: "#ff0000"` | Hardcoded color | `color: Theming.error` |
| `border.width: 1` | M3 doesn't use borders | Use surface color tier for hierarchy |
| `layer.enabled: true` | Always-on GPU texture | `layer.enabled: animCondition` |
| `scale: 0.5` for enter | M3 avoids z-axis/scale for enter/exit | Use x/y position + opacity |
| Component importing `qs.Services` | Leaky abstraction | Pass data via props, events via signals |
| `Easing.InOutQuad` | Generic curve | Use `Theming.motionCurve*` or `Theming.plainEasing*` tokens |
| `duration: 300` | Hardcoded | `duration: Theming.plainDurationMedium2` |
| `console.log(...)` | Bypasses structured logging | `MatusLogger.log("Tag", "message")` |
| `width: parent.width` in a Layout | Ignored by Layout | `Layout.fillWidth: true` |
| Building M3 component without checking end4 | Reinventing patterns that already exist | Research via opensrc first, then adapt |

---

## Token Quick Reference

When adding a new visual value, always check if an existing token fits before adding a new one.

**Adding a new token:**
1. Add to `Core/Theming.qml` in the correct section with a comment
2. Use the appropriate multiplier (`fontMultiplier`, `paddingMultiplier`, `spacingMultiplier`, `radiusMultiplier`)
3. For unscaled values (opacity, fixed dimensions), use `readonly property`
4. Document in `docs/design-tokens.md`
5. Run `./scripts/check.sh`

**When a new token is NOT needed:**
- Expressible as a combination of existing tokens (e.g. `iconCircleSize / 2`)
- One-off decorative value that doesn't benefit from scaling (e.g. workspace pill opacity 0.3)
- Structural layout value (e.g. `anchors.fill: parent`, `width: parent.width`)

**Exception for small inline values:**
- `spacing: 0`, `1`, `2` in tight sub-element columns
- `anchors.margins` derived from tokens (e.g. `Theming.spacingXl + Theming.spacingMd`)
- `Math.round()` wrappers around token-derived calculations
