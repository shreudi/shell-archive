# Design System & Material 3 Tokens

<!--
Agent Navigation Card:
- Domain: Design Tokens, Scale Multipliers, Typography, Radii, Color Roles, and Shadow Recipes
- Primary Code Locations: `quickshell/Core/Theming.qml`, `quickshell/Core/MatusConfig.qml`, `quickshell/Core/MatusMotion.qml`
- Key Symbols: `Theming`, `fontMultiplier`, `paddingMultiplier`, `spacingMultiplier`, `radiusMultiplier`, `fallbackPalette`
- Related Docs: .agents/docs/ui/colours-hierarchy.md, .agents/docs/ui/components.md, .agents/docs/ui/motion-and-shapes.md, .agents/docs/architecture/background-widgets.md
- Relevant Skills: design-standard
-->

Every visual property in Matushell (fonts, spacing, sizes, margins, corner radius, opacity, colors) must resolve from a `Theming` token, and every animation curve/duration from a `MatusMotion` token. Hardcoded visual constants are strictly forbidden.

---

## 1. Scale Multiplier System
User configuration adjusts four dynamic layout multipliers stored in `MatusConfig` and calculated in `Theming.qml`:

| Scale Target | Config Property | Multiplier Formula | Scale 0 | Scale 5 (Default) | Scale 10 |
|---|---|---|---|---|---|
| **Font Size** | `fontScale` | `0.6 + (scale * 0.08)` | 0.6x | 1.0x | 1.4x |
| **Padding** | `paddingScale` | `0.6 + (scale * 0.08)` | 0.6x | 1.0x | 1.4x |
| **Spacing** | `spacingScale` | `0.6 + (scale * 0.08)` | 0.6x | 1.0x | 1.4x |
| **Corner Radius**| `radiusScale` | `scale / 5.0` | 0.0x (Sharp) | 1.0x | 2.0x |

**Exception — background widgets:** Widgets under `quickshell/Modules/Background/BackgroundWidgets/` (rooted at `BackgroundWidgetRoot`) are exempt from `Theming.*Multiplier`. Their wrapper canvas already applies its own scale (`widgetScale` → `effectiveScale`/`renderScale`, clamped 1–3, via `MatusSupersampled` holders), so applying a `Theming` multiplier on top would double-scale. Use raw base numbers outside a supersampled holder and `base * root.renderScale` for absolutes inside one — never both. All other token rules (colors, `MatusText`/`MatusIcon`, motion) still apply. See [background-widgets.md](../architecture/background-widgets.md) §2.3.

---

## 2. Typography & Icons

### 2.1 Font Families & Weights
*   `fontFamily`: `"Google Sans Flex"` (Body text axes: light, regular, medium, bold)
*   `fontFamilyIcon`: `"Material Symbols Rounded"` (System icons — use `MatusIcon` component)
*   `fontFamilyMono`: `"Google Sans Code"` (Monospace text)
*   `fontFamilyNerd`: `"JetBrainsMono Nerd Font"` (Fallback icon support)

> **Active variable axes:** Google Sans Flex text uses `font.variableAxes: Theming.fontAxes*` (not `font.weight`). See [font-rendering.md](font-rendering.md) for the full rendering strategy.

| Axes Token | Weight Token (mono only) | wght | wdth |
|---|---|---|---|
| `fontAxesLight` | `fontWeightLight` | 300 | 100 |
| `fontAxesRegular` | `fontWeightNormal` | **400** | 100 |
| `fontAxesMedium` | `fontWeightMedium` | 500 | 100 |
| `fontAxesDemiBold` | `fontWeightDemiBold` | **550** | 100 |
| `fontAxesBold` | `fontWeightBold` | 600 | 100 |

> `fontWeight*` tokens remain for non-variable fonts (mono, nerd). `fontIconGrad` provides theme-aware icon grade (`-25` dark / `0` light).

