## Design Tokens

Single source of truth for all visual tokens in Matushell. Every font size, spacing, radius, dimension, opacity, duration, and easing curve must come from `Core/Theming.qml` — never hardcode visual values.

User-configurable scales are persisted in `Core/MatusConfig.qml` → `~/.config/Matushell/settings.json` and exposed via the Appearance settings panel (`Modules/Settings/AppearanceSettings.qml`).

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
| `fontFamily` | `"Google Sans"` | All body text |
| `fontFamilyMono` | `"Google Sans Code"` | Monospace (not yet used) |
| `fontFamilyNerd` | `"JetBrainsMono Nerd Font"` | Nerd icons (not yet used) |
| `fontFamilyIcon` | `"Material Symbols Rounded"` | All icons |
| `fontFamilyFlex` | `"Roboto Flex"` | Variable/flex fonts (not yet used) |

---

### 3. Font size tokens

Scaled by `fontMultiplier`. All sizes step by 2. Minimum is 12px for metadata.

| Token | Base (px) | At 1.0x | Usage |
|-------|-----------|---------|-------|
| `fontSizeSm` | 12 | 12 | Metadata only (security info, device details) |
| `fontSize` | 14 | 14 | Body text, labels, section titles |
| `fontSizeMd` | 16 | 16 | Emphasized text, component text |
| `fontSizeLg` | 18 | 18 | Panel titles |
| `fontSizeXl` | 20 | 20 | Hero labels |
| `fontSizeXxl` | 22 | 22 | OSD text |

### Icon size tokens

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
| `radiusLg` | 18 | 18 | 0-36 | Panels, modals |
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
| `toggleWidth` | 46 | 46 | Toggle switch width |
| `toggleHeight` | 26 | 26 | Toggle switch height |
| `barHeight` | 35 | 35 | Status bar height |
| `barPadding` | 8 | 8 | Bar inner padding |
| `barMargin` | 10 | 10 | Bar outer margin |
| `barMarginSide` | 20 | 20 | Bar side margin |
| `panelPadding` | 14 | 14 | Panel inner padding (Control Center, Notification Panel) |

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
| `opacityScrimHeavy` | 0.5 | Settings scrim |
| `opacityScrimModal` | 0.45 | Modal scrims |
| `opacityOsBg` | 0.85 | OSD backgrounds |

---

### 8. Duration tokens

All scaled by `MatusConfig.animSpeedScale / 100`. Uses `Math.max(1, ...)` to prevent zero-duration.

#### Short tier (small utility transitions)

| Token | Base (ms) | M3 Equivalent | Usage |
|-------|-----------|---------------|-------|
| `durationShort1` | 50 | md.sys.motion.duration.short1 | Minimal utility transitions |
| `durationShort2` | 100 | md.sys.motion.duration.short2 | Quick toggles |
| `durationShort3` | 150 | md.sys.motion.duration.short3 | Micro-interactions (toggles, hover, tooltips) |
| `durationShort4` | 200 | md.sys.motion.duration.short4 | Slightly longer micro-interactions |

#### Medium tier (medium-area transitions)

| Token | Base (ms) | M3 Equivalent | Usage |
|-------|-----------|---------------|-------|
| `durationMedium1` | 250 | md.sys.motion.duration.medium1 | General-purpose transitions |
| `durationMedium2` | 300 | md.sys.motion.duration.medium2 | Standard transitions |
| `durationMedium3` | 350 | md.sys.motion.duration.medium3 | Longer color fades |
| `durationMedium4` | 400 | md.sys.motion.duration.medium4 | Extended medium transitions |

#### Long tier (large expressive transitions)

| Token | Base (ms) | M3 Equivalent | Usage |
|-------|-----------|---------------|-------|
| `durationLong1` | 450 | md.sys.motion.duration.long1 | Large transitions |
| `durationLong2` | 500 | md.sys.motion.duration.long2 | Expressive transitions |
| `durationLong3` | 550 | md.sys.motion.duration.long3 | Extended expressive |
| `durationLong4` | 600 | md.sys.motion.duration.long4 | Maximum standard duration |

#### Extra Long tier (ambient, non-user-driven)

| Token | Base (ms) | Usage |
|-------|-----------|-------|
| `durationExtraLong1` | 700 | Hyprland ambient transitions |
| `durationExtraLong2` | 800 | Extended ambient |
| `durationExtraLong3` | 900 | Long ambient |
| `durationExtraLong4` | 1000 | Maximum ambient duration |

#### Legacy aliases

| Old token | Maps to |
|-----------|---------|
| `animDurationShort` | `durationShort3` (150ms) |
| `animDurationMedium` | `durationMedium1` (250ms) |
| `animDurationLong` | `durationMedium3` (350ms) |

