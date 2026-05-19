# M3 Refactor Plan

Living document tracking the full M3 (Material 3 Expressive) migration for Matushell.
Reference: `docs/m3-specs.md` for raw M3 specifications.

## Status

- [x] Phase 1: Border Removal
- [x] Phase 2: Token System Expansion
- [x] Phase 3: Component Migration
- [ ] Phase 4: Settings UI (AppearanceSettings)

## Design Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Motion style naming | "Expressive" = bouncy, "Standard" = clean | Maps to M3 motion variants |
| Font sizing | In twos, 12px minimum for metadata, 14px for body | Readable on desktop, consistent stepping |
| Border philosophy | Remove borders, use color separation | M3 components are borderless |
| Border exceptions | Text inputs keep borders | Input fields need visual boundary |
| Active/connected state | Background color shift to `primaryContainer` | M3 approach, no border highlight |
| UI scaling | 4 independent scales: font, padding, spacing, radius | Granular user control |
| Scale range | All 0-10 integer, default 5 (= 1.0x multiplier) | Simple slider UX |
| Radius scale | 0 = fully sharp, 10 = 2.0x roundness | 0 is valid for sharp lovers |
| Default large radius | 18px (was 20) | Slightly tighter, better proportions |
| Mono font | Google Sans Code (not used yet) | Per personal preference |
| Nerd font | JetBrainsMono Nerd Font (not used yet) | Better nerd icons |
| Font scaling formula | `0.6 + (scale * 0.08)` → range 0.6x-1.4x | Scale 0 not zero text, scale 5 = 1.0x |
| Padding scaling formula | `0.6 + (scale * 0.08)` → range 0.6x-1.4x | Same as font |
| Spacing scaling formula | `0.6 + (scale * 0.08)` → range 0.6x-1.4x | Same as font |
| Radius scaling formula | `scale / 5.0` → range 0.0x-2.0x | Scale 0 = sharp, scale 5 = 1.0x, scale 10 = 2.0x |

## Scale System

All 4 scales use integer 0-10 for consistent UI slider controls.

| Scale | MatusConfig Property | Multiplier Formula | Scale 0 | Scale 5 (default) | Scale 10 |
|-------|---------------------|--------------------|---------|--------------------|----------|
| Font | `fontScale` | `0.6 + (scale * 0.08)` | 0.6x | 1.0x | 1.4x |
| Padding | `paddingScale` | `0.6 + (scale * 0.08)` | 0.6x | 1.0x | 1.4x |
| Spacing | `spacingScale` | `0.6 + (scale * 0.08)` | 0.6x | 1.0x | 1.4x |
| Radius | `radiusScale` | `scale / 5.0` | 0.0x (sharp) | 1.0x | 2.0x |

Existing animation settings remain unchanged:
- `animSpeedScale` (int 50-200, default 100)
- `animOvershootEnabled` (bool, default true) → future rename to `motionStyle`
- `animOvershootStrength` (int 0-200, default 100)

---

## Phase 1: Border Removal

### Keep borders on (4 instances)

| File | Element | Reason |
|------|---------|--------|
| `Settings/WeatherSettings.qml` | TextInput | Input field boundary |
| `Settings/NightLightSettings.qml` | TimeInput x2 | Input field boundary |
| `CC/Widgets/WifiPasswordPopup.qml` | Password input | Input field boundary |
| `Components/MatusSliderRow.qml` | Slider handle | Visual indicator |

### Remove borders from (22 instances across 14 files)

#### Shared Components

| File | Line(s) | Element | Active state replacement |
|------|---------|---------|--------------------------|
| `Components/MatusButton.qml` | 37-38 | Root Rectangle | active → `primaryContainer` bg |
| `Components/MatusControlRow.qml` | 25-26 | Root Rectangle | N/A |
| `Components/MatusSettingsRow.qml` | 20-21 | Root Rectangle | N/A |
| `Components/MatusSliderRow.qml` | 42-43 | Root Rectangle | N/A |
| `Components/MatusTooltip.qml` | 146-147 | Tooltip background | N/A |

#### Panels

| File | Line(s) | Element |
|------|---------|---------|
| `CC/ControlCenter.qml` | 172-173 | contentRect |
| `Settings/Settings.qml` | 84-85 | Settings panel rect |

