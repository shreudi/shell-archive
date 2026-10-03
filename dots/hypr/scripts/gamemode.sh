#!/bin/bash
# Toggle Game Mode via Matushell IPC
qs -p "$HOME/.config/quickshell/matushell/quickshell/shell.qml" ipc call gamemode toggle
