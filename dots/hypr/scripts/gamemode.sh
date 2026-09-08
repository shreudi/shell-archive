#!/bin/bash
# Toggle gamemode: writes/empties gamemode.lua which the entry point merges
# into variables before core modules load. Values override visual + perf vars.
TOGGLE_FILE="$HOME/.config/hypr/state/gamemode.lua"

# Matushell Cava + DnD states are controlled via Quickshell IPC (qs -c matushell ipc call).
# The sidecar file remembers the user's pre-gamemode state so it can be restored
# on exit — survives shell restarts, unlike an in-memory stash.
SETTINGS_FILE="$HOME/.config/Matushell/settings.json"
PREV_FILE="$HOME/.config/hypr/state/gamemode.prev"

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

    # Force Cava (and all visualizers) off + DnD on for the duration of gamemode.
    # Stash the user's current values first so the disable branch can restore them.
    if [ ! -f "$PREV_FILE" ]; then
        cava=$(qs -c matushell ipc call cava isEnabled 2>/dev/null)
        dnd=$(qs -c matushell ipc call dnd isEnabled 2>/dev/null)
        echo "cava=${cava:-true}" >"$PREV_FILE"
        echo "dnd=${dnd:-false}" >>"$PREV_FILE"
    fi

    # Disable Cava + Enable DnD via Quickshell IPC
    qs -c matushell ipc call cava disable >/dev/null 2>&1
    qs -c matushell ipc call dnd enable >/dev/null 2>&1

    hyprctl reload
    hyprshade off
    pkill wayvibes
else
    hyprctl keyword cursor:no_hardware_cursors false
    truncate -s 0 "$TOGGLE_FILE"
    hyprshade on sharpen

    # Restore the pre-gamemode Cava + DnD state from the sidecar via Quickshell IPC.
    if [ -f "$PREV_FILE" ]; then
        # shellcheck disable=SC1090
        . "$PREV_FILE"
        qs -c matushell ipc call cava setEnabled "${cava:-true}" >/dev/null 2>&1
        qs -c matushell ipc call dnd setEnabled "${dnd:-false}" >/dev/null 2>&1
        rm -f "$PREV_FILE"
    fi

    "$HOME/.config/hypr/scripts/wayvibes.sh"
    hyprctl reload

    notify-send -a "Gamemode" -i input-gaming-symbolic "Gamemode OFF" "Restoring visual effects"
fi