#### Control Center

| File | Line(s) | Element | Active state replacement |
|------|---------|---------|--------------------------|
| `CC/Components/AudioDeviceList.qml` | 25-26, 96-97 | Root + device delegate | default → `primaryContainer` bg |
| `CC/Components/ConfirmActionPopup.qml` | 88-89, 152-153, 180 | Modal + cancel + confirm buttons | N/A |
| `CC/Widgets/BluetoothDetail.qml` | 20-21, 52-53, 137-138, 322-323, 481 | Root, scan btn, paired/available delegates, connection bar | connected → `primaryContainer` bg |
| `CC/Widgets/NetworkDetail.qml` | 26-27, 187-188, 234-235, 512-513 | Root, scan btn, network delegate, connection bar | connected → `primaryContainer` bg |
| `CC/Widgets/WifiPasswordPopup.qml` | 131-132, 257-258, 285 | Modal + cancel + connect buttons | N/A |

### Active/connected state mapping

Current: `border.width: 2` + `border.color: Theming.primary`
New: background color shift

| Component | Current bg | Active bg |
|-----------|-----------|-----------|
| MatusButton (active) | `surfaceContainerHigh` | `primaryContainer` |
| Network delegate (connected) | `surface` | `primaryContainer` |
| Bluetooth delegate (connected) | `surface` | `primaryContainer` |
| Audio device (default) | `surface` | `primaryContainer` |
| Connection state bars | `withAlpha(scrim, 0.4)` | same + no border |

---

## Phase 2: Token System Expansion

### Core/Theming.qml - New Token Architecture

#### Font families

```qml
readonly property string fontFamily: "Google Sans"
readonly property string fontFamilyMono: "Google Sans Code"
readonly property string fontFamilyNerd: "JetBrainsMono Nerd Font"
readonly property string fontFamilyIcon: "Material Symbols Rounded"
readonly property string fontFamilyFlex: "Roboto Flex"
```

#### Font size tokens (base values, scaled by fontScale)

| Token | Base (px) | At 1.0x | Usage |
|-------|-----------|---------|-------|
| `fontSizeSm` | 12 | 12 | Metadata only (security info, device details) |
| `fontSize` | 14 | 14 | Body text, labels, section titles |
| `fontSizeMd` | 16 | 16 | Emphasized text, component text |
| `fontSizeLg` | 18 | 18 | Panel titles |
| `fontSizeXl` | 20 | 20 | Hero labels |
| `fontSizeXxl` | 22 | 22 | OSD text |

#### Icon size tokens (base values, scaled by fontScale)

| Token | Base (px) | At 1.0x | Usage |
|-------|-----------|---------|-------|
| `iconSizeSm` | 16 | 16 | Standard icons, chevrons, button icons |
| `iconSize` | 18 | 18 | Device icons, signal icons |
| `iconSizeMd` | 20 | 20 | Medium icons |
| `iconSizeLg` | 24 | 24 | Large icons |
| `iconSizeXl` | 32 | 32 | Hero icons (WiFi, Bluetooth, Audio empty states) |

All computed as `Math.round(base * fontMultiplier)` where `fontMultiplier = 0.6 + (MatusConfig.fontScale * 0.08)`.

#### Spacing tokens (base values, scaled by spacingScale)

| Token | Base | At 1.0x | Usage |
|-------|------|---------|-------|
| `spacingSm` | 4 | 4 | Tight gaps, sub-elements |
| `spacing` | 8 | 8 | Standard gaps |
| `spacingMd` | 12 | 12 | Section padding, row margins |
| `spacingLg` | 16 | 16 | Panel-level gaps |
| `spacingXl` | 20 | 20 | Panel margins |

All computed as `Math.round(base * spacingMultiplier)` where `spacingMultiplier = 0.6 + (MatusConfig.spacingScale * 0.08)`.

#### Radius tokens (base values, scaled by radiusScale)

