#!/usr/bin/env bash
# Used by: Services/MatusClipboardService.qml (Process watcherProc)
#
# Clipboard image watcher: watches for image clipboard changes and dispatches
# a notification toast with the copied image preview. Suppresses notifications
# if ScreenSnip recently captured to avoid duplicate toasts, and deduplicates
# the initial clipboard image on shell boot/restart so pre-existing clipboard
# contents do not trigger false notifications.

set -euo pipefail

CLIP_DIR="/tmp/matushell/clipboard-notif"
LAST_HASH_FILE="$CLIP_DIR/.last_hash"
LOCK_FILE="/tmp/matushell-snip/.suppress_clipboard_notif"

mkdir -p "$CLIP_DIR"
rm -f "$LAST_HASH_FILE"

# Seed initial hash if clipboard already holds an image at startup
if wl-paste -l 2>/dev/null | grep -qi '^image/'; then
    wl-paste --type image 2>/dev/null | md5sum | cut -d' ' -f1 > "$LAST_HASH_FILE" || true
fi

# Watch for clipboard image updates
exec wl-paste --type image --watch bash -c '
    CLIP_DIR="/tmp/matushell/clipboard-notif"
    LAST_HASH_FILE="$CLIP_DIR/.last_hash"
    LOCK_FILE="/tmp/matushell-snip/.suppress_clipboard_notif"

    if [ -f "$LOCK_FILE" ]; then
        AGE=$(( $(date +%s) - $(stat -c %Y "$LOCK_FILE" 2>/dev/null || echo 0) ))
        if [ "$AGE" -lt 3 ]; then
            exit 0
        fi
    fi

    OUT="$CLIP_DIR/clip_$(date +%s%N).png"
    cat > "$OUT"

    if [ -s "$OUT" ]; then
        HASH=$(md5sum "$OUT" | cut -d" " -f1)
        LAST_HASH=$(cat "$LAST_HASH_FILE" 2>/dev/null || echo "")

        if [ -n "$HASH" ] && [ "$HASH" = "$LAST_HASH" ]; then
            rm -f "$OUT"
            exit 0
        fi

        echo "$HASH" > "$LAST_HASH_FILE"
        notify-send -a "Clipboard" -i "file://$OUT" -h "string:image-path:file://$OUT" -t 4000 "Image copied" "Image copied to clipboard"
        (cd "$CLIP_DIR" && ls -t clip_*.png 2>/dev/null | tail -n +11 | xargs -r rm -f) &
    else
        rm -f "$OUT"
    fi
'
