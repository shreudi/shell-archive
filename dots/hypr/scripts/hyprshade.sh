#!/usr/bin/env bash
# Ensure hyprshade is installed
# Requires vibranceplus.glsl to be in ~/.config/caelestia/shaders/vibranceplus.glsl

# Ensure local bin is included in the path just in case
export PATH="$HOME/.local/bin:/usr/bin:/usr/local/bin:$PATH"

# Log file
LOG_FILE="$HOME/.cache/hyprshade-startup.log"
echo "--- Run at $(date) ---" >"$LOG_FILE"

# Wait for the Hyprland socket to exist
while [ -z "$HYPRLAND_INSTANCE_SIGNATURE" ]; do
  sleep 0.5
done

# Give the renderer a split second to breathe
sleep 1

# Automatically find the correct hyprshade path
HYPR_BIN=$(command -v hyprshade)

if [ -n "$HYPR_BIN" ]; then
  echo "Found hyprshade at: $HYPR_BIN" >>"$LOG_FILE"
  if "$HYPR_BIN" on "$HOME/.config/hypr/shaders/vibranceplus.glsl" >>"$LOG_FILE" 2>&1; then
    echo "SUCCESS: hyprshade applied." >>"$LOG_FILE"
  else
    echo "ERROR: Found binary but could not apply shader. Is 'vibranceplus' installed?" >>"$LOG_FILE"
  fi
else
  echo "ERROR: hyprshade not found in /usr/bin or ~/.local/bin" >>"$LOG_FILE"
fi