| Token | Base | At 1.0x | Range | Usage |
|-------|------|---------|-------|-------|
| `radiusTrack` | 4 | 4 | 0-8 | Slider tracks, progress bars |
| `radiusHandle` | 5 | 5 | 0-10 | Slider handles, scrollbar |
| `radiusSm` | 8 | 8 | 0-16 | Tooltips, text inputs |
| `radius` | 12 | 12 | 0-24 | Cards, buttons, rows, list items |
| `radiusLg` | 18 | 18 | 0-36 | Panels, modals |
| `radiusPill` | 999 | 999 | always | Pills, scan buttons |

All computed as `Math.round(base * radiusMultiplier)` where `radiusMultiplier = MatusConfig.radiusScale / 5.0`.
Exception: `radiusPill` is always 999 regardless of scale.

#### Padding tokens (base values, scaled by paddingScale)

| Token | Base | At 1.0x | Usage |
|-------|------|---------|-------|
| `rowHeight` | 48 | 48 | Standard row/card height |
| `rowHeightSlim` | 40 | 40 | Button height |
| `rowHeightTall` | 56 | 56 | Slider row (no subtitle) |
| `rowHeightXtall` | 72 | 72 | Slider row (with subtitle) |
| `iconCircleSize` | 32 | 32 | Icon circle diameter |
| `toggleWidth` | 46 | 46 | Toggle switch width |
| `toggleHeight` | 26 | 26 | Toggle switch height |
| `barHeight` | 35 | 35 | Status bar height |
| `barPadding` | 8 | 8 | Bar inner padding |
| `barMargin` | 10 | 10 | Bar outer margin |
| `barMarginSide` | 20 | 20 | Bar side margin |

All computed as `Math.round(base * paddingMultiplier)` where `paddingMultiplier = 0.6 + (MatusConfig.paddingScale * 0.08)`.

#### Opacity tokens (not scaled)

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

### Core/Theming.qml - M3 Duration Tokens

All scaled by `MatusConfig.animSpeedScale / 100`.

| Token | Base (ms) | M3 Equivalent |
|-------|-----------|---------------|
| `durationShort1` | 50 | md.sys.motion.duration.short1 |
| `durationShort2` | 100 | md.sys.motion.duration.short2 |
| `durationShort3` | 150 | md.sys.motion.duration.short3 |
| `durationShort4` | 200 | md.sys.motion.duration.short4 |
| `durationMedium1` | 250 | md.sys.motion.duration.medium1 |
| `durationMedium2` | 300 | md.sys.motion.duration.medium2 |
| `durationMedium3` | 350 | md.sys.motion.duration.medium3 |
| `durationMedium4` | 400 | md.sys.motion.duration.medium4 |
| `durationLong1` | 450 | md.sys.motion.duration.long1 |
| `durationLong2` | 500 | md.sys.motion.duration.long2 |
| `durationLong3` | 550 | md.sys.motion.duration.long3 |
| `durationLong4` | 600 | md.sys.motion.duration.long4 |
| `durationExtraLong1` | 700 | Extra-long ambient |
| `durationExtraLong2` | 800 | Extra-long ambient |
| `durationExtraLong3` | 900 | Extra-long ambient |
| `durationExtraLong4` | 1000 | Extra-long ambient |

### Core/Theming.qml - M3 Easing Tokens

All as `Easing.BezierSpline` with control point arrays.

#### Already existing (M3-aligned)

| Token | Control Points | M3 Name |
|-------|---------------|---------|
| `easingStandard` | `[0.2, 0, 0, 1, 1, 1]` | Standard |
| `easingEmphasizedDecel` | `[0.05, 0.7, 0.1, 1, 1, 1]` | Emphasized decelerate |
| `easingEmphasizedAccel` | `[0.3, 0, 0.8, 0.15, 1, 1]` | Emphasized accelerate |
| `easingExpressiveDefaultSpatial` | `[0.38, 1.21, 0.22, 1, 1, 1]` | Expressive Default Spatial |
| `easingExpressiveFastSpatial` | `[0.42, 1.67, 0.21, 0.9, 1, 1]` | Expressive Fast Spatial |

#### New tokens to add

