#!/bin/bash

# Get current workspace info
WORKSPACE_INFO=$(hyprctl activewindow | grep "workspace:")
WORKSPACE_NUM=$(echo "$WORKSPACE_INFO" | awk '{print $2}')
WORKSPACE_NAME=$(echo "$WORKSPACE_INFO" | sed 's/.*(\(.*\)).*/\1/')

# Check if current window is in special workspace (negative workspace number or special name)
if [[ "$WORKSPACE_NUM" -lt 0 ]] || [[ "$WORKSPACE_NAME" == "special:special" ]]; then
    # Restore window - move back to previous workspace
    hyprctl dispatch movetoworkspace +0
else
    # Minimize window - move to special workspace
    hyprctl dispatch movetoworkspace special:special
fi
