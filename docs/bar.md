## Bar Architecture

### When to read this doc

- Modifying bar layout, positioning, or dimensions
- Adding new bar configuration settings
- Adding new bar widgets or understanding the widget system
- Understanding how panels (Control Center, Notifications, Power Panel) position themselves relative to the bar's widget sections
- Working with hardware-dependent widgets (battery, power profile)
- Understanding which sub-panels are always-loaded vs lazy-loaded
- Working with `RoundCorner`, `MatusConnectedButton`, or screen corners in bar context

---

### 1. Overview

The bar is the primary shell component — a `PanelWindow` anchored at the top of the screen (`WlrLayershell.namespace: "matushell:bar"`). It provides:

- **Bar shape modes**: Flat (centered, adjustable size) or Hugging (full-width with curved edges)
- **Dynamic widget layout**: Rearrangeable widgets in three sections (left / middle / right) via live settings
- **Section-based panel anchoring**: Panels align to the bar section containing their toggle widget
- **Hardware-aware widget visibility**: Widgets that depend on hardware (battery, power profile) are hidden when unavailable

The bar window itself is transparent (`PanelWindow.color: "transparent"`) — visual backgrounds are drawn internally by mode-specific `Rectangle` elements, keeping the surface invisible and allowing child panels to layer cleanly.

---

### 2. Bar shape modes

Two shape modes, selected via `MatusConfig.barMode` (Settings > Bar > Bar shape):

| Mode | `barMode` value | Description |
|------|-----------------|-------------|
| **Flat** | `"flat"` (default) | Centered rectangle with adjustable width, top margin, and optional rounded corners |
| **Hugging** | `"hugging"` | Full-width bar with `RoundCorner` decorators creating curved screen-edge transitions |

The mode switch is in `Modules/Settings/BarSettings.qml` using `MatusConnectedButton`. The implementation is in `Modules/Bar/Bar.qml`.

#### 2.1 Flat mode

A centered `Rectangle` positioned at the top of the screen with configurable properties:

- **Width**: `barWidth` percentage of screen width (50–100%, default 100%)
- **Top margin**: `barFlatTopMargin` in px (0–30, default 0) — shifts the bar down from the screen edge
- **Bottom margin**: `barFlatBottomMargin` in px (0–30, default 0) — gap between the bar and windows below it
- **Rounded corners**: `barFlatRadius` in px (0–30, default 0)
- **Color**: `Theming.withAlpha(Theming.surface, MatusConfig.barTransparency)`
- **Exclusive zone**: equals `_contentHeight + _topPad + _bottomPad` — both margins are reserved, windows never render above or too close to the bar

#### 2.2 Hugging mode

A full-width flat bar with `RoundCorner` quarter-circle decorators positioned in an Item below the bar, creating smooth curved transitions into the screen.

- **Width**: always full screen width
- **Top margin**: not applicable (always 0)
- **Corner curves**: `RoundCorner` elements using `TopLeft`/`TopRight` corner enums inside an Item anchored below the bar, with `implicitSize` controlled by `barHuggingStrength` (0–120px, default 25). The corners face upward to create the bulge below the bar
- **Color**: bar uses `Theming.surface`; `RoundCorner` elements use matching colors to blend with the screen edge
- **Bulge**: the `implicitHeight` includes the `barHuggingStrength` value as a bottom bulge for the corners to render into

`RoundCorner` uses `Shape.CurveRenderer` (not `layer.enabled`) for anti-aliased quarter circles. The component is reusable — see `docs/components.md` for the full API.

---

### 3. Dynamic widget layout

Widgets are loaded dynamically from three config arrays: `barLeftLayout`, `barMiddleLayout`, `barRightLayout`. Each array is a list of widget ID strings persisted via `JsonAdapter` in `MatusConfig`.

#### 3.1 Widget ID convention

Each widget has a unique string ID. The ID determines the file it loads from:

```
"clock"          → Modules/Bar/Widgets/Clock.qml
"controlCenterToggle" → Modules/Bar/Widgets/ControlCenterToggle.qml
```

