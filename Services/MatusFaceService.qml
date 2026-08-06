pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Services

// User profile state and picker.
// Exposes faceUrl (cache-bust timestamped) for consumers to bind Image.source to.
// pickImage() delegates to MatusYadService; on success the chosen file is copied
// to ~/.face and the timestamp is bumped, forcing every bound Image to reload.
Item {
    id: root

    // --- Public API ---

    // file:// URL with cache-bust query. Bind Image.source to this; reloads
    // automatically whenever _bustTs changes after a successful pick.
    readonly property url faceUrl: "file://" + _home + "/.face?t=" + _bustTs

    // --- Internal state ---

    readonly property string _home: Quickshell.env("HOME") || ("/home/" + (Quickshell.env("USER") || "user"))
    property int _bustTs: Date.now()

    // --- Public methods ---

    // Open the yad profile-picture picker via MatusYadService. The optional
    // overlay is closed on pick start and reopened on exit so the picker isn't
    // obscured — handled by MatusYadService.
    function pickImage(overlay) {
        MatusYadService.pick({
            "title": "Pick profile picture",
            "preview": true,
            "overlay": overlay
        }, function (path) {
            root._applyPick(path);
        });
    }

    // --- Internal methods ---

    function _applyPick(pickedPath) {
        if (pickedPath.length === 0)
            return;
        MatusLogger.log("Pro", "Applying pick: " + pickedPath);
        cpProc.exec(["cp", pickedPath, _home + "/.face"]);
    }

    // --- Child objects ---

    // File copy process. Bumps _bustTs on success → faceUrl re-evaluates →
    // every bound Image reloads.
    Process {
        id: cpProc

        onExited: function (exitCode) {
            if (exitCode === 0) {
                _bustTs = Date.now();
                MatusLogger.log("Pro", "Profile picture updated");
            } else {
                MatusLogger.error("Pro", "cp failed (exit " + exitCode + ")");
            }
        }
    }
}