### 2.2 Font Sizes (Scaled by `fontMultiplier`)
*   `fontSizeSmallest` (10px): Badges, counters.
*   `fontSizeSmaller` (12px): Sub-text, metadata.
*   `fontSizeSmallie` (13px): Compact row descriptions.
*   `fontSizeSmall` (15px): Default body, button labels, inputs.
*   `fontSizeNormal` (16px): Standard body text.
*   `fontSizeLarge` (17px): Widget labels, list headings.
*   `fontSizeLarger` (19px): Section titles.
*   `fontSizeHuge` (22px): Main panel headers.
*   `fontSizeHugeass` (23px): Oversized clock.
*   `fontSizeTitle` (26px): OSD headers, Lockscreen clock.
*   `fontSizeDisplay` (30px): Primary stats.

### 2.3 Icon Sizes (Scaled by `fontMultiplier`)
*   `iconSizeSm` (16px): Button icons, chevrons.
*   `iconSize` (18px): Standard UI status indicators.
*   `iconSizeMd` (20px): Grid/list icons.
*   `iconSizeLg` (22px): Panel headers.
*   `iconSizeXl` (24px): Larger action icons.
*   `iconSizeXXl` (28px): Empty states, hero illustrations.

---

## 3. Layout Dimensions

### 3.1 Spacing & Padding (Scaled by `spacingMultiplier`)
*   `spacingXs` (2px): Micro-gaps — fanned toast deck gap, tight inline clusters.
*   `spacingSm` (4px): Inner widget details, label margins.
*   `spacing` (8px): Standard row gap.
*   `spacingMd` (12px): Section padding.
*   `spacingLg` (16px): Large block offsets.
*   `spacingXl` (20px): Window outer padding.

### 3.2 Corner Radii (Scaled by `radiusMultiplier`)
*   `radiusTrack` (4px): Slider tracks, progress bars.
*   `radiusHandle` (5px): Slider handles. Scrollbar handles derive their radius from `thickness / 2` instead.
*   `radiusSm` (8px): Tooltips, text inputs.
*   `radius` (12px): Cards, buttons, panel elements.
*   `radiusMd` (16px): Medium cards, concave swoops.
*   `radiusLg` (20px): Windows, popups, settings sheets.
*   `bulgeSize` (24px): RoundCorner curvature for bar popout corner transitions (largest concave arcs).
*   `bulgeSizeSm` (22px): RoundCorner curvature for drawer corner transitions (waterdrop bar and connected island fillets use configurable `roundCornerSize`).
*   `radiusLockCard` (75px): Lockscreen card (fixed, ignores multiplier).
*   `radiusPill` (999px): Static pill shape (ignores multiplier).

### 3.3 Core Dimensions (Scaled by `paddingMultiplier`)
*   `rowHeight` (48px): Standard settings row.
*   `rowHeightSlim` (40px): Standard action button.
*   `rowHeightTall` (56px): Slider/interactive row.
*   `rowHeightXtall` (72px): Multi-line descriptive row.
*   `rowHeightSliderTall` (60px): Slider row with title only.
*   `rowHeightSliderXtall` (82px): Slider row with title + subtitle.
*   `iconCircleSize` (32px): Background container for status icons.
*   `toggleWidth` (47px) & `toggleHeight` (29px): Switch dimensions.
*   `barHeight` (`Math.round(MatusConfig.bar.height * paddingMultiplier)`, default 44px): Status bar height.
*   `islandHeight` (`Math.round(MatusConfig.bar.island.height * paddingMultiplier)`, default 40px): Compact Dynamic Island capsule height.
*   `panelPaddingSm` (10px): Compact panel margins.
*   `panelPadding` (14px): Standard panel margins.
*   `panelPaddingLg` (18px): Roomy panel margins.
*   `progressSize` (48px) & `progressThickness` (4px): Standard progress indicators.

