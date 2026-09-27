pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core

// Sound effect service: maps semantic event names to system/custom sound files
// and executes playback via pw-play with volume scaling.
Item {
    id: root

    // --- Functions ---
    function resolveSoundPath(nameOrPath) {
        if (!nameOrPath)
            return "";

        if (nameOrPath.startsWith("/") || nameOrPath.startsWith("file://"))
            return nameOrPath.replace(/^file:\/\//, "");

        const soundMap = {
            "complete": "/usr/share/sounds/freedesktop/stereo/complete.oga",
            "alarm": "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga",
            "alarm-clock-elapsed": "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga",
            "camera-shutter": "/usr/share/sounds/freedesktop/stereo/camera-shutter.oga",
            "screen-capture": "/usr/share/sounds/freedesktop/stereo/camera-shutter.oga",
            "screenshot": "/usr/share/sounds/freedesktop/stereo/camera-shutter.oga",
            "color-picker": "/usr/share/sounds/freedesktop/stereo/dialog-information.oga",
            "pick-color": "/usr/share/sounds/freedesktop/stereo/dialog-information.oga",
            "recording-start": "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga",
            "record-start": "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga",
            "recording-stop": "/usr/share/sounds/freedesktop/stereo/message.oga",
            "record-stop": "/usr/share/sounds/freedesktop/stereo/message.oga",
            "dialog-warning": "/usr/share/sounds/freedesktop/stereo/dialog-warning.oga",
            "warning": "/usr/share/sounds/freedesktop/stereo/dialog-warning.oga",
            "alert": "/usr/share/sounds/freedesktop/stereo/dialog-warning.oga",
            "dialog-error": "/usr/share/sounds/freedesktop/stereo/dialog-error.oga",
            "error": "/usr/share/sounds/freedesktop/stereo/dialog-error.oga",
            "dialog-information": "/usr/share/sounds/freedesktop/stereo/dialog-information.oga",
            "info": "/usr/share/sounds/freedesktop/stereo/dialog-information.oga",
            "message": "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga",
            "message-new-instant": "/usr/share/sounds/freedesktop/stereo/message-new-instant.oga",
            "bell": "/usr/share/sounds/freedesktop/stereo/bell.oga",
            "trash-empty": "/usr/share/sounds/freedesktop/stereo/trash-empty.oga",
            "device-added": "/usr/share/sounds/freedesktop/stereo/device-added.oga",
            "device-removed": "/usr/share/sounds/freedesktop/stereo/device-removed.oga",
            "power-plug": "/usr/share/sounds/freedesktop/stereo/power-plug.oga",
            "power-unplug": "/usr/share/sounds/freedesktop/stereo/power-unplug.oga"
        };

        return soundMap[nameOrPath] || ("/usr/share/sounds/freedesktop/stereo/" + nameOrPath + ".oga");
    }

    function play(nameOrPath) {
        if (!MatusConfig.services.sound.enabled || MatusConfig.services.sound.volume <= 0)
            return;

        const path = resolveSoundPath(nameOrPath);
        if (!path)
            return;

        const vol = Math.max(0.01, Math.min(1.0, MatusConfig.services.sound.volume / 100.0)).toFixed(2);
        Quickshell.execDetached(["pw-play", "--volume", vol, "--media-role=event", path]);
    }

    // One-time pw-play presence probe at service instantiation: old MatusAlerts
    // had a paplay fallback; without pw-play every sound would silently no-op.
    Process {
        command: ["sh", "-c", "command -v pw-play"]
        onExited: function (exitCode, exitStatus) {
            if (exitCode !== 0)
                MatusLogger.warn("Snd", "pw-play not found — sound effects will not play");
        }
        Component.onCompleted: running = true
    }
}