| Token | Control Points | M3 Name |
|-------|---------------|---------|
| `easingEmphasized` | `[0.2, 0.6, 0, 1, 1, 1]` | Emphasized |
| `easingStandardDecel` | `[0, 0, 0, 1, 1, 1]` | Standard decelerate |
| `easingStandardAccel` | `[0.3, 0, 1, 1, 1, 1]` | Standard accelerate |
| `easingExpressiveSlowSpatial` | `[0.39, 1.29, 0.35, 0.98, 1, 1]` | Expressive Slow Spatial |
| `easingExpressiveFastEffects` | `[0.31, 0.94, 0.34, 1, 1, 1]` | Expressive Fast Effects |
| `easingExpressiveDefaultEffects` | `[0.34, 0.80, 0.34, 1, 1, 1]` | Expressive Default Effects |
| `easingExpressiveSlowEffects` | `[0.34, 0.88, 0.34, 1, 1, 1]` | Expressive Slow Effects |
| `easingStandardFastSpatial` | `[0.27, 1.06, 0.18, 1, 1, 1]` | Standard Fast Spatial |
| `easingStandardDefaultSpatial` | `[0.27, 1.06, 0.18, 1, 1, 1]` | Standard Default Spatial |
| `easingStandardSlowSpatial` | `[0.27, 1.06, 0.18, 1, 1, 1]` | Standard Slow Spatial |

Note: Standard Spatial curves share the same bezier; they differ by duration (350/500/750ms).

#### Legacy token mapping

| Old Token | Maps To |
|-----------|---------|
| `animDurationShort` | `durationShort3` (150ms) |
| `animDurationMedium` | `durationMedium1` (250ms) |
| `animDurationLong` | `durationMedium3` (350ms) |
| `animDurationPanel` | stays as computed (overshoot-dependent) |
| `animDurationDetail` | stays as computed (overshoot-dependent) |

Keep old tokens as aliases during migration for backward compatibility.

---

## Phase 3: Component Migration

### Font size centralization

| File | Hardcoded sizes | Replace with |
|------|----------------|--------------|
| `Components/MatusButton.qml` | 16 | `iconSizeSm` |
| `Components/MatusControlRow.qml` | 16 | `iconSizeSm` |
| `Components/MatusSettingsRow.qml` | 16 | `iconSizeSm` |
| `Components/MatusSliderRow.qml` | 16 | `iconSizeSm` |
| `Components/MatusResetButton.qml` | 14 | `fontSize` |
| `Components/MatusOsdProgress.qml` | 22 (icon), 14 (text) | `fontSizeXxl`, `fontSize` |
| `Components/MatusOsdText.qml` | 22 (icon), 14 (text) | `fontSizeXxl`, `fontSize` |
| `CC/Components/AudioDeviceList.qml` | 18, 16, 36 | `iconSize`, `iconSizeSm`, `iconSizeXl` |
| `CC/Widgets/NetworkDetail.qml` | 14, 16, 18, 32 | Token equivalents |
| `CC/Widgets/BluetoothDetail.qml` | 14, 16, 18, 36 | Token equivalents |
| `CC/Widgets/WifiPasswordPopup.qml` | 16 via iconSize prop | `iconSizeSm` |

All derived sizes (`fontSizeSm - 2` = 10, `fontSizeSm - 1` = 11) → `fontSizeSm` (12).

### Radius centralization

| File | Hardcoded radii | Replace with |
|------|----------------|--------------|
| `Components/MatusSliderRow.qml` | 2 (track), 5 (handle) | `radiusTrack`, `radiusHandle` |
| `Components/MatusOsdProgress.qml` | 4 (track) | `radiusTrack` |
| `Components/MatusResetButton.qml` | 12 | `radius` |
| `Settings/Settings.qml` | 5 (scrollbar) | `radiusHandle` |
| `CC/Widgets/NetworkDetail.qml` | 10 (spinner) | `radiusSm` |
| All icon circles | 16 (32/2) | `iconCircleSize / 2` |

### Spacing centralization

| Current hardcoded | Replace with | Files affected |
|-------------------|--------------|----------------|
| `spacing: 0` in columns | Keep (intentional tight layout) | - |
| `spacing: 1` in title/subtitle columns | Keep (intentional tight layout) | - |
| `spacing: 2` in columns | Keep (intentional tight layout) | - |
| `spacing: 8` in layouts | `Theming.spacing` | NetworkDetail, BluetoothDetail, MatusOsdText |
| `spacing: 4` in layouts | `Theming.spacingSm` | BluetoothDetail scan btn |
| Various margins (14, 16, 20, 28, 32) | `Theming.spacingLg`, `Theming.spacingXl` | CC, Settings, popups |

