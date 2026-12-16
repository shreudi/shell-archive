pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell.Io

// Design token singleton — the single facade for all visual tokens: matugen
// color roles, typography, scale multipliers, and dimension tokens. Motion
// tokens live in MatusMotion; runtime volatile state in MatusState.
Item {
    id: root

    // --- Public API: Theme Mode ---

    // Active mode ("dark"/"light"), re-derived from the palette's `current`
    // entry on every palette swap — recolors and wallpaper previews alike
    // (see updateAutoTheme). Locked to "dark" in OLED mode.
    property string currentTheme: "dark"
    readonly property bool isDark: currentTheme === "dark"

    // OLED mode — replaces the old bezel mode. Surfaces render pure black, the
    // shell locks to dark theme, and the shell surface gate below overrides
    // transparency off.
    readonly property bool oledMode: MatusConfig.appearance.oledMode

    // Whether the OLED surface override is additionally baked into the daemon's
    // matugen generation (scope "matugen") or applied purely shell-side
    // (scope "shell").
    readonly property bool oledMatugenScope: oledMode && MatusConfig.appearance.oledScope === "matugen"

    // Active color source ("wallpaper" dynamic vs "custom" preset JSON).
    readonly property bool isCustomSource: MatusConfig.theme.source === "custom"
    readonly property bool canRecolor: isCustomSource || MatusConfig.wallpaper.enabled

    // Synced by MatusMatugenService for the active custom palette.
    property bool customSupportsDark: true
    property bool customSupportsLight: true
    property string customSchemeLabel: ""

    readonly property bool supportsDark: !isCustomSource || customSupportsDark
    readonly property bool supportsLight: !isCustomSource || customSupportsLight
    readonly property bool oledAllowed: !isCustomSource || customSupportsDark

    // The mode matugen actually runs with: OLED forces dark; single-mode custom
    // palettes lock to their only available mode; "smart" in custom mode resolves
    // to currentTheme while keeping the persisted preference intact for dynamic mode.
    readonly property string effectiveMode: {
        if (oledMode)
            return "dark"
        if (isCustomSource) {
            if (!customSupportsDark && customSupportsLight)
                return "light"
            if (customSupportsDark && !customSupportsLight)
                return "dark"
            const chosen = overrideMode.length > 0 ? overrideMode : MatusConfig.theme.mode
            return chosen === "smart" ? currentTheme : chosen
        }
        return overrideMode.length > 0 ? overrideMode : MatusConfig.theme.mode
    }
    property bool _initialColorsLoaded: false
    property bool _revertingOled: false

    // --- Public API: Color Roles ---
    // 1:1 mapping of the internal palette JSON (M3 roles per mode) to Theming
    // tokens. Keep the mapping complete — do not consume Theming.colors.* directly.

    readonly property color primary: colors.primary
    readonly property color primaryOn: colors.on_primary
    readonly property color primaryContainer: adaptContainer(colors.primary_container)
    readonly property color primaryContainerOn: colors.on_primary_container
    readonly property color primaryFixed: colors.primary_fixed
    readonly property color primaryFixedDim: colors.primary_fixed_dim
    readonly property color onPrimaryFixed: colors.on_primary_fixed
    readonly property color onPrimaryFixedVariant: colors.on_primary_fixed_variant

    readonly property color secondary: colors.secondary
    readonly property color secondaryOn: colors.on_secondary
    readonly property color secondaryContainer: adaptContainer(colors.secondary_container)
    readonly property color secondaryContainerOn: colors.on_secondary_container
    readonly property color secondaryFixed: colors.secondary_fixed
    readonly property color secondaryFixedDim: colors.secondary_fixed_dim
    readonly property color onSecondaryFixed: colors.on_secondary_fixed
    readonly property color onSecondaryFixedVariant: colors.on_secondary_fixed_variant

    readonly property color tertiary: colors.tertiary
    readonly property color tertiaryOn: colors.on_tertiary
    readonly property color tertiaryContainer: adaptContainer(colors.tertiary_container)
    readonly property color tertiaryContainerOn: colors.on_tertiary_container
    readonly property color tertiaryFixed: colors.tertiary_fixed
    readonly property color tertiaryFixedDim: colors.tertiary_fixed_dim
    readonly property color onTertiaryFixed: colors.on_tertiary_fixed
    readonly property color onTertiaryFixedVariant: colors.on_tertiary_fixed_variant

    // OLED mode forces the surface role itself to pure black shell-side, so the
    // override is instant and independent of the matugen scope; scope "matugen"
    // additionally bakes it into the generated palette (daemon --import-json).
    readonly property color surface: oledMode ? "#000000" : colors.surface
    readonly property color surfaceOn: colors.on_surface
    readonly property color surfaceVariant: colors.surface_variant
    readonly property color surfaceVariantOn: colors.on_surface_variant

    readonly property color surfaceContainerLowest: colors.surface_container_lowest
    readonly property color surfaceContainerLow: colors.surface_container_low
    readonly property color surfaceContainer: colors.surface_container
    readonly property color surfaceContainerHigh: colors.surface_container_high
    readonly property color surfaceContainerHighest: colors.surface_container_highest

    readonly property color surfaceBright: colors.surface_bright
    readonly property color surfaceDim: colors.surface_dim
    readonly property color surfaceTint: colors.surface_tint

    readonly property color inversePrimary: colors.inverse_primary
    readonly property color inverseSurface: colors.inverse_surface
    readonly property color inverseOnSurface: colors.inverse_on_surface

    readonly property color outline: colors.outline
    readonly property color outlineVariant: colors.outline_variant

    readonly property color error: colors.error
    readonly property color errorOn: colors.on_error
    readonly property color errorContainer: colors.error_container
    readonly property color errorContainerOn: colors.on_error_container

    readonly property color scrim: colors.scrim
    readonly property color shadow: colors.shadow
    readonly property color background: colors.background
    readonly property color backgroundOn: colors.on_background

    // Bar widget-group chrome color — resolved from bar.groupColor role
    // (explicit chain keeps matugen recolors live), softened by the user's
    // layer transparency like every other bar layer.
    readonly property color barGroupColor: resolveBarGroupColor(MatusConfig.bar.groupColor)

    // --- Public API: Shell Surface Gate (single surface token) ---

    // THE one gate for every shell root surface: the themed surface combined
    // with the user's base transparency. Two forms of the same gate — OLED mode
    // forces both opaque (the palette surface itself is generated #000000):
    // - shellSurfaceOpacity: Item-opacity form, consumed ONCE by the unified
    //   shell's shared shellBackground layer (never per container — junction
    //   bleed double-blend; Item opacity keeps Hyprland blur/ignore_alpha
    //   rules working). Canonical doc: .agents/docs/architecture/bar-panels.md §1.4.
    // - shellSurface: color-alpha form for surfaces painted outside that layer
    //   (OSD, modals, Hub window, island, popout content chrome).
    readonly property real shellSurfaceOpacity: oledMode ? 1.0 : MatusConfig.appearance.baseTransparency
    readonly property color shellSurface: withAlpha(surface, shellSurfaceOpacity)

    // --- Public API: Typography ---

    readonly property string fontFamily: flexLoader.name
    readonly property string fontFamilyDisplay: titanOneLoader.name
    readonly property string fontFamilyMono: "Google Sans Code"
    readonly property string fontFamilyNerd: "JetBrainsMono Nerd Font"
    readonly property string fontFamilyIcon: "Material Symbols Rounded"

    // Weights for non-variable fonts (mono, nerd); Flex text uses fontAxes*.
    readonly property int fontWeightLight: Font.Light
    readonly property int fontWeightNormal: Font.Normal
    readonly property int fontWeightMedium: Font.Medium
    readonly property int fontWeightDemiBold: Font.DemiBold
    readonly property int fontWeightBold: Font.Bold

    // Qt 6.7+ Font.variableAxes. Variable axis mappings for Google Sans Flex text.
    readonly property var fontAxesLight: ({
            "wght": 300,
            "wdth": 100
        })
    readonly property var fontAxesRegular: ({
            "wght": 400,
            "wdth": 100
        })
    readonly property var fontAxesMedium: ({
            "wght": 500,
            "wdth": 100
        })
    readonly property var fontAxesDemiBold: ({
            "wght": 550,
            "wdth": 100
        })
    readonly property var fontAxesBold: ({
            "wght": 600,
            "wdth": 100
        })

    // Grade compensation for dark mode (icons get lighter grade so light-on-dark
    // reads as the same visual weight as dark-on-light).
    readonly property int fontIconGrad: currentTheme === "dark" ? -25 : 0

    // --- Public API: Scale Multipliers ---

    readonly property real fontMultiplier: 0.6 + ((MatusConfig.appearance?.fontScale ?? 5) * 0.08)
    readonly property real paddingMultiplier: 0.6 + ((MatusConfig.appearance?.paddingScale ?? 5) * 0.08)
    readonly property real spacingMultiplier: 0.6 + ((MatusConfig.appearance?.spacingScale ?? 5) * 0.08)
    readonly property real radiusMultiplier: (MatusConfig.appearance?.radiusScale ?? 5) / 5.0

    // --- Public API: Font Size Tokens (scaled by fontMultiplier) ---

    readonly property int fontSizeSmallest: Math.round(10 * fontMultiplier)
    readonly property int fontSizeSmaller: Math.round(12 * fontMultiplier)
    readonly property int fontSizeSmallie: Math.round(13 * fontMultiplier)
    readonly property int fontSizeMedium: Math.round(14 * fontMultiplier)
    readonly property int fontSizeSmall: Math.round(15 * fontMultiplier)
    readonly property int fontSizeNormal: Math.round(16 * fontMultiplier)
    readonly property int fontSizeLarge: Math.round(17 * fontMultiplier)
    readonly property int fontSizeLarger: Math.round(19 * fontMultiplier)
    readonly property int fontSizeHuge: Math.round(22 * fontMultiplier)
    readonly property int fontSizeHugeass: Math.round(23 * fontMultiplier)
    readonly property int fontSizeTitle: Math.round(26 * fontMultiplier)
    readonly property int fontSizeDisplay: Math.round(30 * fontMultiplier)

    // --- Public API: Icon Size Tokens (scaled by fontMultiplier) ---

    readonly property int iconSizeSm: Math.round(16 * fontMultiplier)
    readonly property int iconSize: Math.round(18 * fontMultiplier)
    readonly property int iconSizeMd: Math.round(20 * fontMultiplier)
    readonly property int iconSizeLg: Math.round(22 * fontMultiplier)
    readonly property int iconSizeXl: Math.round(24 * fontMultiplier)
    readonly property int iconSizeXXl: Math.round(28 * fontMultiplier)

    // --- Public API: Spacing Tokens (scaled by spacingMultiplier) ---

    readonly property int spacingXs: Math.round(2 * spacingMultiplier)
    readonly property int spacingSm: Math.round(4 * spacingMultiplier)
    readonly property int spacing: Math.round(8 * spacingMultiplier)
    readonly property int spacingMd: Math.round(12 * spacingMultiplier)
    readonly property int spacingLg: Math.round(16 * spacingMultiplier)
    readonly property int spacingXl: Math.round(20 * spacingMultiplier)

    // --- Public API: Radius Tokens (scaled by radiusMultiplier) ---

    readonly property int radiusTrack: Math.round(4 * radiusMultiplier)
    readonly property int radiusHandle: Math.round(5 * radiusMultiplier)
    readonly property int radiusSm: Math.round(10 * radiusMultiplier)
    readonly property int radius: Math.round(16 * radiusMultiplier)
    readonly property int radiusMd: Math.round(21 * radiusMultiplier)
    readonly property int radiusLg: Math.round(26 * radiusMultiplier)
    readonly property int bulgeSize: Math.round(24 * radiusMultiplier)
    readonly property int bulgeSizeSm: Math.round(22 * radiusMultiplier)
    readonly property int radiusLockCard: 75
    readonly property int radiusPill: 999

    // --- Public API: Padding / Dimension Tokens (scaled by paddingMultiplier) ---

    readonly property int rowHeight: Math.round(48 * paddingMultiplier)
    readonly property int rowHeightSlim: Math.round(40 * paddingMultiplier)
    readonly property int rowHeightTall: Math.round(56 * paddingMultiplier)
    readonly property int rowHeightXtall: Math.round(72 * paddingMultiplier)
    readonly property int rowHeightSliderTall: Math.round(60 * paddingMultiplier)
    readonly property int rowHeightSliderXtall: Math.round(82 * paddingMultiplier)
    readonly property int iconCircleSize: Math.round(32 * paddingMultiplier)
    readonly property int toggleWidth: Math.round(47 * paddingMultiplier)
    readonly property int toggleHeight: Math.round(29 * paddingMultiplier)
    readonly property int toggleOutlineWidth: 2
    readonly property int barHeight: Math.round(MatusConfig.bar.height * paddingMultiplier)
    readonly property int islandHeight: Math.round(MatusConfig.bar.island.height * paddingMultiplier)
    readonly property int barPillHeight: Math.round(MatusConfig.bar.pillHeight * paddingMultiplier)
    readonly property int barPadding: Math.round(8 * paddingMultiplier)
    readonly property int panelPaddingSm: Math.round(10 * paddingMultiplier)
    readonly property int panelPadding: Math.round(14 * paddingMultiplier)
    readonly property int panelPaddingLg: Math.round(18 * paddingMultiplier)
    readonly property int progressSize: Math.round(48 * paddingMultiplier)
    readonly property int progressThickness: Math.round(4 * paddingMultiplier)

    // --- Public API: Dock Dimension Tokens (scaled) ---

    readonly property int dockIconSize: Math.round(MatusConfig.dock.iconSize * paddingMultiplier)
    readonly property int dockIconSpacing: Math.round(MatusConfig.dock.iconSpacing * spacingMultiplier)
    // Material dock style: icons sit inside Material shape containers
    readonly property bool dockMaterial: MatusConfig.dock.style === "material"
    readonly property int dockContainerSize: dockIconSize + Math.round(8 * paddingMultiplier)
    // Dock dot strip/overhang only applies when the dock and bar is connected, which renders the frame strip
    readonly property bool dockConnected: MatusConfig.bar.mode === "connected" && MatusConfig.dock.mode === "connected"
    readonly property int dockDotStripBase: dockConnected ? Math.round(MatusConfig.bar.connectedFrameThickness / 4 + 1) : 0
    // Grows past the 58px base so large icons never clip
    readonly property int dockBaseHeight: Math.max(58, MatusConfig.dock.iconSize + 26)
    readonly property int dockHeight: Math.round((dockConnected ? dockBaseHeight - MatusConfig.bar.connectedFrameThickness + dockDotStripBase : dockBaseHeight) * paddingMultiplier)
    readonly property int dockPanelWidth: Math.round(520 * paddingMultiplier)
    readonly property int dockMinWidth: Math.round(160 * paddingMultiplier)
    readonly property int dockConnectedYOffset: Math.round(dockDotStripBase * paddingMultiplier)

    // --- Public API: Opacity Tokens (unscaled) ---

    readonly property real opacityHover: 0.05
    readonly property real opacityPress: 0.12
    readonly property real opacityDisabled: 0.38
    readonly property real opacityHint: 0.6
    readonly property real opacitySecondary: 0.7
    readonly property real opacityNearFull: 0.9
    readonly property real opacityScrim: 0.4
    readonly property real opacityScrimHeavy: 0.5
    readonly property real opacityScrimModal: 0.45

    // --- Public API: Shadow Tokens (Hub window + centered modals + shell surface) ---

    readonly property color modalShadowColor: shadow
    readonly property real modalShadowOpacity: 0.3
    readonly property real modalShadowBlur: 1.0
    readonly property int modalShadowOffsetY: 0
    readonly property int modalShadowOffsetX: 0

    readonly property color shellShadowColor: shadow
    readonly property real shellShadowOpacity: 0.7
    readonly property int shellShadowBlurMax: 20

    // Adaptive contrast scrim gradient stops (bar-edge shadow, shared by
    // AdaptiveShadow.qml and the float illustrator preview), scaled by
    // bar.shadowStrength in consumers
    readonly property real scrimAlphaNear: 0.7
    readonly property real scrimAlphaMid: 0.35
    readonly property real scrimAlphaSoft: 0.12
    readonly property real scrimAlphaFade: 0.03

    // --- Public API: Pickable Role Colors ---

    // One registry of user-pickable role-color
    readonly property var pickableRoles: [
        // Singles — clock digit/label colors
        {
            "text": "Primary",
            "value": "primary",
            "colors": [primary]
        },
        {
            "text": "Primary Container",
            "value": "primaryContainer",
            "colors": [primaryContainer]
        },
        {
            "text": "Surface",
            "value": "surface",
            "colors": [surface]
        },
        {
            "text": "Inverse Surface",
            "value": "inverseSurface",
            "colors": [inverseSurface]
        },
        // Pairs — visualiser gradients
        {
            "text": "Primary",
            "value": "primary",
            "colors": [primary, inversePrimary]
        },
        {
            "text": "Secondary",
            "value": "secondary",
            "colors": [secondary, primary]
        },
        {
            "text": "Tertiary",
            "value": "tertiary",
            "colors": [tertiary, secondary]
        },
        {
            "text": "Warm",
            "value": "warm",
            "colors": [error, tertiary]
        },
        {
            "text": "Inverse",
            "value": "inverse",
            "colors": [primaryContainer, primary]
        }
    ]

    // Registry slices by swatch count (a trio slice)
    readonly property var singleRoles: pickableRoles.filter(r => r.colors.length === 1)
    readonly property var pairRoles: pickableRoles.filter(r => r.colors.length === 2)

    // --- Local State ---

    // Session-only override set by ThemeToggle (bar widget). When non-empty,
    // matugen uses this instead of the persisted colorScheme. Cleared by
    // clearModeOverride() (next wallpaper reverts to the persisted preference)
    // and by setThemeMode() (Settings selection takes precedence).
    property string overrideMode: ""

    // Applied palette, written internally by MatusMatugenService after each
    // recolor; falls back to the baked-in scheme below until the first
    // successful parse.
    property var appliedPalette: fallbackPalette

    // Live wallpaper-preview palette (launcher carousel). Set by
    // MatusMatugenService from a dry-run generation for the previewed
    // wallpaper; never persisted. Null when not previewing.
    property var previewPalette: null

    // Single read point for all color consumers — a preview palette fully
    // replaces the applied one while active (caelestia-style flag swap).
    readonly property var paletteData: root.previewPalette !== null ? root.previewPalette : root.appliedPalette

    readonly property var darkColors: paletteData.colors ? paletteData.colors.dark : ({})
    readonly property var lightColors: paletteData.colors ? paletteData.colors.light : ({})
    readonly property var colors: currentTheme === "dark" ? darkColors : lightColors

    // matugen's `current` output — the source of truth for theme detection.
    readonly property color currentColor: paletteData.current

    // Baked-in fallback scheme used until the first palette parse (and on
    // parse failure) — same shape as the internal palette file the service
    // writes (~/.cache/matushell/colors.json).
    readonly property var fallbackPalette: ({
            "current": "#1a1110",
            "colors": {
                "dark": {
                    "background": "#1a1110",
                    "error": "#ffb4ab",
                    "error_container": "#93000a",
                    "inverse_on_surface": "#392e2d",
                    "inverse_primary": "#904a45",
                    "inverse_surface": "#f1dedc",
                    "on_background": "#f1dedc",
                    "on_error": "#690005",
                    "on_error_container": "#ffdad6",
                    "on_primary": "#571e1b",
                    "on_primary_container": "#ffdad6",
                    "on_primary_fixed": "#3b0908",
                    "on_primary_fixed_variant": "#73332f",
                    "on_secondary": "#442927",
                    "on_secondary_container": "#ffdad6",
                    "on_secondary_fixed": "#2c1513",
                    "on_secondary_fixed_variant": "#5d3f3c",
                    "on_surface": "#f1dedc",
                    "on_surface_variant": "#d8c2bf",
                    "on_tertiary": "#402d04",
                    "on_tertiary_container": "#fedea6",
                    "on_tertiary_fixed": "#261900",
                    "on_tertiary_fixed_variant": "#584419",
                    "outline": "#a08c8a",
                    "outline_variant": "#534342",
                    "primary": "#ffb3ad",
                    "primary_container": "#73332f",
                    "primary_fixed": "#ffdad6",
                    "primary_fixed_dim": "#ffb3ad",
                    "scrim": "#000000",
                    "secondary": "#e7bdb9",
                    "secondary_container": "#5d3f3c",
                    "secondary_fixed": "#ffdad6",
                    "secondary_fixed_dim": "#e7bdb9",
                    "shadow": "#000000",
                    "source_color": "#b78c88",
                    "surface": "#1a1110",
                    "surface_bright": "#423735",
                    "surface_container": "#271d1c",
                    "surface_container_high": "#322827",
                    "surface_container_highest": "#3d3231",
                    "surface_container_low": "#231918",
                    "surface_container_lowest": "#140c0b",
                    "surface_dim": "#1a1110",
                    "surface_tint": "#ffb3ad",
                    "surface_variant": "#534342",
                    "tertiary": "#e1c28c",
                    "tertiary_container": "#584419",
                    "tertiary_fixed": "#fedea6",
                    "tertiary_fixed_dim": "#e1c28c"
                },
                "light": {
                    "background": "#fff8f7",
                    "error": "#ba1a1a",
                    "error_container": "#ffdad6",
                    "inverse_on_surface": "#ffedeb",
                    "inverse_primary": "#ffb3ad",
                    "inverse_surface": "#392e2d",
                    "on_background": "#231918",
                    "on_error": "#ffffff",
                    "on_error_container": "#410002",
                    "on_primary": "#ffffff",
                    "on_primary_container": "#3b0908",
                    "on_primary_fixed": "#3b0908",
                    "on_primary_fixed_variant": "#73332f",
                    "on_secondary": "#ffffff",
                    "on_secondary_container": "#2c1513",
                    "on_secondary_fixed": "#2c1513",
                    "on_secondary_fixed_variant": "#5d3f3c",
                    "on_surface": "#231918",
                    "on_surface_variant": "#534342",
                    "on_tertiary": "#ffffff",
                    "on_tertiary_container": "#261900",
                    "on_tertiary_fixed": "#261900",
                    "on_tertiary_fixed_variant": "#584419",
                    "outline": "#857371",
                    "outline_variant": "#d8c2bf",
                    "primary": "#904a45",
                    "primary_container": "#ffdad6",
                    "primary_fixed": "#ffdad6",
                    "primary_fixed_dim": "#ffb3ad",
                    "scrim": "#000000",
                    "secondary": "#775653",
                    "secondary_container": "#ffdad6",
                    "secondary_fixed": "#ffdad6",
                    "secondary_fixed_dim": "#e7bdb9",
                    "shadow": "#000000",
                    "source_color": "#b78c88",
                    "surface": "#fff8f7",
                    "surface_bright": "#fff8f7",
                    "surface_container": "#fceae8",
                    "surface_container_high": "#f6e4e2",
                    "surface_container_highest": "#f1dedc",
                    "surface_container_low": "#fff0ef",
                    "surface_container_lowest": "#ffffff",
                    "surface_dim": "#e8d6d4",
                    "surface_tint": "#904a45",
                    "surface_variant": "#f5dddb",
                    "tertiary": "#725b2e",
                    "tertiary_container": "#fedea6",
                    "tertiary_fixed": "#fedea6",
                    "tertiary_fixed_dim": "#e1c28c"
                }
            }
        })

    // --- Signals ---

    // Emitted to request a matugen recolor. MatusMatugenService connects to
    // re-run matugen. Emitted by setThemeMode (theme toggle).
    // Auto-detect (updateAutoTheme) does NOT emit this.
    signal recolorRequested

    // Emitted only by setThemeMode on a user dark/light mode change. OSD
    // connects to show instant feedback.
    signal themeModeChanged

    // Emitted when a theme mode change is rejected (OLED dark-lock). The shared
    // OSD connects once, so every caller (launcher, Hub, shortcuts, widget)
    // gets the same blocked feedback; IPC additionally surfaces the reason.
    signal themeChangeBlocked(string reason)

    // --- Theme Mode Functions ---

    // Re-derive the displayed theme from matugen's `current` output (the source of
    // truth). Runs on colorFile load + onCurrentColorChanged, so it catches both
    // shell-initiated runs and external `matugen -m <mode>` runs. When the detected
    // mode differs, sync currentTheme. colorScheme is also synced — except when set
    // to "smart", which is a user preference that must survive auto-detection.
    function updateAutoTheme(suppressPersist) {
        // OLED mode is dark-locked; the palette is always generated dark there.
        var detected = oledMode ? "dark" : (Qt.colorEqual(currentColor, lightColors.background) ? "light" : "dark")
        if (currentTheme !== detected) {
            currentTheme = detected
            MatusLogger.log("Theme", "Synced to " + detected + " (from palette output)")
        }
        // A preview palette describes the previewed wallpaper, not the applied
        // one — never rewrite the persisted preference from it. The sync
        // happens naturally when the preview ends and the applied palette
        // (whose current always matches its generation mode) re-binds. While
        // OLED mode is on the persisted preference is never rewritten either
        // (detected is forced "dark"). On OLED exit the applied palette is
        // still stale OLED-dark until the restorative recolor lands, so the
        // caller suppresses the persisted write there; the authoritative sync
        // happens on the fresh palette load in colorFile.onLoaded. In-memory
        // currentTheme is restored immediately even if that recolor never
        // comes (daemon down).
        const persistableCustom = !isCustomSource || (customSupportsDark && customSupportsLight)
        if (!suppressPersist && !oledMode && previewPalette === null && persistableCustom && MatusConfig.theme.mode !== "smart" && MatusConfig.theme.mode !== detected)
            MatusConfig.theme.mode = detected
    }

    // Swaps the live preview palette (null clears). Input is a fully
    // validated palette from MatusMatugenService — same shape as the
    // persisted palette file.
    function setPreviewPalette(palette) {
        root.previewPalette = palette
    }

    // User-requested mode change: persist + flip currentTheme immediately + trigger a
    // matugen recolor. "smart" skips the instant flip (currentTheme is set later by
    // updateAutoTheme when matugen completes) and the OSD signal (which says Dark/Light).
    // Returns "" on success, or the rejection reason (OLED dark-lock / single-mode custom).
    function setThemeMode(mode): string {
        if (oledMode) {
            const reason = "Blocked by OLED mode (dark theme locked)"
            MatusLogger.warn("Theme", reason)
            themeChangeBlocked(reason)
            return reason
        }
        const blocked = _checkCustomModeAllowed(mode)
        if (blocked.length > 0) {
            MatusLogger.warn("Theme", blocked)
            themeChangeBlocked(blocked)
            return blocked
        }
        if (MatusConfig.theme.mode === mode && overrideMode.length === 0)
            return ""
        overrideMode = ""
        MatusConfig.theme.mode = mode
        if (mode !== "smart")
            currentTheme = mode
        MatusLogger.log("Theme", "Recoloring to " + mode)
        if (canRecolor)
            recolorRequested()
        if (mode !== "smart")
            themeModeChanged()
        return ""
    }

    function _checkCustomModeAllowed(mode: string): string {
        if (!isCustomSource)
            return ""
        if (mode === "smart")
            return "Smart mode requires Dynamic wallpaper colours"
        if (mode === "dark" && !customSupportsDark)
            return "Current custom palette is light-only"
        if (mode === "light" && !customSupportsLight)
            return "Current custom palette is dark-only"
        return ""
    }

    // ThemeToggle (bar): session-only override — does NOT persist to theme.mode.
    // If the user set "smart" in Settings, that preference survives; the override
    // is cleared on the next applyWallpaper() or colour source change.
    // Returns "" on success, or the rejection reason (OLED dark-lock / single-mode custom).
    function toggleTheme(): string {
        if (oledMode) {
            const reason = "Blocked by OLED mode (dark theme locked)"
            MatusLogger.warn("Theme", reason)
            themeChangeBlocked(reason)
            return reason
        }
        var mode = currentTheme === "dark" ? "light" : "dark"
        const blocked = _checkCustomModeAllowed(mode)
        if (blocked.length > 0) {
            MatusLogger.warn("Theme", blocked)
            themeChangeBlocked(blocked)
            return blocked
        }
        overrideMode = mode
        currentTheme = mode
        MatusLogger.log("Theme", "Session override: " + mode)
        if (canRecolor)
            recolorRequested()
        themeModeChanged()
        return ""
    }

    // Drops any session override so the persisted colorScheme applies again.
    function clearModeOverride() {
        overrideMode = ""
    }

    // --- Color Helper Functions ---

    function resolveBarGroupColor(role) {
        if (role === "surfaceContainerLow")
            return withAlpha(surfaceContainerLow, MatusConfig.appearance.layerTransparency)

        if (role === "surfaceContainerHigh")
            return withAlpha(surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

        if (role === "surfaceContainerHighest")
            return withAlpha(surfaceContainerHighest, MatusConfig.appearance.layerTransparency)

        if (role === "surfaceVariant")
            return withAlpha(surfaceVariant, MatusConfig.appearance.layerTransparency)

        if (role === "primaryContainer")
            return withAlpha(primaryContainer, MatusConfig.appearance.layerTransparency)

        if (role === "secondaryContainer")
            return withAlpha(secondaryContainer, MatusConfig.appearance.layerTransparency)

        if (role === "tertiaryContainer")
            return withAlpha(tertiaryContainer, MatusConfig.appearance.layerTransparency)

        return withAlpha(surfaceContainer, MatusConfig.appearance.layerTransparency)
    }

    // On-color counterpart for bar group chrome roles (marks drawn on the group color)
    function resolveBarGroupOnColor(role) {
        if (role === "primaryContainer")
            return primaryContainerOn

        if (role === "secondaryContainer")
            return secondaryContainerOn

        if (role === "tertiaryContainer")
            return tertiaryContainerOn

        return surfaceOn
    }

    function withAlpha(baseColor, alpha) {
        return Qt.rgba(baseColor.r, baseColor.g, baseColor.b, alpha)
    }

    function transparentize(c, percentage) {
        var col = typeof c === "string" ? Qt.color(c) : c
        return Qt.rgba(col.r, col.g, col.b, col.a * (1 - percentage))
    }

    function mix(c1, c2, ratio) {
        var a = typeof c1 === "string" ? Qt.color(c1) : c1
        var b = typeof c2 === "string" ? Qt.color(c2) : c2
        return Qt.rgba(ratio * a.r + (1 - ratio) * b.r, ratio * a.g + (1 - ratio) * b.g, ratio * a.b + (1 - ratio) * b.b, ratio * a.a + (1 - ratio) * b.a)
    }

    // Registry entry for a MatusConfig.visualiser.color key — pair-role
    // lookup; unknown/stale persisted values fall back to the first pair.
    function visualiserPalette(key) {
        for (let i = 0; i < pairRoles.length; i++) {
            if (pairRoles[i].value === key)
                return pairRoles[i]
        }

        return pairRoles[0]
    }

    // Matugen color role by config key
    function roleColor(key) {
        if (key === "primary")
            return primary
        if (key === "primaryContainer")
            return primaryContainer
        if (key === "secondary")
            return secondary
        if (key === "tertiary")
            return tertiary
        if (key === "error")
            return error
        if (key === "surface")
            return surface
        if (key === "inverseSurface")
            return inverseSurface
        MatusLogger.warn("Theme", "Unknown role color key: " + key + ", falling back to primary")
        return primary
    }

    // Readable on-color counterpart for a pickable background role (M3 pairing)
    function roleOnColor(key) {
        if (key === "primary")
            return primaryOn
        if (key === "primaryContainer")
            return primaryContainerOn
        if (key === "secondary")
            return secondaryOn
        if (key === "tertiary")
            return tertiaryOn
        if (key === "surface")
            return surfaceOn
        if (key === "inverseSurface")
            return inverseOnSurface
        MatusLogger.warn("Theme", "Unknown role on-color key: " + key + ", falling back to surfaceOn")
        return surfaceOn
    }

    // Encapsulates active or opposite-mode palette roles so callers never touch raw colors.* JSON keys
    function rolePalette(inverted) {
        if (!inverted) {
            return {
                "surfaceOn": surfaceOn,
                "primary": primary,
                "inverseSurface": inverseSurface,
                "shadow": shadow
            }
        }
        const c = isDark ? lightColors : darkColors
        return {
            "surfaceOn": Qt.color(c.on_surface ?? surfaceOn),
            "primary": Qt.color(c.primary ?? primary),
            "inverseSurface": Qt.color(c.inverse_surface ?? inverseSurface),
            "shadow": Qt.color(c.shadow ?? shadow)
        }
    }

    // --- Internal Functions ---

    // Scales RGB channels uniformly to darken/saturate container colors in light theme
    // preventing them from washing out on transparent/blurred panels.
    function adaptContainer(c) {
        if (currentTheme === "dark")
            return c

        let colorObj = Qt.color(c)

        // Extract HSL coordinates
        let h = colorObj.hslHue
        let s = colorObj.hslSaturation
        let l = colorObj.hslLightness

        // Boost saturation (e.g., increase by 25%)
        let newSaturation = Math.min(1.0, s * 1.25)

        // Slightly lower the lightness to give the saturation room to breathe
        let newLightness = l * 0.95

        return Qt.hsla(h, newSaturation, newLightness, colorObj.a)
    }

    function parseColors() {
        try {
            var text = colorFile.text()
            if (text)
                root.appliedPalette = JSON.parse(text)
        } catch (e) {
            MatusLogger.error("Theme", "Failed to parse color file: " + e)
        }
    }

    Component.onCompleted: {
        if (!root._initialColorsLoaded) {
            root._initialColorsLoaded = true
            parseColors()
            updateAutoTheme()
        }
    }
    onCurrentColorChanged: updateAutoTheme()

    // OLED toggle: the mode handler owns the always-needed DISABLE recolor;
    // matugen-scope ENABLE recolors are owned by onOledMatugenScopeChanged
    // (oledMatugenScope flips false→true on enable; its `if (oledMode)` guard
    // excludes the disable transition). Shell-scope black lands instantly
    // through the surface override above. updateAutoTheme(!oledMode) applies
    // the dark lock on entry and restores currentTheme on exit, even when no
    // recolor fires (shell scope) or the daemon is down — suppressing the
    // persisted write there because the applied palette is still stale
    // OLED-dark until the recolor; the authoritative persisted sync happens
    // on the fresh palette load in colorFile.onLoaded.
    onOledModeChanged: {
        if (_revertingOled)
            return
        if (oledMode && !oledAllowed) {
            const reason = "Switch to a dark-capable palette to enable OLED mode"
            MatusLogger.warn("Theme", reason)
            _revertingOled = true
            MatusConfig.appearance.oledMode = false
            _revertingOled = false
            themeChangeBlocked(reason)
            return
        }
        MatusLogger.log("Theme", "OLED mode: " + oledMode)
        updateAutoTheme(!oledMode)
        if (!oledMode)
            recolorRequested()
    }

    // Handles startup races or late catalog arrival where oledMode was already
    // persisted true alongside a light-only custom palette.
    onOledAllowedChanged: {
        if (!oledAllowed && oledMode) {
            const reason = "OLED mode disabled (light-only custom palette)"
            MatusLogger.warn("Theme", reason)
            MatusConfig.appearance.oledMode = false
            themeChangeBlocked(reason)
        }
    }

    // Scope flip while OLED is on changes whether generation carries the
    // override — regenerate the palette to match.
    onOledMatugenScopeChanged: if (oledMode)
        recolorRequested()

    // --- Palette Persistence ---

    Timer {
        id: colorReloadTimer

        // speed up color read after matugen writes the file, but don't read half-written JSON
        interval: 100
        repeat: false
        onTriggered: colorFile.reload()
    }

    FileView {
        id: colorFile

        // Written by MatusMatugenService.
        // Internal to matushell — external consumers (nvim) read their own
        // matugen template output under ~/.cache/matugen/ instead.
        path: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation) + "/matushell/colors.json"
        blockLoading: true
        watchChanges: true
        // ponytail: debounce to avoid reading half-written palette JSON
        onFileChanged: colorReloadTimer.restart()
        onLoaded: {
            if (!root._initialColorsLoaded) {
                root._initialColorsLoaded = true
                parseColors()
                updateAutoTheme()
                return
            }
            parseColors()
            updateAutoTheme()
            // ponytail: re-apply dynamic alpha/blur rules wiped by Hyprland's matugen-triggered config reload
            MatusConfig.updateHyprlandLayerRules()
        }
    }

    FontLoader {
        id: flexLoader

        source: Qt.resolvedUrl("../assets/fonts/GoogleSansFlex.ttf")
    }

    FontLoader {
        id: titanOneLoader

        source: Qt.resolvedUrl("../assets/fonts/TitanOne-Regular.ttf")
    }
}
