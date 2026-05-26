## Bar Shape Modes

### When to read this doc

- Modifying bar layout, positioning, or dimensions
- Adding new bar configuration settings
- Understanding how the bar interacts with other panels (Control Center, Notifications, Settings)
- Working with `RoundCorner` or `MatusConnectedButton` in bar context

---

### 1. Overview

The bar supports two shape modes, selected via `MatusConfig.barMode` (configured in Settings > Bar):

| Mode | `barMode` value | Description |
|------|-----------------|-------------|
| **Flat** | `"flat"` (default) | Centered rectangle with adjustable width, top margin, and optional rounded corners |
| **Hugging** | `"hugging"` | Full-width bar with `RoundCorner` decorators creating curved screen-edge transitions |

The mode switch is in `Modules/Settings/BarSettings.qml` using `MatusConnectedButton`. The implementation is in `Modules/Bar/Bar.qml`.

---

### 2. Flat mode

A centered `Rectangle` positioned at the top of the screen with configurable properties:

- **Width**: `barWidth` percentage of screen width (50–100%, default 100%)
- **Top margin**: `barFlatTopMargin` in px (0–30, default 0) — shifts the bar down from the screen edge
- **Rounded corners**: `barFlatRounded` toggle — when true, uses `Theming.radiusLg`; when false, sharp (0)
- **Color**: `Theming.withAlpha(Theming.surface, MatusConfig.barTransparency)`
- **Exclusive zone**: equals `_contentHeight` regardless of top margin — windows tile behind empty space above the bar

The flat bar is wrapped in a `PanelWindow` with `color: "transparent"` and `anchors.top: true`, positioned via `anchors.horizontalCenter: parent.horizontalCenter`.

---

### 3. Hugging mode

A full-width flat bar with `RoundCorner` quarter-circle decorators positioned below the bar edges, creating smooth curved transitions into the screen.

- **Width**: always full screen width
- **Top margin**: not applicable (always 0)
- **Corner curves**: `RoundCorner` elements at bottom-left and bottom-right, with `implicitSize` controlled by `barHuggingStrength` (0–120px, default 30)
- **Color**: bar uses `Theming.surface`; `RoundCorner` elements use matching colors to blend with the screen edge
- **Bulge**: the `implicitHeight` includes the `barHuggingStrength` value as a bottom bulge for the corners to render into

`RoundCorner` uses `Shape.CurveRenderer` (not `layer.enabled`) for anti-aliased quarter circles. The component is reusable — see `docs/components.md` for the full API.

---

### 4. Layout and positioning

#### `barContentHeight`

The bar exposes `barContentHeight` as a public property, equal to `_contentHeight` (`Theming.barHeight + Theming.barPadding`). Other modules use this for vertical positioning:

- `ControlCenter.qml`: `anchors.top: barWindow.bottom` — positions below the bar
- `NotificationPanel.qml`: same pattern — positions below the bar

This property represents the visual content height only — it excludes top margin (flat) and bulge (hugging), so panels position against the visible bar edge.

#### `exclusiveZone`

The bar's `exclusiveZone` equals `_contentHeight + _topPad`:

- **Flat**: windows are pushed down by `contentHeight + topMargin` — the gap above the bar is respected as reserved space, windows never render behind it
- **Hugging**: windows are pushed down by `contentHeight` only — the RoundCorner bulge is not reserved, so windows tile behind the corner curves. This maximizes usable screen space in hugging mode since the curves are small visual decorations

#### `implicitHeight`

The `PanelWindow.implicitHeight` is `_contentHeight + _bulge + _topPad`:
- Flat: `_contentHeight + barFlatTopMargin`
- Hugging: `_contentHeight + barHuggingStrength`

---

### 5. Configuration properties

All bar config properties are in `MatusConfig` with defaults in `MatusConfig.defaults`. Settings UI is in `Modules/Settings/BarSettings.qml`.

| Property | Type | Default | Range | Mode | Description |
|----------|------|---------|-------|------|-------------|
| `barMode` | `string` | `"flat"` | `"flat"`, `"hugging"` | — | Bar shape mode |
| `barWidth` | `int` | `100` | 50–100 | flat | Bar width as % of screen width |
| `barFlatTopMargin` | `int` | `0` | 0–30 | flat | Top margin in px |
| `barFlatRounded` | `bool` | `false` | — | flat | Enable rounded corners (`Theming.radiusLg`) |
| `barHuggingStrength` | `int` | `30` | 0–120 | hugging | Corner curve radius in px |

Settings are conditionally shown based on active mode:
- Flat-only: Bar width, Top margin, Rounded corners
- Hugging-only: Corner rounding (strength)

---

### 6. Adding new bar settings

To add a new bar configuration property:

1. **`Core/MatusConfig.qml`**:
   - Add property alias in the `property alias` section
   - Add default value in the `defaults` group
   - Add persisted property in the `adapter` group

2. **`Modules/Settings/BarSettings.qml`**:
   - Add the UI control (use `MatusSliderRow`, `MatusSettingsRow`, or `MatusToggleSwitch`)
   - Set `visible: MatusConfig.barMode === "flat"` or `"hugging"` if mode-specific
   - Add a `defaultValue` binding for the reset button
   - Log changes with `MatusLogger.log("Set", ...)`

3. **`Modules/Bar/Bar.qml`**:
   - Add a `readonly property` that reads from `MatusConfig`
   - Wire it into the bar's layout (width, height, anchors, color, etc.)

4. **`docs/design-tokens.md`** (if it's a user-facing config):
   - Add to the "Bar shape configuration" table

5. **`docs/bar-modes.md`**:
   - Update the configuration properties table and relevant sections

---

### 7. Screen corners

Separate from bar shape modes, the screen corners module (`Modules/ScreenCorners/ScreenCorners.qml`) renders black quarter-circle shapes at all four screen corners to simulate a laptop bezel with rounded edges.

#### Architecture

- 4 `PanelWindow`s per monitor (one per corner), created via `Variants { model: Quickshell.screens }`
- Each window uses `WlrLayershell.layer: WlrLayer.Overlay` (above all app windows)
- Namespace: `matusshell:screencorners` (caught by existing `^matushell:.*` Hyprland layer rules)
- Contains a `RoundCorner` component with `color: "#000000"` and `implicitSize: MatusConfig.screenCornerRadius`
- Fullscreen detection via `Quickshell.Hyprland` — monitors workspace toplevels for fullscreen windows

#### Visibility modes

| Mode | Value | Behavior |
|------|-------|----------|
| Off | `0` | Corners never shown |
| Always | `1` | Corners always visible |
| Auto | `2` (default) | Corners hidden when any window is fullscreen on that monitor |

#### Configuration

Settings UI is in `Modules/Settings/AppearanceSettings.qml`.

| Property | Type | Default | Range | Description |
|----------|------|---------|-------|-------------|
| `screenCornerMode` | `int` | `2` | 0=Off, 1=Always, 2=Auto | Visibility mode |
| `screenCornerRadius` | `int` | `23` | 5–50 | Corner curve radius in px |
