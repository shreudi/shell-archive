pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core

// User profile state and picker.
// Exposes faceUrl (cache-bust timestamped) for consumers to bind Image.source to.
// pickImage() spawns yad; on success the chosen file is copied to ~/.face and
// the timestamp is bumped, forcing every bound Image to reload.
Item {
    id: root

    // --- Public API ---

    // file:// URL with cache-bust query. Bind Image.source to this; reloads
    // automatically whenever _bustTs changes after a successful pick.
    readonly property url faceUrl: "file://" + _home + "/.face?t=" + _bustTs

    // --- Internal state ---

    property string _home: "/home/" + (Quickshell.env("USER") || "user")
    property int _bustTs: Date.now()
    property var _overlayRef: null

    // --- Public methods ---

    // Spawn yad file picker. On success, copies the chosen image to ~/.face.
    // Optional overlay (e.g. Hub modal) is closed on yad start and reopened on
    // exit so the picker isn't obscured — matches WallpaperPicker.qml pattern.
    function pickImage(overlay) {
        _overlayRef = overlay || null;
        MatusLogger.log("Pro", "Opening yad picker");
        yadProc.exec(["yad", "--file", "--add-preview", "--large-preview", "--title=Pick profile picture", "--width=900", "--height=600", "--button=Select:0", "--button=Cancel:1"]);
    }

    // --- Internal methods ---

    function _applyPick(pickedPath) {
        if (pickedPath.length === 0)
            return;
        MatusLogger.log("Pro", "Applying pick: " + pickedPath);
        cpProc.exec(["cp", pickedPath, _home + "/.face"]);
    }

    // --- Child objects ---

    // yad picker process
    Process {
        id: yadProc

        stdout: StdioCollector {
            onStreamFinished: {
                var path = text.trim();
                if (path.length > 0)
                    root._applyPick(path);
            }
        }
        onStarted: if (root._overlayRef)
            root._overlayRef.close()
        onExited: function (exitCode) {
            if (exitCode !== 0)
                MatusLogger.log("Pro", "Picker cancelled (exit " + exitCode + ")");
            if (root._overlayRef)
                root._overlayRef.open();
            root._overlayRef = null;
        }
    }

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
