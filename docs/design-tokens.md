## Design Tokens

Single source of truth for all visual tokens in Matushell. Every font size, spacing, radius, dimension, opacity, duration, and easing curve must come from `Core/Theming.qml` — never hardcode visual values.

User-configurable scales are persisted in `Core/MatusConfig.qml` → `~/.config/Matushell/settings.json` and exposed via the Scaling and Transparency settings panels (`Modules/Settings/ScalingSettings.qml`, `Modules/Settings/TransparencySettings.qml`).

### When to read this doc

- Building any new UI component or module
- Modifying visual properties (font, spacing, radius, opacity)
- Adding new tokens to the system
- Understanding how the scale system works

---

### 1. Scale system

Four independent scales, all integer 0-10, default 5. Each feeds a multiplier in `Theming.qml`.

| Scale | Config property | Multiplier formula | Scale 0 | Scale 5 (default) | Scale 10 |
|-------|----------------|-------------------|---------|-------------------|----------|
| Font | `fontScale` | `0.6 + (scale * 0.08)` | 0.6x | 1.0x | 1.4x |
| Padding | `paddingScale` | `0.6 + (scale * 0.08)` | 0.6x | 1.0x | 1.4x |
| Spacing | `spacingScale` | `0.6 + (scale * 0.08)` | 0.6x | 1.0x | 1.4x |
| Radius | `radiusScale` | `scale / 5.0` | 0.0x (sharp) | 1.0x | 2.0x |

Animation settings (separate from the 4 scales):

| Setting | Config property | Range | Default |
|---------|----------------|-------|---------|
| Motion style | `animOvershootEnabled` | bool | `true` (Expressive) |
| Duration scale | `animSpeedScale` | 50-200% | 100% |
| Overshoot strength | `animOvershootStrength` | 0-200% | 100% |

---

### 2. Font families

| Token | Value | Usage |
|-------|-------|-------|
| `fontFamily` | `flexLoader.name` | All body text (resolves to Google Sans Flex) |
| `fontFamilyMono` | `"Google Sans Code"` | Monospace (not yet used) |
| `fontFamilyNerd` | `"JetBrainsMono Nerd Font"` | Nerd icons (not yet used) |
| `fontFamilyIcon` | `"Material Symbols Rounded"` | All icons |

#### Font weights

All font weight tokens use standard Qt font weight values.

| Token | Value | Description |
|-------|-------|-------------|
| `fontWeightLight` | `Font.Light` | Lightweight titles or secondary metadata |
| `fontWeightNormal` | `Font.Normal` | Default body text |
| `fontWeightMedium` | `Font.Medium` | Emphasized row labels, bold text equivalents |
| `fontWeightDemiBold` | `Font.DemiBold` | High emphasis panel headers |
| `fontWeightBold` | `Font.Bold` | Strong contrast headers or OSD elements |

#### Variable font axes

Forward-looking tokens designed for variable font configurations when running on Qt 6.7+ (using `Font.variableAxes`).

| Token | Value | Usage |
|-------|-------|-------|
| `fontAxesRegular` | `{"wght": 450, "wdth": 100}` | Standard weight and width tuning |
| `fontAxesMedium` | `{"wght": 500, "wdth": 100}` | Medium weight adjustment |
| `fontAxesDemiBold` | `{"wght": 550, "wdth": 100}` | Demi-bold weight adjustment |
| `fontAxesBold` | `{"wght": 700, "wdth": 100}` | Strong bold weight adjustment |

---

### 3. Typography tokens

#### Font size tokens

Scaled by `fontMultiplier`. Aligning with `end4` (M3 Expressive) tokens:

| Token | Base (px) | At 1.0x | Usage |
|-------|-----------|---------|-------|
| `fontSizeSmallest` | 10 | 10 | Extra small badge/count overlay text |
| `fontSizeSmaller` | 12 | 12 | AM/PM, calendar details |
| `fontSizeSmallie` | 13 | 13 | Mini status row text, sub-labels |
| `fontSizeSmall` | 15 | 15 | Standard buttons, input labels, default body text |
| `fontSizeNormal` | 16 | 16 | Normal body text, lyrics text, chat bubble text |
| `fontSizeLarge` | 17 | 17 | Main status clock, settings sections |
| `fontSizeLarger` | 19 | 19 | Section headers, list headings |
| `fontSizeHuge` | 22 | 22 | Window titles, main dialog headings |
| `fontSizeHugeass` | 23 | 23 | Major control actions, clock layouts |
| `fontSizeTitle` | 22 | 22 | Aliased to `fontSizeHuge` |