### 3.4 Dock Dimensions (Scaled by `paddingMultiplier`)
*   `dockIconSize` (`MatusConfig.dock.iconSize * paddingMultiplier`, default 40px): App icon size in the dock. User-configurable (20–60 via Hub steppers, clamped on config load).
*   `dockIconSpacing` (`MatusConfig.dock.iconSpacing * spacingMultiplier`, default 12px): Gap between dock icons. User-configurable (0–24 via Hub stepper, clamped on config load).
*   `dockMaterial` (`MatusConfig.dock.style === "material"`, unscaled): Master gate for the material dock style — shape containers behind icons, monochrome tint, chrome restyle. `dock.style` is Hub-selectable and clamped to `simple`/`material` on config load.
*   `dockContainerSize` (`dockIconSize + round(8 * paddingMultiplier)`): Shape-container plate size behind each icon in material mode; inactive plates sit 4px smaller.
*   `dockBaseHeight` (`max(58, iconSize + 26)`, unscaled base): Input to `dockHeight` — grows with icon size so larger icons never clip.
*   `dockHeight` (`dockBaseHeight` float / `dockBaseHeight - connectedFrameThickness + dockDotStripBase` connected, × `paddingMultiplier`): Full dock bar height (reserved by exclusive zone). At the defaults this is 66px float / 60px connected.
*   `dockConnected` (`bar.mode === "connected" && dock.mode === "connected"`, unscaled): Gate for the ring-strip/dot-overhang math — false in float dock mode, zeroing `dockDotStripBase` and `dockConnectedYOffset`.
*   `dockPanelWidth` (520px): Launcher panel width when open.
*   `dockMinWidth` (160px): Minimum dock pill width when collapsed.
*   `dockDotStripBase` (unscaled, `dockConnected` only): Visible ring strip below the dock where the running dots sit; `round(connectedFrameThickness / 4 + 1)`, so 4px at the default 10px ring. Drives both height and offset math.
*   `dockConnectedYOffset` (`dockDotStripBase * paddingMultiplier`, 0 unless `dockConnected`): Downward glyph shift in connected mode so the icon+dot composite centers; doubles as the dot overhang headroom below the dock (see `DrawersContent.dotOverhangBuffer`). Applied by dock entries and end-cap buttons.

---

## 4. Color & Transparency

Colors are generated dynamically from the desktop wallpaper: `MatusMatugenService` runs `matugen`, transforms its JSON dump internally, and writes the palette file that `Theming.qml` watches — mapped to M3 color roles (e.g., `primary`, `surfaceContainer`, `outlineVariant`). While the launcher carousel previews a wallpaper, `Theming` swaps in a live preview palette for the whole shell.

All raw JSON color keys from the internal palette file are exposed as `Theming.*` properties — no color should be accessed via `Theming.colors.*` directly. The full token list:

**Primary group:**
*   `primary`, `primaryOn`, `primaryContainer`, `primaryContainerOn`
*   `primaryFixed`, `primaryFixedDim`, `onPrimaryFixed`, `onPrimaryFixedVariant`

**Secondary group:**
*   `secondary`, `secondaryOn`, `secondaryContainer`, `secondaryContainerOn`
*   `secondaryFixed`, `secondaryFixedDim`, `onSecondaryFixed`, `onSecondaryFixedVariant`

**Tertiary group:**
*   `tertiary`, `tertiaryOn`, `tertiaryContainer`, `tertiaryContainerOn`
*   `tertiaryFixed`, `tertiaryFixedDim`, `onTertiaryFixed`, `onTertiaryFixedVariant`

**Surface group:**
*   `surface`, `surfaceOn`, `surfaceVariant`, `surfaceVariantOn`
*   `surfaceContainerLowest`, `surfaceContainerLow`, `surfaceContainer`, `surfaceContainerHigh`, `surfaceContainerHighest`
*   `surfaceBright`, `surfaceDim`, `surfaceTint`

> See [colours-hierarchy.md](colours-hierarchy.md) for usage patterns and layer stacking conventions for bar popouts, pills, and modal dialogs.

**Inverse scheme:**
*   `inversePrimary`, `inverseSurface`, `inverseOnSurface`

