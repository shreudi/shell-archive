# Shared Components API Reference
`Keywords: MatusBarWidget, MatusBarPillWidget, MatusBarIconWidget, MatusBarSection, MatusButton, MatusIconButton, MatusToggleSwitch, MatusConnectedButton, MatusResetButton, MatusTooltip, MatusSettingsRow, MatusControlRow, MatusSlider, MatusSliderRow, MatusTextInputRow, MatusWaveSlider, MatusSpinner, MatusDivider, MatusDetailHost, MatusConfirmPopup, MatusPanelAnimation, RoundCorner, MatusRipple, MatusCircularProgress, MatusOsdProgress, MatusOsdText, API`

All shared components are imported via `import qs.Components`. They must follow Material 3 rules (separation via color tiers, no borders except inputs, scalable properties). They communicate purely via `properties` and `signals`—they do not reference system services directly.

---

## 1. Primary Components

### 1.1 `MatusBarWidget`
Base `MouseArea` + `MatusTooltip` wrapper for info-display bar widgets (Clock, DateWidget, Weather, SystemMonitor). Provides built-in hover handling, click forwarding, and tooltip wiring. For pill-shaped widgets use `MatusBarPillWidget`, for icon-only widgets use `MatusBarIconWidget`.

### 1.2 `MatusButton`
General-purpose action button that handles and animates its width dynamically.
*   **Properties:**
    *   `iconName` (`string`, Default: `""`): Material Symbols icon identifier.
    *   `text` (`string`, Default: `""`): Label text.
    *   `active` (`bool`, Default: `false`): Uses `primaryContainer` styling when active.
    *   `showIcon` / `showText` (`bool`, Default: `true`): Visibility flags.
    *   `textAlignment` (`int`, Default: `Text.AlignLeft`): Text layout alignment.
    *   `buttonHeight` (`real`, Default: `40`): Component height.
    *   `customColor` / `customTextColor` (`color`, Default: `null`): Custom overrides.
    *   `animateIconRotation` (`bool`, Default: `false`): Spin spinner icon infinitely.
*   **Signals:**
    *   `clicked()`: Click event.
*   **Layout Tip:** When distributing width evenly in a `RowLayout`, set `Layout.fillWidth: true` and `Layout.preferredWidth: 1` on each button.

### 1.3 `MatusIconButton`
Compact, icon-only circle button. Inherits standard hover overlays and ripple effects.

### 1.4 `MatusToggleSwitch`
Animated M3 switch. Used for boolean states inside rows.

### 1.5 `MatusConnectedButton`
M3 connected segmented button group. Used for mutually exclusive mode selections (e.g., Flat vs. Hugging).
*   **Properties:**
    *   `model` (`var`, Default: `[]`): Array of strings or objects.
    *   `currentIndex` (`int`, Default: `0`): Selected segment index.
*   **Signals:**
    *   `selected(int index)`: Emitted on selection.
*   **Pattern:** Segments are separated by color tiering, and selected states ripple and alter their radius dynamically to form pill ends.

### 1.6 `MatusResetButton`
Reset-to-default circular button. Typically rendered alongside sliders or config fields. Size is `iconCircleSize * 0.75`.

### 1.7 `MatusTooltip`
Hover/click tooltip popup. Automatically used by `MatusBarWidget` for bar item descriptions.

### 1.8 `MatusSettingsRow`
Icon + title/subtitle row with a right-side content slot. Used in the Settings panel.

### 1.9 `MatusControlRow`
Toggle + expandable detail row. Used in the Control Center for audio/network/bluetooth sections.

---

## 2. Rows & Sliders

### 2.1 `MatusSlider`
Material 3 Android-style slider component.
*   **Properties:**
    *   `variant` (`enum`, Options: `XXS`, `XS`, `S`, `M`): Controls track height and handle size.
    *   `active` (`bool`, Default: `true`): Inactive switches to `outlineVariant` styling.
    *   `icon` (`string`, Default: `""`): Icon identifier.
    *   `iconMode` (`enum`, Options: `None`, `Inset`): `Inset` pins the icon inside the track start.
    *   `iconClickable` (`bool`, Default: `false`): Toggles click detection on the track icon.
    *   `from` / `to` / `value` / `stepSize` (`real`): Slider bounds.
    *   `updateOnRelease` (`bool`, Default: `false`): If true, `sliderValueChanged` signal fires ONLY on mouse release. Continuous updates still occur visually during drag.
*   **Signals:**
    *   `sliderValueChanged(int newValue)`: Value update event.
    *   `iconClicked()`: Emitted when the track icon is clicked.

### 2.2 `MatusSliderRow`
Row container bundling a title, subtitle, track icon, value label, and reset button around a `MatusSlider`.
*   **Layout Heights:**
    *   `Compact` mode: Heights follow slider variant (XXS=40px, XS=44px, S=52px, M=56px).
    *   `Title` mode: Hardcoded to `Theming.rowHeightSliderTall` (60px).
    *   `TitleSubtitle` mode: Hardcoded to `Theming.rowHeightSliderXtall` (82px).
