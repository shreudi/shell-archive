pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

// Background clipboard service: watches for image clipboard changes from
// external applications (browser, discord, image editors) and dispatches a
// notification toast with the copied image preview. Suppresses notifications
// if ScreenSnip recently captured to avoid duplicate toasts.
Item {
    id: root

    // --- Public API ---
    readonly property bool active: watcherProc.running

    Component.onCompleted: {
        MatusLogger.log("Clip", "Clipboard image watcher started");
    }

    // Retries watcher process on unexpected exit
    Timer {
        id: retryTimer

        interval: 2000
        onTriggered: {
            if (!watcherProc.running)
                watcherProc.running = true;
        }
    }

    // Long-lived watcher process piping wl-paste image updates to notify-send
    Process {
        id: watcherProc

        running: true
        command: ["bash", "-c", "mkdir -p /tmp/matushell/clipboard-notif && " + "rm -f /tmp/matushell/clipboard-notif/.last_hash && " + "if wl-paste -l 2>/dev/null | grep -qi '^image/'; then " + "  wl-paste --type image 2>/dev/null | md5sum | cut -d' ' -f1 > /tmp/matushell/clipboard-notif/.last_hash; " + "fi; " + "wl-paste --type image --watch bash -c '" + "LOCK_FILE=\"/tmp/matushell-snip/.suppress_clipboard_notif\"; " + "if [ -f \"$LOCK_FILE\" ]; then " + "  AGE=$(( $(date +%s) - $(stat -c %Y \"$LOCK_FILE\" 2>/dev/null || echo 0) )); " + "  if [ \"$AGE\" -lt 3 ]; then exit 0; fi; " + "fi; " + "OUT=\"/tmp/matushell/clipboard-notif/clip_$(date +%s%N).png\"; " + "cat > \"$OUT\"; " + "if [ -s \"$OUT\" ]; then " + "  HASH=$(md5sum \"$OUT\" | cut -d\" \" -f1); " + "  LAST_HASH=$(cat /tmp/matushell/clipboard-notif/.last_hash 2>/dev/null || echo \"\"); " + "  if [ -n \"$HASH\" ] && [ \"$HASH\" = \"$LAST_HASH\" ]; then " + "    rm -f \"$OUT\"; " + "    exit 0; " + "  fi; " + "  echo \"$HASH\" > /tmp/matushell/clipboard-notif/.last_hash; " + "  notify-send -a \"Clipboard\" -i \"file://$OUT\" -h \"string:image-path:file://$OUT\" -t 4000 \"Image copied\" \"Image copied to clipboard\"; " + "  (cd /tmp/matushell/clipboard-notif && ls -t clip_*.png 2>/dev/null | tail -n +11 | xargs -r rm -f) & " + "else " + "  rm -f \"$OUT\"; " + "fi'"]

        onExited: function (code) {
            MatusLogger.warn("Clip", "Clipboard watcher exited with code " + code + ", restarting...");
            retryTimer.restart();
        }
    }
}
