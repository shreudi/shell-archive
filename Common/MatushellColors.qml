pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool useAutoTheme: true
    property string currentTheme: "dark"

    FileView {
        id: configFile
        path: Qt.resolvedUrl("../matushell.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
    }

    readonly property var config: JSON.parse(configFile.text())

    readonly property var darkColors: config.colors.dark
    readonly property var lightColors: config.colors.light
    readonly property var base16: config.base16

    readonly property color baseColor: config.base

    readonly property var colors: currentTheme === "dark" ? darkColors : lightColors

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
    readonly property color onBackground: colors.on_background

    readonly property color success: "#B8E6C4"
    readonly property color warning: "#FFD8B8"

    Component.onCompleted: updateAutoTheme()

    onUseAutoThemeChanged: updateAutoTheme()

    onBaseColorChanged: updateAutoTheme()

    function updateAutoTheme() {
        if (!useAutoTheme) return
        const baseStr = Qt.colorEqual(baseColor, darkColors.background)
        const baseLight = Qt.colorEqual(baseColor, lightColors.background)
        currentTheme = baseLight ? "light" : "dark"
    }

    function toggleTheme() {
        currentTheme = currentTheme === "dark" ? "light" : "dark"
    }
}