The mapping is done by `getWidgetUrl(widgetId)` in `Bar.qml`, which capitalizes the first character and resolves the path:

```qml
function getWidgetUrl(widgetId) {
    var formatted = widgetId.charAt(0).toUpperCase() + widgetId.slice(1);
    return Qt.resolvedUrl("Widgets/" + formatted + ".qml");
}
```

#### 3.2 Dynamic loading

Each section is a `Row` containing a `Repeater` that creates `Loader` delegates. Each Loader loads the widget .qml file dynamically. Widgets that depend on hardware capabilities are conditionally hidden via `isWidgetVisible()`:

```qml
Repeater {
    model: MatusConfig.barLeftLayout
    delegate: Loader {
        required property string modelData
        active: root.isWidgetVisible(modelData)
        y: (leftSection.height - height) / 2
        source: root.getWidgetUrl(modelData)
        onLoaded: root.wireWidgetProps(item, modelData)
    }
}
```

`isWidgetVisible(widgetId)` returns `false` for widgets whose hardware isn't present (e.g. `powerProfileToggle` hidden when no battery and no power profile service). This avoids instantiating widgets that have nothing to display.

The `y: (leftSection.height - height) / 2` binding vertically centers each widget within the Row's tallest-widget height, ensuring consistent alignment regardless of individual widget heights.

#### 3.3 Property wiring

Widgets receive external references via `wireWidgetProps(widget, widgetId)` in `Bar.qml`. This avoids requiring each widget to import services or reference the bar directly:

```qml
function wireWidgetProps(widget, widgetId) {
    switch (widgetId) {
    case "controlCenterToggle":
        if (widget.controlCenter !== undefined)
            widget.controlCenter = controlCenter;
        break;
    case "notificationToggle":
        if (widget.notificationPanel !== undefined)
            widget.notificationPanel = notificationPanel;
        break;
    case "powerMenuToggle":
        if (widget.powerMenuLoader !== undefined)
            widget.powerMenuLoader = powerMenuLoader;
        break;
    case "settingsToggle":
        if (widget.settingsLoader !== undefined)
            widget.settingsLoader = settingsLoader;
        break;
    case "powerProfileToggle":
        if (widget.powerProfile !== undefined)
            widget.powerProfile = powerProfile;
        break;
    }
```

All assignments use `undefined` guards (`if (widget.property !== undefined)`) so widgets that don't need a reference don't require API changes.

#### 3.4 Settings UI

Bar widget layout is configured in Settings > Bar > Widget layout. Each section (Left, Middle, Right) is rendered as a `LayoutSection` card (`Modules/Settings/Components/LayoutSection.qml`).

**LayoutSection card:**
- **Header row**: Section title + circular `+` button to toggle the widget picker dropdown
- **Placed widget pills**: M3 chip-style pills showing `drag_indicator` icon, widget icon, widget name, and a `close` X button
- **Widget picker dropdown**: Animated `MatusDetailHost` containing a `WidgetPickerDropdown` (`Modules/Settings/Components/WidgetPickerDropdown.qml`) with available widget chips
- **Drag reorder**: `DragHandler` on each placed pill — drag to a different position drops at the nearest centroid. A blue indicator line shows the drop target
- **Widget catalog**: 12 bar widgets defined in `BarSettings.qml` via `allWidgets` array with `{id, name, icon}` entries

The `LayoutSection` receives callbacks embedded in each model object (`_onAdd`, `_onClose`) to avoid QML Loader scope issues with inline Components. The dropdown content file (`WidgetPickerDropdown.qml`) accesses callbacks via `modelData._onAdd(id)` / `modelData._onClose()`.

---

### 4. Section-based panel positioning

Panels that are triggered by bar toggle widgets (Control Center, Notification Panel) dynamically anchor themselves to whichever bar section their toggle widget currently occupies.

#### 4.1 Anchor calculation

`getSectionAnchorX(section, panelWidth, overshootBuffer)` in `Bar.qml` computes the `WlrLayershell.margins.left` value for a panel:

