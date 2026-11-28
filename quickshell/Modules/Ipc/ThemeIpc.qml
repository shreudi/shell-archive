pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core
import qs.Services

// IPC handler for Theme and Matugen Scheme management (target: "theme").
// Controls theme mode (dark/light/smart), scheme type, and recoloring.
IpcHandler {
    id: root

    function getMode(): string {
        return Theming.currentTheme
    }

    function setMode(mode: string): string {
        var clean = mode.toLowerCase().trim()
        if (clean !== "dark" && clean !== "light" && clean !== "smart")
            return "error: invalid mode '" + mode + "'. Expected 'dark', 'light', or 'smart'"
        var blocked = Theming.setThemeMode(clean)
        if (blocked.length > 0)
            return "error: " + blocked
        MatusLogger.log("Ipc", "Theme mode set to " + clean + " via IPC")
        return Theming.currentTheme
    }

    function toggle(): string {
        var blocked = Theming.toggleTheme()
        if (blocked.length > 0)
            return "error: " + blocked
        MatusLogger.log("Ipc", "Theme toggled to " + Theming.currentTheme + " via IPC")
        return Theming.currentTheme
    }

    function getSchemeType(): string {
        return MatusConfig.wallpaper.matugenType
    }

    function setSchemeType(type: string): string {
        var clean = type.toLowerCase().trim()
        if (!clean.startsWith("scheme-"))
            clean = "scheme-" + clean

        var validTypes = MatusMatugenService.schemeTypes
        if (validTypes.indexOf(clean) < 0)
            return "error: invalid scheme type '" + type + "'. Valid types: " + validTypes.join(", ")

        MatusConfig.wallpaper.matugenType = clean
        MatusLogger.log("Ipc", "Scheme type set to " + clean + " via IPC")
        Theming.recolorRequested()
        return clean
    }

    function getSchemeTypes(): string {
        return MatusMatugenService.schemeTypes.join("\n")
    }

    function recolor(): string {
        Theming.recolorRequested()
        MatusLogger.log("Ipc", "Recolor requested via IPC")
        return "recoloring"
    }

    function status(): string {
        return "mode=" + Theming.currentTheme + " effectiveMode=" + Theming.effectiveMode + " scheme=" + MatusConfig.wallpaper.matugenType
    }

    target: "theme"
}
