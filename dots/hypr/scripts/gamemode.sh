#!/bin/bash
TOGGLE_FILE="$HOME/.config/hypr/scripts/gamemode.conf"

if [ ! -s "$TOGGLE_FILE" ]; then
  notify-send -a "Gamemode" -i input-gaming-symbolic "Gamemode ON" "Blur, shadows, animations disabled\nTearing enabled"

  # FORCE SOFTWARE CURSORS IMMEDIATELY VIA LIVE IPC (fixes missing cursor with directScanout)
  hyprctl keyword cursor:no_hardware_cursors true

  cat <<EOF >"$TOGGLE_FILE"
\$opacitySingleMode = 1
\$singleWindowOpacity = 1.0
\$blurEnabled = false
\$shadowEnabled = false
\$animationsEnabled = false
\$allowTearing = true
\$directScanout = false
\$cursorNoHwCursors = true
\$windowRounding = 0
\$workspaceGaps = 0
\$windowGapsIn = 0
\$windowGapsOut = 10
\$singleWindowGapsOut = 10
\$input:accelProfile = flat
EOF
  nvibrant 0 0 0 0 0 0 0 650 0
  dms ipc call notifications toggleDoNotDisturb
  hyprctl reload
  hyprshade off
  pkill wayvibes
else
  # Icon requires papirus icons
  notify-send -a "Gamemode" -i input-gaming-symbolic "Gamemode OFF" "Restoring visual effects"

  hyprctl keyword cursor:no_hardware_cursors false
  truncate -s 0 "$TOGGLE_FILE"
  nvibrant 0 0 0 0 0 0 0 0 0
  hyprshade on vibranceplus
  dms ipc call notifications toggleDoNotDisturb
  "$HOME/.config/hypr/scripts/wayvibes.sh"
  hyprctl reload
fi
