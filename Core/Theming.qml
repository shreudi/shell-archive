pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell.Io

Item {
    id: root

    // --- Theme Management ---

    property string currentTheme: "dark"
    property bool manualTheme: false

    readonly property var config: JSON.parse(colorFile.text())
    readonly property var darkColors: config.colors.dark
    readonly property var lightColors: config.colors.light
    readonly property var colors: currentTheme === "dark" ? darkColors : lightColors

    readonly property color currentColor: config.current

    readonly property color primary: colors.primary
    readonly property color primaryOn: colors.on_primary
    readonly property color primaryContainer: colors.primary_container
    readonly property color primaryContainerOn: colors.on_primary_container

    readonly property color secondary: colors.secondary
    readonly property color secondaryOn: colors.on_secondary
    readonly property color secondaryContainer: colors.secondary_container
    readonly property color secondaryContainerOn: colors.on_secondary_container

    readonly property color tertiary: colors.tertiary
    readonly property color tertiaryOn: colors.on_tertiary
    readonly property color tertiaryContainer: colors.tertiary_container
    readonly property color tertiaryContainerOn: colors.on_tertiary_container

    readonly property color surface: colors.surface
    readonly property color surfaceOn: colors.on_surface
    readonly property color surfaceVariant: colors.surface_variant
    readonly property color surfaceVariantOn: colors.on_surface_variant

    readonly property color surfaceContainer: colors.surface_container
    readonly property color surfaceContainerHigh: colors.surface_container_high
    readonly property color surfaceContainerHighest: colors.surface_container_highest

    readonly property color surfaceBright: colors.surface_bright
    readonly property color surfaceDim: colors.surface_dim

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

    // --- Font Families ---

    readonly property string fontFamily: "Google Sans"
    readonly property string fontFamilyMono: "Google Sans Code"
    readonly property string fontFamilyNerd: "JetBrainsMono Nerd Font"
    readonly property string fontFamilyIcon: "Material Symbols Rounded"
    readonly property string fontFamilyFlex: "Roboto Flex"

    // --- Scale Multipliers ---

    readonly property real fontMultiplier: 0.6 + (MatusConfig.fontScale * 0.08)
    readonly property real paddingMultiplier: 0.6 + (MatusConfig.paddingScale * 0.08)
    readonly property real spacingMultiplier: 0.6 + (MatusConfig.spacingScale * 0.08)
    readonly property real radiusMultiplier: MatusConfig.radiusScale / 5.0

    // --- Font Size Tokens (scaled by fontMultiplier) ---

    readonly property int fontSizeSm: Math.round(12 * fontMultiplier)
    readonly property int fontSize: Math.round(14 * fontMultiplier)
    readonly property int fontSizeMd: Math.round(16 * fontMultiplier)
    readonly property int fontSizeLg: Math.round(18 * fontMultiplier)
    readonly property int fontSizeXl: Math.round(20 * fontMultiplier)
    readonly property int fontSizeXxl: Math.round(22 * fontMultiplier)

    // --- Icon Size Tokens (scaled by fontMultiplier) ---

    readonly property int iconSizeSm: Math.round(16 * fontMultiplier)
    readonly property int iconSize: Math.round(18 * fontMultiplier)
    readonly property int iconSizeMd: Math.round(20 * fontMultiplier)
    readonly property int iconSizeLg: Math.round(24 * fontMultiplier)
    readonly property int iconSizeXl: Math.round(32 * fontMultiplier)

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
    readonly property int radiusLg: Math.round(18 * radiusMultiplier)
    readonly property int radiusPill: 999

    // --- Padding / Dimension Tokens (scaled by paddingMultiplier) ---

    readonly property int rowHeight: Math.round(48 * paddingMultiplier)
    readonly property int rowHeightSlim: Math.round(40 * paddingMultiplier)
    readonly property int rowHeightTall: Math.round(56 * paddingMultiplier)
    readonly property int rowHeightXtall: Math.round(72 * paddingMultiplier)
    readonly property int rowHeightSliderTall: Math.round(60 * paddingMultiplier)
    readonly property int rowHeightSliderXtall: Math.round(82 * paddingMultiplier)
    readonly property int iconCircleSize: Math.round(32 * paddingMultiplier)
    readonly property int toggleWidth: Math.round(46 * paddingMultiplier)
    readonly property int toggleHeight: Math.round(26 * paddingMultiplier)
    readonly property int barHeight: Math.round(35 * paddingMultiplier)
    readonly property int barPadding: Math.round(8 * paddingMultiplier)
    readonly property int barMargin: Math.round(10 * paddingMultiplier)
    readonly property int barMarginSide: Math.round(20 * paddingMultiplier)
    readonly property int panelPadding: Math.round(14 * paddingMultiplier)

    // --- Opacity Tokens (unscaled) ---

    readonly property real opacityHover: 0.08
    readonly property real opacityPress: 0.12
    readonly property real opacityDisabled: 0.38
    readonly property real opacityHint: 0.6
    readonly property real opacitySecondary: 0.7
    readonly property real opacityScrim: 0.4
    readonly property real opacityScrimHeavy: 0.5
    readonly property real opacityScrimModal: 0.45
    readonly property real opacityOsBg: 0.85

    // --- Duration Tokens (scaled by animSpeedScale / 100) ---

    readonly property int durationShort1: Math.max(1, Math.round(50 * MatusConfig.animSpeedScale / 100))
    readonly property int durationShort2: Math.max(1, Math.round(100 * MatusConfig.animSpeedScale / 100))
    readonly property int durationShort3: Math.max(1, Math.round(150 * MatusConfig.animSpeedScale / 100))
    readonly property int durationShort4: Math.max(1, Math.round(200 * MatusConfig.animSpeedScale / 100))
    readonly property int durationMedium1: Math.max(1, Math.round(250 * MatusConfig.animSpeedScale / 100))
    readonly property int durationMedium2: Math.max(1, Math.round(300 * MatusConfig.animSpeedScale / 100))
    readonly property int durationMedium3: Math.max(1, Math.round(350 * MatusConfig.animSpeedScale / 100))
    readonly property int durationMedium4: Math.max(1, Math.round(400 * MatusConfig.animSpeedScale / 100))
    readonly property int durationLong1: Math.max(1, Math.round(450 * MatusConfig.animSpeedScale / 100))
    readonly property int durationLong2: Math.max(1, Math.round(500 * MatusConfig.animSpeedScale / 100))
    readonly property int durationLong3: Math.max(1, Math.round(550 * MatusConfig.animSpeedScale / 100))
    readonly property int durationLong4: Math.max(1, Math.round(600 * MatusConfig.animSpeedScale / 100))
    readonly property int durationExtraLong1: Math.max(1, Math.round(700 * MatusConfig.animSpeedScale / 100))
    readonly property int durationExtraLong2: Math.max(1, Math.round(800 * MatusConfig.animSpeedScale / 100))
    readonly property int durationExtraLong3: Math.max(1, Math.round(900 * MatusConfig.animSpeedScale / 100))
    readonly property int durationExtraLong4: Math.max(1, Math.round(1000 * MatusConfig.animSpeedScale / 100))

    // Legacy duration aliases
    readonly property int animDurationShort: durationShort3
    readonly property int animDurationMedium: durationMedium1
    readonly property int animDurationLong: durationMedium3

    // --- M3 Spring Tokens ---
    // md.sys.motion.spring.[speed].[category]
    // Scheme (Expressive/Standard) toggled by animOvershootEnabled

    // Raw bezier approximations of M3 spring curves
    readonly property var easingExpressiveFastSpatial: [0.42, 1.67, 0.21, 0.9, 1, 1]
    readonly property var easingExpressiveDefaultSpatial: [0.38, 1.21, 0.22, 1, 1, 1]
    readonly property var easingExpressiveSlowSpatial: [0.39, 1.29, 0.35, 0.98, 1, 1]
    readonly property var easingExpressiveFastEffects: [0.31, 0.94, 0.34, 1, 1, 1]
    readonly property var easingExpressiveDefaultEffects: [0.34, 0.80, 0.34, 1, 1, 1]
    readonly property var easingExpressiveSlowEffects: [0.34, 0.88, 0.34, 1, 1, 1]

    readonly property var easingStandardFastSpatial: [0.27, 1.06, 0.18, 1, 1, 1]
    readonly property var easingStandardDefaultSpatial: [0.27, 1.06, 0.18, 1, 1, 1]
    readonly property var easingStandardSlowSpatial: [0.27, 1.06, 0.18, 1, 1, 1]

    // Scheme-aware spring curves
    readonly property var springFastSpatial: MatusConfig.animOvershootEnabled ? easingExpressiveFastSpatial : easingStandardFastSpatial
    readonly property var springDefaultSpatial: MatusConfig.animOvershootEnabled ? easingExpressiveDefaultSpatial : easingStandardDefaultSpatial
    readonly property var springSlowSpatial: MatusConfig.animOvershootEnabled ? easingExpressiveSlowSpatial : easingStandardSlowSpatial
    readonly property var springFastEffects: easingExpressiveFastEffects
    readonly property var springDefaultEffects: easingExpressiveDefaultEffects
    readonly property var springSlowEffects: easingExpressiveSlowEffects

    // Paired durations (M3 recommended, scaled by animSpeedScale)
    readonly property int springDurationFastSpatial: durationMedium3
    readonly property int springDurationDefaultSpatial: durationLong2
    readonly property int springDurationSlowSpatial: Math.max(1, Math.round((MatusConfig.animOvershootEnabled ? 650 : 750) * MatusConfig.animSpeedScale / 100))
    readonly property int springDurationFastEffects: durationShort3
    readonly property int springDurationDefaultEffects: durationShort4
    readonly property int springDurationSlowEffects: durationMedium2

    // --- Legacy Easing Tokens ---
    // M2-era easing curves for non-spring animations

    readonly property var easingStandard: [0.2, 0, 0, 1, 1, 1]
    readonly property var easingStandardDecel: [0, 0, 0, 1, 1, 1]
    readonly property var easingStandardAccel: [0.3, 0, 1, 1, 1, 1]

    readonly property var easingEmphasized: [0.2, 0.6, 0, 1, 1, 1]
    readonly property var easingEmphasizedDecel: [0.05, 0.7, 0.1, 1, 1, 1]
    readonly property var easingEmphasizedAccel: [0.3, 0, 0.8, 0.15, 1, 1]

    // Legacy easing aliases
    readonly property var animEasingStandard: easingStandard
    readonly property var animEasingEmphasizedDecel: easingEmphasizedDecel
    readonly property var animEasingEmphasizedAccel: easingEmphasizedAccel
    readonly property var animEasingExpressiveDefaultSpatial: easingExpressiveDefaultSpatial
    readonly property var animEasingExpressiveFastSpatial: easingExpressiveFastSpatial

    // --- Overshoot Tokens ---

    readonly property real _overshootMul: MatusConfig.animOvershootStrength / 100
    readonly property real panelOvershootScale: 0.88 * _overshootMul
    readonly property real panelOvershootOffset: 44 * _overshootMul
    readonly property int panelOvershootBuffer: Math.round(33 * _overshootMul)

    // --- Helper Functions ---

    function updateAutoTheme() {
        if (manualTheme)
            return;
        currentTheme = Qt.colorEqual(currentColor, lightColors.background) ? "light" : "dark";
    }

    function toggleTheme() {
        manualTheme = true;
        currentTheme = currentTheme === "dark" ? "light" : "dark";
        MatusLogger.log("Theme", "Switched to " + currentTheme);
    }

    function withAlpha(baseColor, alpha) {
        return Qt.rgba(baseColor.r, baseColor.g, baseColor.b, alpha)
    }

    Component.onCompleted: updateAutoTheme()
    onCurrentColorChanged: {
        manualTheme = false;
        updateAutoTheme();
    }

    FileView {
        id: colorFile

        path: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation) + "/matugen/quickshell.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
    }
}
