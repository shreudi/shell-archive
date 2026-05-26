#!/bin/bash
TOGGLE_FILE="$HOME/.config/hypr/scripts/gamemode.conf"

if [ ! -s "$TOGGLE_FILE" ]; then
  notify-send -a "Gamemode" -i input-gaming-symbolic "Gamemode ON" "Blur, shadows, animations disabled\nTearing enabled"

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
  nvibrant 0 0 0 0 0 0 0 800 0
  dms ipc call notifications toggleDoNotDisturb
  hyprctl reload
  hyprshade off
  pkill wayvibes
  #sudo sysctl -w kernel.split_lock_mitigate=0 # need sudoers - YOUR_USERNAME ALL=(ALL) NOPASSWD: /usr/bin/sysctl -w kernel.split_lock_mitigate=*
else
  # Icon requires papirus icons
  notify-send -a "Gamemode" -i input-gaming-symbolic "Gamemode OFF" "Restoring visual effects"

  #sudo sysctl -w kernel.split_lock_mitigate=1
  truncate -s 0 "$TOGGLE_FILE"
  nvibrant 0 0 0 0 0 0 0 0 0
  hyprshade on vibranceplus
  dms ipc call notifications toggleDoNotDisturb
  "$HOME/.config/hypr/scripts/wayvibes.sh"
  hyprctl reload
fi