##### Legacy Font Size Mappings (Compatibility Aliases)

Legacy font sizes map directly to the scaled-up `end4` tokens to make the shell fonts appear larger at default scales (equivalent to the old font scale 7):

* `fontSizeSm` maps to `fontSizeSmallie` (13px, was 12px)
* `fontSize` maps to `fontSizeNormal` (16px, was 14px)
* `fontSizeMd` maps to `fontSizeLarger` (19px, was 16px)
* `fontSizeLg` maps to `fontSizeHuge` (22px, was 18px)
* `fontSizeXl` maps to `fontSizeHugeass` (23px, was 20px)
* `fontSizeXxl` maps to 26px (was 22px)

#### Icon size tokens

Scaled by `fontMultiplier` (same as font sizes — icons scale with text).

| Token | Base (px) | At 1.0x | Usage |
|-------|-----------|---------|-------|
| `iconSizeSm` | 16 | 16 | Standard icons, chevrons, button icons |
| `iconSize` | 18 | 18 | Device icons, signal icons |
| `iconSizeMd` | 20 | 20 | Medium icons |
| `iconSizeLg` | 24 | 24 | Large icons |
| `iconSizeXl` | 32 | 32 | Hero icons (WiFi, Bluetooth, Audio empty states) |

---

### 4. Spacing tokens

Scaled by `spacingMultiplier`.

| Token | Base | At 1.0x | Usage |
|-------|------|---------|-------|
| `spacingSm` | 4 | 4 | Tight gaps, sub-elements |
| `spacing` | 8 | 8 | Standard gaps |
| `spacingMd` | 12 | 12 | Section padding, row margins |
| `spacingLg` | 16 | 16 | Panel-level gaps |
| `spacingXl` | 20 | 20 | Panel margins |

Tight layouts (`spacing: 0`, `1`, or `2`) are allowed inline for sub-element columns where items are visually grouped.

---

### 5. Radius tokens

Scaled by `radiusMultiplier`. `radiusPill` is always 999 regardless of scale.

| Token | Base | At 1.0x | Range | Usage |
|-------|------|---------|-------|-------|
| `radiusTrack` | 4 | 4 | 0-8 | Slider tracks, progress bars |
| `radiusHandle` | 5 | 5 | 0-10 | Slider handles, scrollbar |
| `radiusSm` | 8 | 8 | 0-16 | Tooltips, text inputs |
| `radius` | 12 | 12 | 0-24 | Cards, buttons, rows, list items |
| `radiusLg` | 20 | 20 | 0-40 | Panels, modals |
| `radiusLockCard` | 75 | 75 | 0-150 | Lockscreen card |
| `radiusPill` | 999 | 999 | always | Pills, scan buttons |

---

### 6. Dimension tokens

Scaled by `paddingMultiplier`. These define component heights, icon circles, toggles, and bar dimensions.

| Token | Base | At 1.0x | Usage |
|-------|------|---------|-------|
| `rowHeight` | 48 | 48 | Standard row/card height |
| `rowHeightSlim` | 40 | 40 | Button height |
| `rowHeightTall` | 56 | 56 | Control/toggle row height |
| `rowHeightXtall` | 72 | 72 | Row with subtitle or extra content |
| `rowHeightSliderTall` | 60 | 60 | Slider row (title only) |
| `rowHeightSliderXtall` | 82 | 82 | Slider row (title + subtitle) |
| `iconCircleSize` | 32 | 32 | Icon circle diameter |
| `toggleWidth` | 47 | 47 | Toggle switch width |
| `toggleHeight` | 29 | 29 | Toggle switch height |
| `toggleOutlineWidth` | 2 (unscaled) | 2 | Toggle switch outline width (off state only) |
| `barHeight` | 35 | 35 | Status bar height |
| `barPillHeight` | 25 | 25 | Pill widget height inside the bar (MatusPillBarWidget) |
| `barPadding` | 8 | 8 | Bar inner padding |
| `barMargin` | 10 | 10 | Bar outer margin |
| `barMarginSide` | 20 | 20 | Bar side margin |
| `panelPadding` | 14 | 14 | Panel inner padding (Control Center, Notification Panel) |
| `panelPaddingLg` | 18 | 18 | Launcher panel inner padding |
| `progressSize` | 48 | 48 | Circular progress indicator outer diameter |
| `progressThickness` | 4 | 4 | Circular/linear progress indicator track thickness |

