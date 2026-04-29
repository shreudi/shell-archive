#!/bin/bash
# Check if current window is floating
IS_FLOATING=$(hyprctl activewindow -j | jq -r '.floating')

if [ "$IS_FLOATING" = "true" ]; then
  # It's floating? Tile it.
  hyprctl dispatch togglefloating 0
else
  # It's tiled? Float it, resize, and center.
  hyprctl dispatch togglefloating 1
  hyprctl dispatch resizeactive exact 900 600
  hyprctl dispatch centerwindow 1
fi