### Opacity centralization

| File | Hardcoded opacity | Replace with |
|------|-------------------|--------------|
| `Components/MatusButton.qml` | 0.08, 0.12 | `opacityHover`, `opacityPress` |
| `Components/MatusIconButton.qml` | 0.08, 0.12 | `opacityHover`, `opacityPress` |
| `Components/MatusResetButton.qml` | 0.6 | `opacityHint` |
| `Components/MatusSliderRow.qml` | 0.5 | `opacityDisabled` |
| `Components/MatusOsdProgress.qml` | 0.85, 0.4 | `opacityOsBg`, `opacityScrim` |
| `Components/MatusOsdText.qml` | 0.85 | `opacityOsBg` |
| `Settings/Settings.qml` | 0.5, 0.7 | `opacityScrimHeavy`, `opacitySecondary` |
| `CC/ControlCenter/Widgets/NetworkDetail.qml` | 0.5, 0.4 | `opacityDisabled`, `opacityScrim` |
| `CC/Widgets/BluetoothDetail.qml` | 0.5, 0.6, 0.7, 0.9, 0.4 | Appropriate tokens |
| `CC/Widgets/WifiPasswordPopup.qml` | 0.45 | `opacityScrimModal` |
| `CC/Components/ConfirmActionPopup.qml` | 0.45 | `opacityScrimModal` |
| `CC/Components/AudioDeviceList.qml` | 0.5, 0.6, 0.9 | Appropriate tokens |
| `Bar/Widgets/Workspaces.qml` | 0.3 | Token or keep (decorative) |

### Dimension centralization (paddingScale)

All hardcoded component heights/widths → padding-scaled tokens:

| Current hardcoded | Token | Files affected |
|-------------------|-------|----------------|
| `height: 48` | `rowHeight` | MatusSettingsRow, MatusControlRow, AudioDeviceList delegates |
| `height: 40` (via buttonHeight) | `rowHeightSlim` | MatusButton |
| `height: 56` / `72` | `rowHeightTall` / `rowHeightXtall` | MatusSliderRow |
| `32x32` icon circles | `iconCircleSize` | MatusSettingsRow, MatusSliderRow, MatusControlRow |
| `46x26` toggle | `toggleWidth` x `toggleHeight` | MatusToggleSwitch |
| `24x24` reset button | `iconCircleSize * 0.75` or token | MatusResetButton |
| `35` bar height | `barHeight` | Bar.qml |
| `8` bar padding | `barPadding` | Bar.qml |
| `10` / `20` bar margins | `barMargin` / `barMarginSide` | Bar.qml |

---

## Phase 4: Settings UI

New file: `Modules/Settings/AppearanceSettings.qml`

Contains:

| Setting | Control | Range | Default |
|---------|---------|-------|---------|
| Motion Style | MatusToggleSwitch (Expressive / Standard) | - | Expressive |
| Animation Speed | MatusSliderRow | 50-200% | 100% |
| Overshoot Strength | MatusSliderRow | 0-200% | 100% |
| Font Scale | MatusSliderRow | 0-10 | 5 (1.0x) |
| Padding Scale | MatusSliderRow | 0-10 | 5 (1.0x) |
| Spacing Scale | MatusSliderRow | 0-10 | 5 (1.0x) |
| Radius Scale | MatusSliderRow | 0-10 | 5 (1.0x) |

Each slider shows current multiplier value (e.g., "1.0x", "1.2x").
Each has a MatusResetButton to restore default (5).

---

## File Change Summary

| Phase | Files Modified | New Files |
|-------|---------------|-----------|
| 1: Borders | 14 QML files | 0 |
| 2: Tokens | `Core/Theming.qml`, `Core/MatusConfig.qml` | 0 |
| 3: Components | ~20 QML files | 0 |
| 4: Settings UI | `Modules/Settings/Settings.qml`, `Modules/Settings/qmldir` | `Modules/Settings/AppearanceSettings.qml` |
| **Total** | **~25 files** | **1 new file** |