Icon circle radius is always `iconCircleSize / 2`. Reset button size is `iconCircleSize * 0.75`.

---

### 7. Opacity tokens

Not scaled — fixed values.

| Token | Value | Usage |
|-------|-------|-------|
| `opacityHover` | 0.08 | Hover state overlay |
| `opacityPress` | 0.12 | Press state overlay |
| `opacityDisabled` | 0.38 | Disabled elements |
| `opacityHint` | 0.6 | Hints, secondary elements |
| `opacitySecondary` | 0.7 | Scrollbar, muted text |
| `opacityScrim` | 0.4 | Connection state bars |
| `opacityScrimHeavy` | 0.5 | *(currently unused — retained for future re-introduction)* |
| `opacityScrimModal` | 0.45 | *(currently unused — retained for future re-introduction)* |
| `opacityOsBg` | 0.85 | OSD backgrounds |

#### Panel and bar transparency

User-configurable transparency for the status bar and all panel surfaces. These are **not** Theming tokens — they live in `MatusConfig` because they are persisted user preferences, not design-system values.

| Config property | Default | Range | Applied to |
|----------------|---------|-------|------------|
| `barTransparency` | 1.0 (opaque) | 0.1–1.0 | `Theming.withAlpha(Theming.surface, MatusConfig.barTransparency)` on a child `Rectangle` inside the Bar's transparent `PanelWindow` |
| `panelTransparency` | 1.0 (opaque) | 0.1–1.0 | `Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)` on all panel content backgrounds |
| `lockTransparency` | 0.85 | 0.5–1.0 | `Theming.withAlpha(Theming.surface, MatusConfig.lockTransparency)` on lockscreen card |
| `layerTransparency` | 1.0 (opaque) | 0–1.0 | `Theming.withAlpha(color, MatusConfig.layerTransparency)` on pills, buttons (excluding filled variant), and row backgrounds |

**Which surfaces use `panelTransparency`:**
- Control Center content panel
- Notification Panel content
- Settings panel
- Launcher drawer (ShapePath `fillColor`)
- Power Menu
- Confirm action popup (modal)
- Wi-Fi password popup (modal)
- Tooltip popup
- Notification popups

**Which surfaces are excluded:**
- **Lockscreen** — has its own `lockTransparency` slider (different range, higher minimum)
- **OSD** — uses fixed `Theming.opacityOsBg` (0.85), floating overlay
- **Scrims/dim backgrounds** — *(currently removed; see note below)*

**Scrims removed:** All panel scrims (Settings, PowerMenu, WifiPasswordPopup, ConfirmActionPopup, and bar scrim overlay) have been temporarily removed during the bar overhaul. The `opacityScrimHeavy` and `opacityScrimModal` tokens and the compositor blur pattern in `docs/system-integration.md` are retained as reference for future re-introduction. See `docs/bar.md` for the current bar architecture.

**When adding a new panel or modal popup**, its content background must use `MatusConfig.panelTransparency` via `Theming.withAlpha()`:
```qml
color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
```
If the surface uses `Theming.surface` instead of `surfaceContainer`, keep that distinction:
```qml
color: Theming.withAlpha(Theming.surface, MatusConfig.panelTransparency)
```

#### Bar shape configuration

User-configurable bar layout properties. These are **not** Theming tokens — they live in `MatusConfig` because they are persisted user preferences controlling bar layout behavior. See `docs/bar.md` for the full architecture.

