pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell.Io

Item {
    id: root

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

    readonly property string fontFamily: "Google Sans"
    readonly property string fontFamilyMono: "JetBrainsMono Nerd Font"
    readonly property string fontFamilyIcon: "Material Symbols Rounded"

    readonly property int fontSizeSm: 12
    readonly property int fontSize: 14
    readonly property int fontSizeLg: 16

    readonly property int spacingSm: 4
    readonly property int spacing: 8
    readonly property int spacingMd: 12

    readonly property int radiusSm: 6
    readonly property int radius: 12
    readonly property int radiusLg: 20
    readonly property int radiusPill: 999

    readonly property int animDurationShort: Math.max(1, Math.round(150 * MatusConfig.animSpeedScale / 100))
    readonly property int animDurationMedium: Math.max(1, Math.round(250 * MatusConfig.animSpeedScale / 100))
    readonly property int animDurationLong: Math.max(1, Math.round(350 * MatusConfig.animSpeedScale / 100))

    readonly property var animEasingStandard: [0.2, 0, 0, 1, 1, 1]
    readonly property var animEasingEmphasizedDecel: [0.05, 0.7, 0.1, 1, 1, 1]
    readonly property var animEasingEmphasizedAccel: [0.3, 0, 0.8, 0.15, 1, 1]

    readonly property var animEasingExpressiveDefaultSpatial: [0.38, 1.21, 0.22, 1, 1, 1]
    readonly property var animEasingExpressiveFastSpatial: [0.42, 1.67, 0.21, 0.9, 1, 1]

    readonly property int animDurationPanel: Math.max(1, Math.round((MatusConfig.animOvershootEnabled ? 180 : 130) * MatusConfig.animSpeedScale / 100))
    readonly property int animDurationDetail: Math.max(1, Math.round((MatusConfig.animOvershootEnabled ? 165 : 130) * MatusConfig.animSpeedScale / 100))
    readonly property var panelOpenEasing: MatusConfig.animOvershootEnabled ? animEasingExpressiveDefaultSpatial : animEasingEmphasizedDecel
    readonly property var panelCloseEasing: MatusConfig.animOvershootEnabled ? animEasingExpressiveFastSpatial : animEasingEmphasizedAccel

    readonly property real _overshootMul: MatusConfig.animOvershootStrength / 100
    readonly property real panelOvershootScale: 0.88 * _overshootMul
    readonly property real panelOvershootOffset: 44 * _overshootMul
    readonly property int panelOvershootBuffer: Math.round(33 * _overshootMul)

    readonly property int barHeight: 35
    readonly property int barPadding: 8
    readonly property int barMargin: 10
    readonly property int barMarginSide: 20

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