**Other:**
*   `outline`, `outlineVariant`
*   `error`, `errorOn`, `errorContainer`, `errorContainerOn`
*   `scrim`, `shadow`, `background`, `backgroundOn`
*   `shellSurfaceOpacity` (config-derived): THE single gate for shell root surfaces, Item-opacity form — the themed `surface` combined with the user's `baseTransparency`; forced to `1` in OLED mode. Consumed ONCE by the shared `shellBackground` layer in `ShellBackgrounds` (never per chrome container — double-blended junction seams). Kept as Item opacity (not color alpha) so Hyprland blur/ignore_alpha rules keep working.
*   `shellSurface` (config-derived): The same gate as a color (`surface` at `shellSurfaceOpacity` alpha) for surfaces painted outside the `shellBackground` layer — OSD cards, centered modals, the Hub window, the transparent island, popout content chrome.
*   `oledMode` (config-derived): `appearance.oledMode` — replaces the removed bezel mode. `Theming.surface` itself is forced `#000000` shell-side (instant, scope-independent); transparency is overridden off (`shellSurfaceOpacity = 1`, no blur rules); and the shell is dark-locked (`effectiveMode`, `updateAutoTheme`, `setThemeMode`/`toggleTheme` guards).
*   `oledScope` (config-derived): `appearance.oledScope` — where the OLED surface override applies. `"shell"` patches the shell tokens only (palette stays true to the wallpaper, no recolor needed); `"matugen"` additionally bakes `"colors": {"surface": {"#000000" per mode}}` into the daemon's matugen generation (`--import-json-string`), so `colors.json` itself carries the black surface. `Theming.oledMatugenScope` is the derived daemon-flag; flipping the scope while OLED is on re-runs the recolor. Canonical doc: [bar-panels.md](../architecture/bar-panels.md) §1.4.

### 4.1 Fixed Opacities
*   `opacityHover` (0.08): Mouse hover tint.
*   `opacityPress` (0.12): Click interaction tint.
*   `opacityDisabled` (0.38): Inactive elements.
*   `opacityHint` (0.60): Secondary labels, placeholders.
*   `opacitySecondary` (0.70): Secondary text contrast.
*   `opacityNearFull` (0.90): Near-full-opacity text in secondary contexts.
*   `opacityScrim` (0.40): Scrim overlays.
*   `opacityScrimModal` (0.45): Centered modal scrim backdrops.
*   `opacityScrimHeavy` (0.50): Heavy dim overlays.

### 4.2 Persisted User Transparencies
Theming color transparency is set by the user (stored in `MatusConfig`) and applied using `Theming.withAlpha(color, opacity)`:
*   `baseTransparency` (Default: `1.0`): Bar background, Control Center, Settings, Launcher, and Popups.
*   `layerTransparency` (Default: `1.0`): Secondary card buttons and list item rows.
*   `lockscreen.elementTransparency` (Default: `0.88`): Lock screen glass elements — password field, toast, notification cards, quick tools, power menu pill.

### 4.3 Shadow Tokens
Two shadow recipes, both using the matugen M3 `shadow` color:

**Shell shadow** (unified shell surface, `ShellBackgrounds.qml`) — Caelestia-style recipe:
*   `shellShadowColor`: M3 `shadow` color (from matugen).
*   `shellShadowOpacity` (0.7): Shadow alpha.
*   `shellShadowBlurMax` (20): MultiEffect `blurMax` in px — `shadowBlur` and offsets are left at their MultiEffect defaults (1.0 / 0 / 0), so this is the effective blur.
*   Applied with a single full-surface static `paddingRect` (`Qt.rect(0, 0, width, height)`) covering the whole shell background.
*   Gated by `MatusConfig.shadowsEnabled` (Hub → Style → Appearance); `layer.enabled` stays on regardless — the flattened FBO is required for seamless blur (see `advanced-masking.md`).

**Modal shadow** (Hub window `MatusFloatingWindow`, centered modals `MatusCenteredModal`):
*   `modalShadowColor`: M3 `shadow` color (from matugen).
*   `modalShadowOpacity` (0.3): Shadow alpha.
*   `modalShadowBlur` (1.0): MultiEffect blur ratio (× default `blurMax: 32` → 32px effective blur).
*   `modalShadowOffsetY` (0) / `modalShadowOffsetX` (0): Shadow offsets.
*   Also gated by `MatusConfig.shadowsEnabled` — both hosts gate `layer.enabled` so the FBO pass is skipped entirely when off.

**Adaptive contrast scrim** (bar-edge shadow, `AdaptiveShadow.qml` + `BarFloatStyleIllustrator` preview): a shared 5-stop gradient recipe over `Theming.surfaceContainerLowest`, alpha stops scaled by the user's `shadowStrength` — `scrimAlphaNear` (0.70), `scrimAlphaMid` (0.35), `scrimAlphaSoft` (0.12), `scrimAlphaFade` (0.03); the edge stop is full `shadowStrength`.

