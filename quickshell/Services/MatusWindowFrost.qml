pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services

// Single owner of window frost: path selection, the active gate, dim/ramp
// math, and the compositor layerrule/namespace. Both adapters (in-shell
// WindowBlur capture, compositor WalldScrim) consume this interface.
Item {
    id: root

    readonly property string frostNamespace: "matushell:frost"
    readonly property bool usesCompositorFrost: MatusWallpaperService.walldRendering
    readonly property bool usesShellFrost: !usesCompositorFrost

    function shellFrostActive(monitor) {
        return _frostActive(monitor, false)
    }

    function compositorFrostActive(monitor) {
        return _frostActive(monitor, true)
    }

    function _frostActive(monitor, compositor) {
        if (!MatusConfig.configLoaded || MatusWallpaperService.walldRendering !== compositor)
            return false
        return MatusConfig.wallpaper.windowBlur.enabled && MatusHyprlandState.monitorHasWindows(monitor) && !MatusHyprlandState.isMonitorFullscreen(monitor) && !MatusLockService.locked
    }

    // Compositor scrim ramp: the top crosses the discard threshold before the
    // bottom so the frost sweeps down over the fade instead of popping.
    function frostTopAlpha() {
        return 0.02 + 0.58 * MatusConfig.wallpaper.windowBlur.dimStrength / 100.0
    }

    function frostBottomAlpha() {
        return 0.016 + 0.464 * MatusConfig.wallpaper.windowBlur.dimStrength / 100.0
    }

    function frostIgnoreAlpha() {
        return 0.95 * frostBottomAlpha()
    }

    function shellDimAlpha() {
        return 0.6 * MatusConfig.wallpaper.windowBlur.dimStrength / 100.0
    }

    // Complete frost layerrule, emitted by MatusConfig.updateHyprlandLayerRules().
    // Own blur flag tied to the feature toggle so chrome transparency edges
    // (baseTransparency 0/1, OLED) never degrade the frost to dim-only.
    function hyprlandLayerRuleLua() {
        return "hl.layer_rule({ name = 'matushell-frost-rules', match = { namespace = '^" + frostNamespace + "$' }, blur = " + (MatusConfig.wallpaper.windowBlur.enabled ? "true" : "false") + ", ignore_alpha = " + frostIgnoreAlpha() + ", no_anim = false, animation = 'fade' }); "
    }
}
