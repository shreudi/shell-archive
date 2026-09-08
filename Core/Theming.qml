pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell.Io

Item {
    id: root

    // --- Theme Management ---

    property string currentTheme: "dark"

    // Session-only override set by ThemeToggle (bar widget). When non-empty,
    // matugen uses this instead of the persisted colorScheme. Cleared by
    // applyWallpaper() (next wallpaper reverts to persisted preference) and by
    // setThemeMode() (Settings selection takes precedence).
    property string _overrideMode: ""

    // The mode matugen actually runs with: override if active, else persisted colorScheme.
    readonly property string effectiveMode: _overrideMode.length > 0 ? _overrideMode : MatusConfig.colorScheme

    readonly property var _defaultConfig: ({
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
    property var config: _defaultConfig

    readonly property var darkColors: config.colors ? config.colors.dark : ({})
    readonly property var lightColors: config.colors ? config.colors.light : ({})
    readonly property var colors: currentTheme === "dark" ? darkColors : lightColors

    readonly property color currentColor: config.current

    readonly property color primary: colors.primary
    readonly property color primaryOn: colors.on_primary
    readonly property color primaryContainer: _adaptiveContainer(colors.primary_container)
    readonly property color primaryContainerOn: colors.on_primary_container
    readonly property color primaryFixed: colors.primary_fixed
    readonly property color primaryFixedDim: colors.primary_fixed_dim
    readonly property color onPrimaryFixed: colors.on_primary_fixed
    readonly property color onPrimaryFixedVariant: colors.on_primary_fixed_variant

    readonly property color secondary: colors.secondary
    readonly property color secondaryOn: colors.on_secondary
    readonly property color secondaryContainer: _adaptiveContainer(colors.secondary_container)
    readonly property color secondaryContainerOn: colors.on_secondary_container
    readonly property color secondaryFixed: colors.secondary_fixed
    readonly property color secondaryFixedDim: colors.secondary_fixed_dim
    readonly property color onSecondaryFixed: colors.on_secondary_fixed
    readonly property color onSecondaryFixedVariant: colors.on_secondary_fixed_variant

    readonly property color tertiary: colors.tertiary
    readonly property color tertiaryOn: colors.on_tertiary
    readonly property color tertiaryContainer: _adaptiveContainer(colors.tertiary_container)
    readonly property color tertiaryContainerOn: colors.on_tertiary_container
    readonly property color tertiaryFixed: colors.tertiary_fixed
    readonly property color tertiaryFixedDim: colors.tertiary_fixed_dim
    readonly property color onTertiaryFixed: colors.on_tertiary_fixed
    readonly property color onTertiaryFixedVariant: colors.on_tertiary_fixed_variant

    readonly property color surface: colors.surface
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

    readonly property color sourceColor: colors.source_color

    // --- Modal Shadow Tokens (Hub window + centered modals) ---
    readonly property color modalShadowColor: shadow
    readonly property real modalShadowOpacity: 0.3
    readonly property real modalShadowBlur: 1.0
    readonly property int modalShadowOffsetY: 0
    readonly property int modalShadowOffsetX: 0

    // --- Shell Shadow Tokens (unified shell surface) ---
    readonly property color shellShadowColor: shadow
    readonly property real shellShadowOpacity: 0.7
    readonly property int shellShadowBlurMax: 20

    readonly property color background: colors.background
    readonly property color backgroundOn: colors.on_background

    // --- Font Families ---

    readonly property string fontFamily: flexLoader.name
    readonly property string fontFamilyDisplay: titanOneLoader.name
    readonly property string fontFamilyMono: "Google Sans Code"
    readonly property string fontFamilyNerd: "JetBrainsMono Nerd Font"
    readonly property string fontFamilyIcon: "Material Symbols Rounded"

    // --- Font Weights ---

    readonly property int fontWeightLight: Font.Light
    readonly property int fontWeightNormal: Font.Normal
    readonly property int fontWeightMedium: Font.Medium
    readonly property int fontWeightDemiBold: Font.DemiBold
    readonly property int fontWeightBold: Font.Bold

    // --- Variable Font Axes (Google Sans Flex) ---
    // Qt 6.7+ Font.variableAxes. These provide true intermediate weights that
    // Font.* enums cannot (Font.Normal=400 but design wants 450; Font.DemiBold=600
    // but design wants 550). Use these instead of font.weight for Flex text.
    readonly property var fontAxesLight: ({
            "wght": 300,
            "wdth": 100
        })
    readonly property var fontAxesRegular: ({
            "wght": 450,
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
            "wght": 700,
            "wdth": 100
        })

    // --- Material Symbols Icon Grade ---
    // Grade compensation for dark mode (icons get lighter grade so light-on-dark
    // reads as the same visual weight as dark-on-light).
    readonly property int fontIconGrad: currentTheme === "dark" ? -25 : 0

    // --- Scale Multipliers ---

    readonly property real fontMultiplier: 0.6 + (MatusConfig.fontScale * 0.08)
    readonly property real paddingMultiplier: 0.6 + (MatusConfig.paddingScale * 0.08)
    readonly property real spacingMultiplier: 0.6 + (MatusConfig.spacingScale * 0.08)
    readonly property real radiusMultiplier: MatusConfig.radiusScale / 5.0

    // --- Font Size Tokens (scaled by fontMultiplier) ---

    readonly property int fontSizeSmallest: Math.round(10 * fontMultiplier)
    readonly property int fontSizeSmaller: Math.round(12 * fontMultiplier)
    readonly property int fontSizeSmallie: Math.round(13 * fontMultiplier)
    readonly property int fontSizeSmall: Math.round(15 * fontMultiplier)
    readonly property int fontSizeNormal: Math.round(16 * fontMultiplier)
    readonly property int fontSizeLarge: Math.round(17 * fontMultiplier)
    readonly property int fontSizeLarger: Math.round(19 * fontMultiplier)
    readonly property int fontSizeHuge: Math.round(22 * fontMultiplier)
    readonly property int fontSizeHugeass: Math.round(23 * fontMultiplier)
    readonly property int fontSizeTitle: Math.round(26 * fontMultiplier)
    readonly property int fontSizeDisplay: Math.round(30 * fontMultiplier)

    // --- Icon Size Tokens (scaled by fontMultiplier) ---

    readonly property int iconSizeSm: Math.round(16 * fontMultiplier)
    readonly property int iconSize: Math.round(18 * fontMultiplier)
    readonly property int iconSizeMd: Math.round(20 * fontMultiplier)
    readonly property int iconSizeLg: Math.round(22 * fontMultiplier)
    readonly property int iconSizeXl: Math.round(24 * fontMultiplier)
    readonly property int iconSizeXXl: Math.round(28 * fontMultiplier)

    // --- Spacing Tokens (scaled by spacingMultiplier) ---

    readonly property int spacingSm: Math.round(4 * spacingMultiplier)
    readonly property int spacing: Math.round(8 * spacingMultiplier)
    readonly property int spacingMd: Math.round(12 * spacingMultiplier)
    readonly property int spacingLg: Math.round(16 * spacingMultiplier)
    readonly property int spacingXl: Math.round(20 * spacingMultiplier)

    // --- Radius Tokens (scaled by radiusMultiplier) ---

    readonly property int radiusTrack: Math.round(4 * radiusMultiplier)
    readonly property int radiusHandle: Math.round(5 * radiusMultiplier)
    readonly property int radiusSm: Math.round(8 * radiusMultiplier)
    readonly property int radius: Math.round(12 * radiusMultiplier)
    readonly property int radiusMd: Math.round(16 * radiusMultiplier)
    readonly property int radiusLg: Math.round(20 * radiusMultiplier)
    readonly property int bulgeSize: Math.round(24 * radiusMultiplier)
    readonly property int bulgeSizeSm: Math.round(22 * radiusMultiplier)
    readonly property int radiusLockCard: 75
    readonly property int radiusPill: 999

    // --- Padding / Dimension Tokens (scaled by paddingMultiplier) ---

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
    readonly property int barHeight: Math.round(MatusConfig.barHeight * paddingMultiplier)
    readonly property int barPillHeight: Math.round(30 * paddingMultiplier)
    readonly property int barPadding: Math.round(8 * paddingMultiplier)
    readonly property int barMargin: Math.round(10 * paddingMultiplier)
    readonly property int barMarginSide: Math.round(20 * paddingMultiplier)
    readonly property int panelPaddingSm: Math.round(10 * paddingMultiplier)
    readonly property int panelPadding: Math.round(14 * paddingMultiplier)
    readonly property int panelPaddingLg: Math.round(18 * paddingMultiplier)
    readonly property int progressSize: Math.round(48 * paddingMultiplier)
    readonly property int progressThickness: Math.round(4 * paddingMultiplier)

    // --- Dock Dimension Tokens (scaled by paddingMultiplier) ---

    readonly property int dockIconSize: Math.round(35 * paddingMultiplier)
    readonly property int dockHeight: Math.round((MatusConfig.barMode === "connected" ? 52 : 58) * paddingMultiplier)
    readonly property int dockPanelWidth: Math.round(520 * paddingMultiplier)
    readonly property int dockMinWidth: Math.round(160 * paddingMultiplier)
    readonly property int dockConnectedYOffset: MatusConfig.barMode === "connected" ? Math.round(4 * paddingMultiplier) : 0

    // --- Opacity Tokens (unscaled) ---

    readonly property real opacityHover: 0.08
    readonly property real opacityPress: 0.12
    readonly property real opacityDisabled: 0.38
    readonly property real opacityHint: 0.6
    readonly property real opacitySecondary: 0.7
    readonly property real opacityNearFull: 0.9
    readonly property real opacityScrim: 0.4
    readonly property real opacityScrimHeavy: 0.5
    readonly property real opacityScrimModal: 0.45

    // --- Plain Duration Tokens (scaled by animSpeedScale / 100) ---

    readonly property int plainDurationShort1: Math.max(1, Math.round(50 * MatusConfig.animSpeedScale / 100))
    readonly property int plainDurationShort2: Math.max(1, Math.round(100 * MatusConfig.animSpeedScale / 100))
    readonly property int plainDurationShort3: Math.max(1, Math.round(150 * MatusConfig.animSpeedScale / 100))
    readonly property int plainDurationShort4: Math.max(1, Math.round(200 * MatusConfig.animSpeedScale / 100))
    readonly property int plainDurationMedium1: Math.max(1, Math.round(250 * MatusConfig.animSpeedScale / 100))
    readonly property int plainDurationMedium2: Math.max(1, Math.round(300 * MatusConfig.animSpeedScale / 100))
    readonly property int plainDurationMedium3: Math.max(1, Math.round(350 * MatusConfig.animSpeedScale / 100))
    readonly property int plainDurationMedium4: Math.max(1, Math.round(400 * MatusConfig.animSpeedScale / 100))
    readonly property int plainDurationLong1: Math.max(1, Math.round(450 * MatusConfig.animSpeedScale / 100))
    readonly property int plainDurationLong2: Math.max(1, Math.round(500 * MatusConfig.animSpeedScale / 100))
    readonly property int plainDurationLong3: Math.max(1, Math.round(550 * MatusConfig.animSpeedScale / 100))
    readonly property int plainDurationLong4: Math.max(1, Math.round(600 * MatusConfig.animSpeedScale / 100))
    readonly property int plainDurationExtraLong1: Math.max(1, Math.round(700 * MatusConfig.animSpeedScale / 100))
    readonly property int plainDurationExtraLong2: Math.max(1, Math.round(800 * MatusConfig.animSpeedScale / 100))
    readonly property int plainDurationExtraLong3: Math.max(1, Math.round(900 * MatusConfig.animSpeedScale / 100))
    readonly property int plainDurationExtraLong4: Math.max(1, Math.round(1000 * MatusConfig.animSpeedScale / 100))

    // --- Motion Curve Tokens (scheme-aware, M3 spring approximations) ---
    // Scheme (Expressive/Standard) toggled by animOvershootEnabled
    // Spatial curves overshoot in Expressive, clean in Standard
    // Effects curves never overshoot (identical in both schemes)

    // Internal raw bezier approximations (not consumed outside Theming.qml)
    readonly property var _expressiveFastSpatial: [0.42, 1.67, 0.21, 0.9, 1, 1]
    readonly property var _expressiveDefaultSpatial: [0.38, 1.21, 0.22, 1, 1, 1]
    readonly property var _expressiveSlowSpatial: [0.39, 1.29, 0.35, 0.98, 1, 1]
    readonly property var _expressiveFastEffects: [0.31, 0.94, 0.34, 1, 1, 1]
    readonly property var _expressiveDefaultEffects: [0.34, 0.80, 0.34, 1, 1, 1]
    readonly property var _expressiveSlowEffects: [0.34, 0.88, 0.34, 1, 1, 1]

    readonly property var _standardFastSpatial: [0.27, 1.06, 0.18, 1, 1, 1]
    readonly property var _standardDefaultSpatial: [0.27, 1.06, 0.18, 1, 1, 1]
    readonly property var _standardSlowSpatial: [0.27, 1.06, 0.18, 1, 1, 1]

    // Scheme-aware motion curves
    readonly property var motionCurveFastSpatial: MatusConfig.animOvershootEnabled ? _expressiveFastSpatial : _standardFastSpatial
    readonly property var motionCurveDefaultSpatial: MatusConfig.animOvershootEnabled ? _expressiveDefaultSpatial : _standardDefaultSpatial
    readonly property var motionCurveSlowSpatial: MatusConfig.animOvershootEnabled ? _expressiveSlowSpatial : _standardSlowSpatial
    readonly property var motionCurveFastEffects: _expressiveFastEffects
    readonly property var motionCurveDefaultEffects: _expressiveDefaultEffects
    readonly property var motionCurveSlowEffects: _expressiveSlowEffects

    // Paired motion durations (M3 recommended, scaled by animSpeedScale)
    readonly property int motionDurationFastSpatial: plainDurationMedium3
    readonly property int motionDurationDefaultSpatial: plainDurationLong2
    readonly property int motionDurationSlowSpatial: Math.max(1, Math.round((MatusConfig.animOvershootEnabled ? 650 : 750) * MatusConfig.animSpeedScale / 100))
    readonly property int motionDurationFastEffects: plainDurationShort3
    readonly property int motionDurationDefaultEffects: plainDurationShort4
    readonly property int motionDurationSlowEffects: plainDurationMedium2

    // --- Plain Easing Tokens ---
    // Non-spring easing curves for specific motion patterns (path animations, enter/exit)

    readonly property var plainEasingStandard: [0.2, 0, 0, 1, 1, 1]
    readonly property var plainEasingStandardDecel: [0, 0, 0, 1, 1, 1]
    readonly property var plainEasingStandardAccel: [0.3, 0, 1, 1, 1, 1]

    readonly property var plainEasingEmphasized: [0.2, 0.6, 0, 1, 1, 1]
    readonly property var plainEasingEmphasizedDecel: [0.05, 0.7, 0.1, 1, 1, 1]
    readonly property var plainEasingEmphasizedAccel: [0.3, 0, 0.8, 0.15, 1, 1]

    // --- Overshoot Tokens ---

    readonly property real _overshootMul: MatusConfig.animOvershootStrength / 100
    readonly property real panelOvershootScale: 0.88 * _overshootMul
    readonly property real panelOvershootOffset: 44 * _overshootMul
    readonly property int panelOvershootBuffer: Math.round(33 * _overshootMul)

    // --- Visualizer Palettes ---
    // Single source for the audio visualizer color presets, shared by the
    // background renderer (CavaVisualiser) and the Hub swatch picker. `key`
    // matches the MatusConfig.visualizerColor values; main fills bars /
    // gradient bottom, alt tops the wave gradient.
    readonly property var visualizerPalettes: [
        {
            "key": "primary",
            "label": "Primary",
            "main": primary,
            "alt": inversePrimary
        },
        {
            "key": "secondary",
            "label": "Secondary",
            "main": secondary,
            "alt": primary
        },
        {
            "key": "tertiary",
            "label": "Tertiary",
            "main": tertiary,
            "alt": secondary
        },
        {
            "key": "warm",
            "label": "Warm",
            "main": error,
            "alt": tertiary
        },
        {
            "key": "deep",
            "label": "Deep",
            "main": primaryContainer,
            "alt": primary
        }
    ]

    // Emitted to request a matugen recolor. MatusWallpaperService connects to re-run
    // matugen. Emitted by setThemeMode (theme toggle) AND by generator toggle / command
    // submit. Auto-detect (updateAutoTheme) does NOT emit this.
    signal recolorRequested

    // Emitted only by setThemeMode on a user dark/light mode change. OSD connects to
    // show instant feedback. Generator toggle / command submit do NOT emit this, so
    // they recolor without popping a misleading "Dark/Light Theme" OSD.
    signal themeModeChanged

    // --- Helper Functions ---

    // Re-derive the displayed theme from matugen's `current` output (the source of
    // truth). Runs on colorFile load + onCurrentColorChanged, so it catches both
    // shell-initiated runs and external `matugen -m <mode>` runs. When the detected
    // mode differs, sync currentTheme. colorScheme is also synced — except when set
    // to "smart", which is a user preference that must survive auto-detection.
    function updateAutoTheme() {
        var detected = Qt.colorEqual(currentColor, lightColors.background) ? "light" : "dark";
        if (currentTheme !== detected) {
            currentTheme = detected;
            MatusLogger.log("Theme", "Synced to " + detected + " (from matugen output)");
        }
        if (MatusConfig.colorScheme !== "smart" && MatusConfig.colorScheme !== detected)
            MatusConfig.colorScheme = detected;
    }

    // User-requested mode change: persist + flip currentTheme immediately + trigger a
    // matugen recolor. "smart" skips the instant flip (currentTheme is set later by
    // updateAutoTheme when matugen completes) and the OSD signal (which says Dark/Light).
    function setThemeMode(mode) {
        if (MatusConfig.colorScheme === mode && _overrideMode.length === 0)
            return;
        _overrideMode = "";
        MatusConfig.colorScheme = mode;
        if (mode !== "smart")
            currentTheme = mode;
        MatusLogger.log("Theme", "Recoloring to " + mode);
        if (MatusConfig.wallpaperEnabled)
            recolorRequested();
        if (mode !== "smart")
            themeModeChanged();
    }

    // ThemeToggle (bar): session-only override — does NOT persist to colorScheme.
    // If the user set "smart" in Settings, that preference survives; the override
    // is cleared on the next applyWallpaper() call.
    function toggleTheme() {
        var mode = currentTheme === "dark" ? "light" : "dark";
        _overrideMode = mode;
        currentTheme = mode;
        MatusLogger.log("Theme", "Session override: " + mode);
        if (MatusConfig.wallpaperEnabled)
            recolorRequested();
        themeModeChanged();
    }

    // Scales a raw animation duration/delay (ms) by the user's anim speed.
    // Clamped to 1ms so scaled animations never degenerate into instant jumps.
    function scaledMs(base) {
        return Math.max(1, Math.round(base * MatusConfig.animSpeedScale / 100));
    }

    function withAlpha(baseColor, alpha) {
        return Qt.rgba(baseColor.r, baseColor.g, baseColor.b, alpha);
    }

    function mix(c1, c2, ratio) {
        var a = Qt.color(c1);
        var b = Qt.color(c2);
        return Qt.rgba(ratio * a.r + (1 - ratio) * b.r, ratio * a.g + (1 - ratio) * b.g, ratio * a.b + (1 - ratio) * b.b, ratio * a.a + (1 - ratio) * b.a);
    }

    // Palette preset for a MatusConfig.visualizerColor key — unknown/stale
    // persisted values fall back to the default primary preset.
    function visualizerPalette(key) {
        for (let i = 0; i < visualizerPalettes.length; i++) {
            if (visualizerPalettes[i].key === key)
                return visualizerPalettes[i];
        }

        return visualizerPalettes[0];
    }

    // Scales RGB channels uniformly to darken/saturate container colors in light theme
    // preventing them from washing out on transparent/blurred panels.
    function _adaptiveContainer(c) {
        if (currentTheme === "dark")
            return c;

        let colorObj = Qt.color(c);

        // Extract HSL coordinates
        let h = colorObj.hslHue;
        let s = colorObj.hslSaturation;
        let l = colorObj.hslLightness;

        // Boost saturation (e.g., increase by 25%)
        let newSaturation = Math.min(1.0, s * 1.25);

        // Slightly lower the lightness to give the saturation room to breathe
        let newLightness = l * 0.95;

        return Qt.hsla(h, newSaturation, newLightness, colorObj.a);
    }

    function _parseColors() {
        try {
            var text = colorFile.text();
            if (text)
                root.config = JSON.parse(text);
        } catch (e) {
            MatusLogger.error("Theme", "Failed to parse color file: " + e);
        }
    }

    Component.onCompleted: {
        _parseColors();
        updateAutoTheme();
    }
    onCurrentColorChanged: updateAutoTheme()

    Timer {
        id: colorReloadTimer

        // speed up color read after matugen writes the file, but don't read half-written JSON
        interval: 100
        repeat: false
        onTriggered: colorFile.reload()
    }

    FileView {
        id: colorFile

        path: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation) + "/matugen/quickshell.json"
        blockLoading: true
        watchChanges: true
        // ponytail: debounce to avoid reading half-written matugen JSON
        onFileChanged: colorReloadTimer.restart()
        onLoaded: {
            _parseColors();
            updateAutoTheme();
            // ponytail: re-apply dynamic alpha/blur rules wiped by Hyprland's matugen-triggered config reload
            MatusConfig._updateHyprlandIgnoreAlpha();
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