---

## 5. Animation Spec Curves

Curves and durations live in `MatusMotion.qml` and automatically toggle behaviors depending on `MatusConfig.animation.overshootEnabled` (Expressive vs. Standard).

### 5.1 Spatial Spring Curves (Position, scale, size, corners)
*   **Expressive (Overshoot Enabled):**
    *   `MatusMotion.curveFastSpatial`: `[0.42, 1.67, 0.21, 0.90, 1.0, 1.0]` (Duration: 350ms)
    *   `MatusMotion.curveDefaultSpatial`: `[0.38, 1.21, 0.22, 1.00, 1.0, 1.0]` (Duration: 500ms)
    *   `MatusMotion.curveSlowSpatial`: `[0.39, 1.29, 0.35, 0.98, 1.0, 1.0]` (Duration: 650ms)
*   **Standard (Overshoot Disabled):**
    *   `MatusMotion.curveFastSpatial` / `MatusMotion.curveDefaultSpatial` / `MatusMotion.curveSlowSpatial`: `[0.27, 1.06, 0.18, 1.00, 1.0, 1.0]` (Durations: 350ms / 500ms / 750ms)

### 5.2 Effects Curves (Color, opacity - never overshoot)
*   `MatusMotion.curveFastEffects`: `[0.31, 0.94, 0.34, 1.00, 1.0, 1.0]` (Duration: 150ms)
*   `MatusMotion.curveDefaultEffects`: `[0.34, 0.80, 0.34, 1.00, 1.0, 1.0]` (Duration: 200ms)
*   `MatusMotion.curveSlowEffects`: `[0.34, 0.88, 0.34, 1.00, 1.0, 1.0]` (Duration: 300ms)

### 5.3 Legacy Easing (Curves for non-spring path animations)
*   `MatusMotion.curveStandard`: `[0.2, 0.0, 0.0, 1.0, 1.0, 1.0]` (Begin and end on screen)
*   `MatusMotion.curveStandardDecel`: `[0.0, 0.0, 0.0, 1.0, 1.0, 1.0]` (Enter screen)
*   `MatusMotion.curveStandardAccel`: `[0.3, 0.0, 1.0, 1.0, 1.0, 1.0]` (Exit screen)
*   `MatusMotion.curveEmphasized`: `[0.05, 0, 0.133, 0.06, 0.166, 0.4, 0.208, 0.82, 0.25, 1, 1, 1]` (2-segment cubic spline)
*   `MatusMotion.curveEmphasizedDecel`: `[0.05, 0.7, 0.1, 1.0, 1.0, 1.0]`
*   `MatusMotion.curveEmphasizedAccel`: `[0.3, 0.0, 0.8, 0.15, 1.0, 1.0]`
*   `MatusMotion.curveGlide`: `[0.37, 0.0, 0.63, 1.0, 1.0, 1.0]` (Trailing indicator glides, ease-in-out sine)

---

## 6. M3 Theoretical Transition Patterns

*   **Container Transform:** Seamlessly transforms a container (card, chip, row) to reveal more detail (e.g. Card expanding into details screen). Uses persistent elements to connect states.
*   **Forward and Backward Navigation:** Moves between screens at consecutive hierarchy levels (Inbox -> Message). Employs horizontal slide combined with a slight fade to reduce motion fatigue.
*   **Lateral Navigation:** Moves between peer content at the same hierarchy level (e.g., swiping tabs). Uses a synchronized sliding motion without crossfading.
*   **Top Level Navigation:** Navigates between main destinations of the app (Nav bar clicks). The exit screen fades out quickly and the enter screen fades in, using no spatial relationships.
*   **Enter and Exit Transitions:** Introduces or dismisses a component (dialogs, menus, sheets). Focuses on expansion/collapse along X or Y axis; scales and Z-axis elevation shifts are avoided in M3's flat card elevation model.
*   **Skeleton Loaders:** Temporary visual block placeholders representing content layout during load states. Implements a subtle pulsing animation moving top-left to bottom-right, followed by a quick content fade-in.

---

> **RULE:** Never hardcode bezier curves or durations. All motion properties must bind to `MatusMotion.*` duration/curve tokens.