---

### 9. Spring tokens

M3 spring-based motion system. See `docs/m3-specs.md` for the raw M3 spec, `docs/global-animation.md` for the complete animation system reference.

Springs are the primary motion mechanism. Each spring provides both a curve and a paired duration. Springs are **bidirectional** — same curve and duration for both enter/exit, expand/collapse.

#### Speed → component scale

| Speed | Component scale |
|-------|----------------|
| **Fast** | Small components (buttons, cards, tooltips, detail sections) |
| **Default** | Partial-screen coverage (panels, modals, bottom sheets) |
| **Slow** | Full-screen transitions |

#### Category → property type

| Category | Animates | Overshoots? |
|----------|----------|-------------|
| **Spatial** | Position, rotation, size, corners | Yes (Expressive), No (Standard) |
| **Effects** | Color, opacity | Never |

**Shell UI convention:** All Quickshell panels and components use `springFast*` tokens. The `springDefault*` and `springSlow*` tokens are reserved for compositor-level transitions (Hyprland workspace switches, full-screen animations).

#### Spring curve tokens

Auto-switch between Expressive and Standard based on `animOvershootEnabled`:

**Spatial:**

| Token | Expressive curve | Standard curve |
|-------|-----------------|----------------|
| `springFastSpatial` | `[0.42, 1.67, 0.21, 0.9, 1, 1]` | `[0.27, 1.06, 0.18, 1, 1, 1]` |
| `springDefaultSpatial` | `[0.38, 1.21, 0.22, 1, 1, 1]` | `[0.27, 1.06, 0.18, 1, 1, 1]` |
| `springSlowSpatial` | `[0.39, 1.29, 0.35, 0.98, 1, 1]` | `[0.27, 1.06, 0.18, 1, 1, 1]` |

**Effects** (identical in both schemes):

| Token | Curve |
|-------|-------|
| `springFastEffects` | `[0.31, 0.94, 0.34, 1, 1, 1]` |
| `springDefaultEffects` | `[0.34, 0.80, 0.34, 1, 1, 1]` |
| `springSlowEffects` | `[0.34, 0.88, 0.34, 1, 1, 1]` |

#### Spring duration tokens

Paired M3 recommended durations, scaled by `animSpeedScale`:

| Token | Base (ms) | Scheme-dependent? |
|-------|-----------|-------------------|
| `springDurationFastSpatial` | 350 | No |
| `springDurationDefaultSpatial` | 500 | No |
| `springDurationSlowSpatial` | 650 (Expressive) / 750 (Standard) | Yes |
| `springDurationFastEffects` | 150 | No |
| `springDurationDefaultEffects` | 200 | No |
| `springDurationSlowEffects` | 300 | No |

---

### 10. Legacy easing tokens

M2-era easing curves for non-spring cases (path animations, specific motion patterns). See `docs/m3-specs.md` for the raw specification.

#### Standard family

| Token | Control points | M3 Name | Usage |
|-------|---------------|---------|-------|
| `easingStandard` | `[0.2, 0, 0, 1, 1, 1]` | Standard | Begin and end on screen |
| `easingStandardDecel` | `[0, 0, 0, 1, 1, 1]` | Standard decelerate | Enter screen |
| `easingStandardAccel` | `[0.3, 0, 1, 1, 1, 1]` | Standard accelerate | Exit screen |

#### Emphasized family

| Token | Control points | M3 Name | Usage |
|-------|---------------|---------|-------|
| `easingEmphasized` | `[0.2, 0.6, 0, 1, 1, 1]` | Emphasized | Begin and end on screen |
| `easingEmphasizedDecel` | `[0.05, 0.7, 0.1, 1, 1, 1]` | Emphasized decelerate | Enter screen |
| `easingEmphasizedAccel` | `[0.3, 0, 0.8, 0.15, 1, 1]` | Emphasized accelerate | Exit screen |

#### Legacy aliases

| Old token | Maps to |
|-----------|---------|
| `animEasingStandard` | `easingStandard` |
| `animEasingEmphasizedDecel` | `easingEmphasizedDecel` |
| `animEasingEmphasizedAccel` | `easingEmphasizedAccel` |
| `animEasingExpressiveDefaultSpatial` | `easingExpressiveDefaultSpatial` |
| `animEasingExpressiveFastSpatial` | `easingExpressiveFastSpatial` |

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

#### Color tokens

Colors come from `matugen` and are not scaled. See `Core/Theming.qml` sections "Theme Management" for the full palette. Use `Theming.withAlpha(color, opacity)` for semi-transparent colors.