```qml
function getSectionAnchorX(section, panelWidth, overshootBuffer) {
    var barW = _isFlat ? (width * MatusConfig.barWidth / 100) : width;
    var barLeft = _isFlat ? ((width - barW) / 2) : 0;
    var contentLeft = barLeft + Theming.barPadding;
    var contentRight = barLeft + barW - Theming.barPadding;
    var contentCenter = barLeft + barW / 2;

    if (section === "right")
        return Math.max(Theming.barPadding, contentRight - panelWidth - overshootBuffer);
    else if (section === "middle")
        return Math.max(Theming.barPadding, contentCenter - panelWidth / 2 - overshootBuffer);
    else
        return contentLeft;
}
```

The returned value positions the **PanelWindow's** left edge so the visible panel aligns flush with the bar section's anchor point.

#### 4.2 Section lookup

`getSectionForWidget(widgetId)` scans all three config arrays and returns which section a widget currently occupies:

```qml
function getSectionForWidget(widgetId) {
    if (MatusConfig.barLeftLayout.indexOf(widgetId) >= 0) return "left";
    if (MatusConfig.barMiddleLayout.indexOf(widgetId) >= 0) return "middle";
    if (MatusConfig.barRightLayout.indexOf(widgetId) >= 0) return "right";
    return "right"; // fallback
}
```

#### 4.3 Section-aware content positioning

Both ControlCenter and NotificationPanel maintain `_anchorSection`, set dynamically in `open()`:

```qml
_anchorSection = barWindow.getSectionForWidget("controlCenterToggle");
```

Three computed properties adapt the panel's geometry based on `_anchorSection`:

| Property | Right | Left | Middle |
|----------|-------|------|--------|
| `_effectiveOvershoot` | `_overshootBuffer` | `_overshootBuffer` | `_overshootBuffer * 2` |
| `_contentX` | `_overshootBuffer` | `0` | `_overshootBuffer` |
| `_transformOrigin` | `Item.TopRight` | `Item.TopLeft` | `Item.Top` |

Overshoot buffer placement per section:
- **Right**: buffer on LEFT of visible content (panel bounces rightward)
- **Left**: buffer on RIGHT of visible content (panel bounces leftward)
- **Middle**: buffer on BOTH sides (panel bounces outward from center)

This ensures the bounce animation has visible space to expand into without clipping against the screen edge.

The panel window width is `panelWidth + _effectiveOvershoot`, and the visible content rect sits at `_contentX` within that window. The `WlrLayershell.margins.left` returned by `getSectionAnchorX` already accounts for the buffer offset so the visible panel's relevant edge aligns with the section anchor.

#### 4.4 Data flow example

User moves `controlCenterToggle` from right section to left section in settings → `MatusConfig.barLeftLayout` now includes `"controlCenterToggle"`:
1. `open()` sets `_anchorSection = barWindow.getSectionForWidget("controlCenterToggle")` → `"left"`
2. `getSectionAnchorX("left", popupWidth, overshootBuffer)` → `contentLeft`
3. `contentRect.x` → `0` (flush left), `transformOrigin` → `Item.TopLeft`
4. Panel appears at the bar's left edge with overshoot buffer extending to the right

---

### 5. Hardware-aware widget visibility

Widgets that depend on hardware capabilities are conditionally hidden via `isWidgetVisible(widgetId)` in `Bar.qml`. This prevents instantiating widgets that have nothing to display.

| Widget ID | Visibility condition | Rationale |
|-----------|---------------------|-----------|
| `powerProfileToggle` | `MatusBatteryService.isPresent \|\| MatusPowerProfileService.available` | No battery and no power profile service means nothing to show |
| All others | Always visible | — |

The `Loader` delegates use `active: root.isWidgetVisible(modelData)` so unloaded widgets consume zero resources. Adding a new hardware-dependent widget requires adding a case to the `switch` in `isWidgetVisible`.

---

### 6. Sub-panels

Several panels are instantiated as children of `Bar.qml` and positioned relative to the bar. Each uses section-aware anchoring (see section 4) and `MatusPanelAnimation` for open/close transitions.

#### 6.1 Always-instantiated sub-panels

These panels are created at shell startup because their services must be available immediately:

