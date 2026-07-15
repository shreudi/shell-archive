#!/bin/bash
# Toggle gamemode: writes/empties gamemode.lua which the entry point merges
# into variables before core modules load. Values override visual + perf vars.
TOGGLE_FILE="$HOME/.config/hypr/state/gamemode.lua"

if [ ! -s "$TOGGLE_FILE" ]; then
    notify-send -a "Gamemode" -i input-gaming-symbolic "Gamemode ON" "Blur, shadows, animations disabled\nTearing enabled"

    hyprctl keyword cursor:no_hardware_cursors true

    cat <<'EOF' >"$TOGGLE_FILE"
return {
    opacitySingleMode   = 1,
    singleWindowOpacity = 1.0,
    blurEnabled         = false,
    shadowEnabled       = false,
    animationsEnabled   = false,
    allowTearing        = true,
    directScanout       = false,
    cursorNoHwCursors   = true,
    windowRounding      = 0,
    workspaceGaps       = 0,
    windowGapsIn        = 0,
    windowGapsOut       = 10,
    singleWindowGapsOut = 10,
}
EOF

    hyprctl dispatch "hl.dsp.global('matushell:toggleDnd')" 2>/dev/null || true
    hyprctl dispatch "hl.dsp.global('matushell:toggleVisualizer')" 2>/dev/null || true
    hyprctl reload
    hyprshade off
    pkill wayvibes
else
    notify-send -a "Gamemode" -i input-gaming-symbolic "Gamemode OFF" "Restoring visual effects"

    hyprctl keyword cursor:no_hardware_cursors false
    truncate -s 0 "$TOGGLE_FILE"
    hyprshade on sharpen
    hyprctl dispatch "hl.dsp.global('matushell:toggleDnd')" 2>/dev/null || true
    hyprctl dispatch "hl.dsp.global('matushell:toggleVisualizer')" 2>/dev/null || true
    "$HOME/.config/hypr/scripts/wayvibes.sh"
    hyprctl reload
fi
