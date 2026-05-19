#!/bin/bash
# Check if current window is floating
IS_FLOATING=$(hyprctl activewindow -j | jq -r '.floating')

if [ "$IS_FLOATING" = "true" ]; then
  # It's floating? Tile it.
  hyprctl dispatch togglefloating
else
  # It's tiled? Float it, resize, and center.
  hyprctl dispatch togglefloating
  hyprctl dispatch resizeactive exact 900 600
  hyprctl dispatch centerwindow 1
fi