| Panel | File | Namespace | Why always-loaded |
|-------|------|-----------|-------------------|
| Control Center | `Modules/ControlCenter/ControlCenter.qml` | `matushell:cc` / `matushell:cc:bg` | Holds references to Network, Bluetooth, Display, Audio services — must be ready for reactive updates |
| Notification Popups | `Modules/Notifications/NotificationPopups.qml` | `matushell:notifpopup` | Must respond to incoming notifications instantly |
| Notification Panel | `Modules/Notifications/NotificationPanel.qml` | `matushell:notifpanel` / `matushell:notifpanel:bg` | Must be ready to show notification history |
| Power Profile | `Modules/PowerProfile/PowerProfile.qml` | `matushell:powerprofile` / `matushell:powerprofile:bg` | Battery state and power profiles must be available immediately |

Each sub-panel has a background `PanelWindow` (full-screen click-to-close scrim) and a content `PanelWindow` (the actual popup). Both are pre-registered with the compositor on `Component.onCompleted` via a brief show/hide cycle.

The Power Profile panel follows the same section-aware positioning pattern as Control Center — it anchors to whichever bar section contains the `powerProfileToggle` widget and adapts overshoot buffers per section.

#### 6.2 Lazy-loaded sub-panels

These panels use `Loader { active: false }` with a `_pendingToggle` flag and 100ms `Timer` to handle the async Loader lifecycle:

| Panel | File | Namespace | Why lazy |
|-------|------|-----------|----------|
| Power Menu | `Modules/PowerMenu/PowerMenu.qml` | `matushell:powermenu` | Rarely accessed, heavy UI with hold-to-confirm actions |
| Settings | `Modules/Settings/Settings.qml` | `matushell:settings` | Rarely accessed, large module tree |

The Launcher (`Modules/Launcher/Launcher.qml`, namespace `matushell:launcher`) is also lazy-loaded but lives in `Modules/Drawers/Drawers.qml` rather than `Bar.qml`, since it uses a bottom-anchored hugging shape instead of bar-relative positioning.

---

### 7. Bar geometry and layout

#### 7.1 Content area

The widget content lives inside a single `Item { id: contentArea }` positioned dynamically per mode:

- **Flat**: `anchors.topMargin: _topPad + Theming.barPadding`, horizontally centered, width = `barWidth% - 2*barPadding`
- **Hugging**: `anchors.topMargin: Theming.barPadding`, full content area width `screenWidth - 2*barPadding`

`contentArea` has `height: Theming.barHeight`. Three `Row` containers (leftSection, middleSection, rightSection) are anchored inside it using `anchors.verticalCenter: parent.verticalCenter`.

#### 7.2 `barContentHeight`

The bar exposes `barContentHeight` as a public property, equal to `_contentHeight` (`Theming.barHeight + Theming.barPadding`). Other modules use this for vertical positioning:

- `ControlCenter.qml`: `WlrLayershell.margins.top = barWindow.barBottomY + padding`
- `NotificationPanel.qml`: same pattern
- `PowerProfile.qml`: same pattern

This property represents the visual content height only — it excludes top margin (flat) and bulge (hugging), so panels position against the visible bar edge.

#### 7.3 `barBottomY`

`barBottomY` = `_contentHeight + _topPad`. Used by panels as the Y anchor below the bar:
- Flat: `contentHeight + flatTopMargin` (the visible bottom of the bar background)
- Hugging: `contentHeight` (the flat bar bottom, above the RoundCorner bulge)

#### 7.4 `exclusiveZone`

The bar's `exclusiveZone` equals `_contentHeight + _topPad + _bottomPad`:
- **Flat**: windows pushed down by `contentHeight + topMargin + bottomMargin`
- **Hugging**: windows pushed down by `contentHeight` only (as top and bottom margins are 0) — the RoundCorner bulge is not reserved, windows tile behind the corner curves

#### 7.5 `implicitHeight`

The `PanelWindow.implicitHeight` is `_contentHeight + _bulge + _topPad + _bottomPad`:
- Flat: `_contentHeight + barFlatTopMargin + barFlatBottomMargin`
- Hugging: `_contentHeight + barHuggingStrength` (as flat margins are 0)

