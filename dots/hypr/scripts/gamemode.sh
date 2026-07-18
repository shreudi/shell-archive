#!/bin/bash
# Toggle gamemode: writes/empties gamemode.lua which the entry point merges
# into variables before core modules load. Values override visual + perf vars.
TOGGLE_FILE="$HOME/.config/hypr/state/gamemode.lua"

# Matushell settings.json is auto-reloaded by MatusConfig (FileView watchChanges)
# so direct JSON writes take effect in the shell without IPC. The sidecar file
# remembers the user's pre-gamemode visualizer + DnD state so it can be restored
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

    # Force visualizer off + DnD on for the duration of gamemode. Stash the
    # user's current values first so the disable branch can restore them.
    # Guard against double-enable: only stash when no sidecar exists yet,
    # otherwise we'd capture the already-modified values.
    if command -v jq >/dev/null 2>&1 && [ -f "$SETTINGS_FILE" ]; then
        if [ ! -f "$PREV_FILE" ]; then
            jq -c '{visualizerEnabled: .visualizerEnabled, dndEnabled: .dndEnabled}' \
                "$SETTINGS_FILE" >"$PREV_FILE"
        fi
        tmp=$(mktemp)
        jq '.visualizerEnabled = false | .dndEnabled = true' \
            "$SETTINGS_FILE" >"$tmp" && mv "$tmp" "$SETTINGS_FILE"
    fi

    hyprctl reload
    hyprshade off
    pkill wayvibes
else
    notify-send -a "Gamemode" -i input-gaming-symbolic "Gamemode OFF" "Restoring visual effects"

    hyprctl keyword cursor:no_hardware_cursors false
    truncate -s 0 "$TOGGLE_FILE"
    hyprshade on sharpen

    # Restore the pre-gamemode visualizer + DnD state from the sidecar. If the
    # sidecar is missing (disabled without prior enable, or already restored),
    # leave the current values alone.
    if [ -f "$PREV_FILE" ] && command -v jq >/dev/null 2>&1 && [ -f "$SETTINGS_FILE" ]; then
        vis=$(jq -r '.visualizerEnabled // false' "$PREV_FILE")
        dnd=$(jq -r '.dndEnabled // false' "$PREV_FILE")
        tmp=$(mktemp)
        jq --argjson v "$vis" --argjson d "$dnd" \
            '.visualizerEnabled = $v | .dndEnabled = $d' \
            "$SETTINGS_FILE" >"$tmp" && mv "$tmp" "$SETTINGS_FILE"
        rm "$PREV_FILE"
    fi

    "$HOME/.config/hypr/scripts/wayvibes.sh"
    hyprctl reload
fi