*   **Properties:** Inherits all core `MatusSlider` parameters, adding `title`, `subtitle`, `unit` (e.g., `"%"`), and `defaultValue` (shows reset button when customized).

### 2.3 `MatusWaveSlider`
Specialized media player seek bar that renders a dynamically generating sine wave.
*   **Core Feature:** Decouples mouse dragging from backend writes. Visuals update instantly, but `seekRequested` fires only on drag release to prevent media seek loops/stutter.
*   **Properties:**
    *   `isPlaying` (`bool`): Animates wave phase.
    *   `wavelength` / `amplitude` / `lineWidth` (`real`): Customizes wave geometry.
*   **Signals:**
    *   `seekRequested(real position)`: Seek trigger on release.

---

## 3. Containers & Windows

### 3.1 `MatusBarPillWidget`
Pill-shaped base container for status bar widgets (e.g., ControlCenterToggle, MediaPlayer, PowerProfileToggle).
*   **Features:** Vertically centers items within `Theming.barPillHeight`, adding hover/click overlays, standard margins, and `MatusTooltip` support.
*   **Naming family:** `MatusBarWidget` (base) → `MatusBarPillWidget` (pill variant) → `MatusBarIconWidget` (icon variant)

### 3.2 `MatusDetailHost`
Viewport-revealing animator for detail modules (e.g., Wifi details, Bluetooth list).
*   **Viewport Pattern:** Animates its own height to match `detailHeight` while keeping the loaded child size stable. Prevents squishing children.
*   **Timing Pattern:** Uses **spatial** curve for expand (overshoots) and **effects** curve for collapse (reaches zero smoothly without clamping dead zones).
*   **Quickshell Caveat:** Always load content using `source: "file.qml"` rather than `sourceComponent: Component`. Component scopes break bindings inside delegate repeaters in Quickshell.
*   **Spacing Jump Gotcha:**
    When `MatusDetailHost` is placed inside a `Column` with `spacing`, the parent Column instantly removes the spacing when `MatusDetailHost` becomes `visible: false` at the end of collapse, causing a layout jump.
    *   **Pattern A — Outer Rectangle Bubble (for CC rows):** Replace the wrapper `Column` with a single `Rectangle` whose `height` tracks the inner `Column`'s `implicitHeight`. This gives one seamless rounded card that stretches as the detail animates. Set `color: "transparent"` on the row and detail content:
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
    *   **Pattern B — Item Wrapper with `childrenRect.height` (for card-embedded hosts):** When the detail host lives inside a card that already has its own outer background, wrap the always-visible sibling and the detail host together in an `Item` with `height` and `implicitHeight` set to `childrenRect.height`. A `Column { spacing: 0 }` sits inside to do the actual layout:
        ```qml
        Item {
            width: parent.width
            height: childrenRect.height
            implicitHeight: childrenRect.height
            Column {
                width: parent.width
                spacing: 0
                Item { ... } // always-visible sibling
                Item { height: Theming.spacing } // permanent spacer
                MatusDetailHost { ... }
            }
        }
        ```

### 3.3 `MatusConfirmPopup`
Wayland `PanelWindow` overlay wrapper providing modal dialogs.
*   **Features:** Handles text entries, password visibility toggles, loading state locks, error displays, and centers elements cleanly on the active screen.
*   **Properties:** `isOpen`, `title`, `subtitle`, `description`, `confirmLabel`, `showInput`, `inputText`, `isSubmitting`.
*   **Signals:** `confirmed()`, `cancelled()`.

### 3.4 `MatusPanelAnimation`
Shared panel open/close animation state, used by Control Center and Settings panels. Drives `panelOpacity`, `panelScale`, and `panelOffsetY` from a single animated `_openProgress` value.
*   **Timing:** Uses `motionCurveDefaultSpatial` curve over `plainDurationMedium1` (250ms).

---

## 4. Decorators & Visuals

### 4.1 `RoundCorner`
Shape that renders a precise 90-degree quarter circle. Used for hugging panels.
*   **Properties:**
    *   `corner` (`enum`, Options: `TopLeft`, `TopRight`, `BottomLeft`, `BottomRight`).
    *   `implicitSize` (`int`): Corner radius.
    *   `color` (`color`): Fill color.
*   **Rule:** Always uses `Shape.CurveRenderer` for anti-aliasing. Do not use `layer.enabled` to clip corners.

### 4.2 `MatusRipple`
Shader-driven circular ink ripple overlay.
*   **Pattern:** Attach as `anchors.fill: parent`, call `triggerRipple(mouse.x, mouse.y)` on click. Uses `Shaders/qsb/ripple.frag.qsb`.

### 4.3 `MatusCircularProgress`
Determinate or indeterminate circular progress indicator.
*   **Features:** Uses anti-aliased SVG arc parsing. Indeterminate mode uses infinite spinning loop. Center slot customizable via `contentItem` alias.

### 4.4 `MatusOsdProgress`
Progress bar OSD overlay. Shows icon + animated progress bar + label text. Uses fixed `implicitWidth: 400`.

### 4.5 `MatusOsdText`
Text-only OSD overlay. Shows icon + label text (suspend countdown, notifications).