---

### 8. Configuration properties

All bar config properties are in `MatusConfig` with defaults in `MatusConfig.defaults`. Settings UI is in `Modules/Settings/BarSettings.qml` (and modular settings subpanels like `WorkspaceSettings.qml` and `TraySettings.qml`).

| Property | Type | Default | Range | Mode | Description |
|----------|------|---------|-------|------|-------------|
| `barMode` | `string` | `"flat"` | `"flat"`, `"hugging"` | — | Bar shape mode |
| `barHeight` | `int` | `36` | 20–50 | — | Status bar inner height |
| `barWidth` | `int` | `100` | 50–100 | flat | Bar width as % of screen width |
| `barFlatTopMargin` | `int` | `0` | 0–30 | flat | Top margin in px |
| `barFlatRadius` | `int` | `0` | 0–30 | flat | Corner radius in px |
| `barFlatBottomMargin` | `int` | `0` | 0–30 | flat | Bottom margin in px |
| `barHuggingStrength` | `int` | `25` | 0–120 | hugging | Corner curve radius in px |
| `wsPillBg` | `bool` | `true` | bool | — | Toggles background on workspace pills |
| `wsPillPad` | `int` | `16` | 0–40 | — | Custom padding for workspace pills |
| `barTrayCompact` | `bool` | `true` | bool | — | Collapses tray icons into an expandable arrow |
| `barTrayTintIcons` | `bool` | `false` | bool | — | Applies theme-tinting to system tray icons |
| `barLeftLayout` | `var` | see below | — | — | Left section widget IDs (JS array) |
| `barMiddleLayout` | `var` | see below | — | — | Middle section widget IDs (JS array) |
| `barRightLayout` | `var` | see below | — | — | Right section widget IDs (JS array) |

Default widget layouts:
- **Left**: `["powerMenuToggle", "powerProfileToggle", "themeToggle", "mediaPlayer", "colorPicker"]`
- **Middle**: `["clock", "workspaces", "weather"]`
- **Right**: `["systemTray", "controlCenterToggle", "dateWidget", "notificationToggle"]`

Settings are conditionally shown based on active mode:
- Flat-only: Bar width, Top margin, Rounded corners
- Hugging-only: Corner rounding (strength)

---

### 9. Adding new bar widgets

To add a new bar widget:

1. **Create the widget file** at `Modules/Bar/Widgets/<Name>.qml`:
   - Use `MatusBarWidget` as root for built-in hover/click/tooltip wiring, OR
   - Use `MatusIconButton` for icon-only toggle buttons, OR
   - Use a plain `Item` with explicit `implicitWidth`/`implicitHeight` for custom layouts (e.g. Workspaces)

2. **Register in the widget catalog** in `BarSettings.qml`:
   ```qml
   property var allWidgets: [
       ...
       {id: "myWidget", name: "My Widget", icon: "my_icon"},
   ]
   ```

3. **Wire external props** in `wireWidgetProps` in `Bar.qml` if the widget needs references:
    ```js
    case "myWidget":
        if (widget.myRef !== undefined)
            widget.myRef = myRef;
        break;
    ```

4. **Add hardware visibility guard** in `isWidgetVisible` in `Bar.qml` if the widget depends on hardware:
    ```js
    case "myWidget":
        return MyService.isAvailable;
    ```

5. **Add config alias** in `MatusConfig.qml` if the widget adds user-configurable behavior

---

### 10. Adding new bar settings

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

---

### 11. Screen corners

Separate from bar shape modes, the screen corners module (`Modules/ScreenCorners/ScreenCorners.qml`) renders black quarter-circle shapes at all four screen corners to simulate a laptop bezel with rounded edges.

#### Architecture

- 4 `PanelWindow`s per monitor (one per corner), created via `Variants { model: Quickshell.screens }`
- Each window uses `WlrLayershell.layer: WlrLayer.Overlay` (above all app windows)
- Namespace: `matushell:screencorners` (caught by existing `^matushell:.*` Hyprland layer rules)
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