| Config property | Type | Default | Range | Description |
|----------------|---------|---------|-------|-------------|
| `barMode` | `string` | `"flat"` | `"flat"`, `"hugging"` | Bar shape mode |
| `barWidth` | `int` | `100` | 50–100 | Bar width as % of screen width (flat only) |
| `barHuggingStrength` | `int` | `25` | 0–120 | Corner curve radius in px (hugging only) |
| `barFlatTopMargin` | `int` | `0` | 0–30 | Top margin in px (flat only) |
| `barFlatRadius` | `int` | `0` | 0–30 | Corner radius in px (flat only) |
| `barFlatBottomMargin` | `int` | `0` | 0–30 | Bottom margin in px (flat only) |
| `barLeftLayout` | `var` | `["powerMenuToggle", "powerPanel", "mediaPlayer", "systemMonitor"]` | — | Left section widget IDs (JS array) |
| `barMiddleLayout` | `var` | `["clock", "workspaces", "weather"]` | — | Middle section widget IDs (JS array) |
| `barRightLayout` | `var` | `["dateWidget", "controlCenterToggle", "settingsToggle", "notificationToggle"]` | — | Right section widget IDs (JS array) |

Settings UI is in `Modules/Settings/BarSettings.qml`. Widgets are added/removed/reordered via `LayoutSection` and `WidgetPickerDropdown` components in `Modules/Settings/Components/`.

#### Screen corner configuration

User-configurable screen corner rounding properties. These are **not** Theming tokens — they live in `MatusConfig` because they are persisted user preferences. See `docs/bar.md` section 9 for details.

| Config property | Type | Default | Range | Description |
|----------------|---------|---------|-------|-------------|
| `screenCornerMode` | `int` | `2` | 0=Off, 1=Always, 2=Auto | Visibility mode (auto hides on fullscreen) |
| `screenCornerRadius` | `int` | `23` | 5–50 | Corner curve radius in px |

Settings UI is in `Modules/Settings/AppearanceSettings.qml`. The screen corners module is in `Modules/ScreenCorners/ScreenCorners.qml`.

---

### 8. Animation tokens

Animation tokens (motion curves, plain durations, plain easings, overshoot) are documented in a dedicated reference:

- **Motion curve tokens** (`motionCurve*`) — scheme-aware curves that switch between Expressive/Standard. See `docs/global-animation.md` section 2.
- **Motion duration tokens** (`motionDuration*`) — paired durations for motion curves. See `docs/global-animation.md` section 2.
- **Plain duration tokens** (`plainDuration*`) — non-scheme M3 durations for simple transitions. See `docs/global-animation.md` section 3.
- **Plain easing tokens** (`plainEasing*`) — non-spring easing curves for specific motion patterns. See `docs/global-animation.md` section 4.
- **Overshoot tokens** (`panelOvershoot*`) — amplification and buffer for panel bounce. See `docs/global-animation.md` section 5.

---

### 9. Color tokens

Colors come from `matugen` and are not scaled. See `Core/Theming.qml` sections "Theme Management" for the full palette. Use `Theming.withAlpha(color, opacity)` for semi-transparent colors.

---

### 10. Rules

#### Never hardcode visual values

Every font size, spacing, radius, dimension, opacity, duration, and easing curve must use a `Theming.*` token. If no token fits, add one to `Core/Theming.qml` with a clear name and document it here.

Exceptions where small inline values are acceptable:
- `spacing: 0`, `1`, `2` in tight sub-element columns
- `anchors.margins` derived from tokens (e.g. `Theming.spacingXl + Theming.spacingMd`)
- `Math.round()` wrappers around token-derived calculations

#### Adding new tokens

1. Add the property to `Core/Theming.qml` in the correct section with a comment
2. Use the appropriate multiplier (`fontMultiplier`, `paddingMultiplier`, `spacingMultiplier`, `radiusMultiplier`)
3. For unscaled values (opacity, fixed dimensions), use `readonly property`
4. Document the new token in this file
5. Run `./scripts/check.sh` to verify formatting

#### When a new token is NOT needed

- The value can be expressed as a combination of existing tokens (e.g. `iconCircleSize / 2`)
- It's a one-off decorative value that doesn't benefit from scaling (e.g. workspace pill opacity 0.3)
- It's a structural layout value (e.g. `anchors.fill: parent`, `width: parent.width`)
