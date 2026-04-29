#!/bin/bash
TOGGLE_FILE="$HOME/.config/hypr/scripts/gamemode.conf"

if [ ! -s "$TOGGLE_FILE" ]; then
  notify-send -a "Gamemode" -i applications-games "Gamemode ON" "Blur, shadows, animations disabled\nTearing enabled"

  cat <<EOF >"$TOGGLE_FILE"
\$windowOpacity = 1.0
\$blurEnabled = false
\$shadowEnabled = false
\$animationsEnabled = false
\$allowTearing = true
\$windowRounding = 0
EOF

  hyprctl reload
else
  # Icon requires papirus icons
  notify-send -a "Gamemode" -i applications-games "Gamemode OFF" "Restoring visual effects"

  truncate -s 0 "$TOGGLE_FILE"
  hyprctl reload
fi
