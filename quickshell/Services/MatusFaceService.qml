pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Services

// User profile state and picker.
// Exposes faceUrl for consumers to bind Image.source to.
// pickImage() delegates to MatusYadService; on success the chosen file is copied
// to ~/.face and the source is cycled through empty so every bound Image re-reads.
Item {
    id: root

    // --- Public API ---

    // file:// URL bound to Image.source. A local file has no query-string
    // cache-bust, so on a successful pick faceFile is flipped through "" — that
    // empties the source (Image unloads), then the callLater restores it, forcing
    // Qt to re-read the new bytes. faceUrl guards the empty case so the source
    // becomes "" (Image.Null) instead of a directory URL (Image.Error).
    // Defaults to ~/.face (also what pickImage() writes to); falls back to
    // ~/.face.icon if ~/.face doesn't exist — handled by faceFallbackProbe below.
    readonly property url faceUrl: faceFile !== "" ? ("file://" + home + "/" + faceFile) : ""

    // --- Internal state ---

    readonly property string home: Quickshell.env("HOME") || ("/home/" + (Quickshell.env("USER") || "user"))
    // ".face" by default and after every successful pick; flipped to ".face.icon"
    // only by faceFallbackProbe when ~/.face is absent, and to "" transiently by
    // cpProc to force bound Images to reload after a pick.
    property string faceFile: ".face"

    // --- Public methods ---

    // Open the yad profile-picture picker via MatusYadService.
    function pickImage() {
        MatusYadService.pick({
            "title": "Pick profile picture",
            "preview": true
        }, function (path) {
            root.applyPick(path);
        });
    }

    // --- Internal methods ---

    function applyPick(pickedPath) {
        if (pickedPath.length === 0)
            return;
        MatusLogger.log("Pro", "Applying pick: " + pickedPath);
        cpProc.exec(["cp", pickedPath, home + "/.face"]);
    }

    // --- Child objects ---

    // File copy process. Flips faceFile through "" on success → faceUrl empties
    // then restores → every bound Image re-reads the new bytes.
    Process {
        id: cpProc

        onExited: function (exitCode) {
            if (exitCode === 0) {
                faceFile = "";
                Qt.callLater(() => {
                    faceFile = ".face";
                });
                MatusLogger.log("Pro", "Profile picture updated");
            } else {
                MatusLogger.error("Pro", "cp failed (exit " + exitCode + ")");
            }
        }
    }

    // One-shot probe: if ~/.face is absent, fall back to ~/.face.icon
    // (AccountsService/SDDM/GDM convention). Fire-once — no watchChanges.
    // A successful pick later writes ~/.face and resets faceFile, so the
    // fallback only applies until the user chooses their own picture.
    FileView {
        id: faceFallbackProbe

        path: root.home + "/.face"
        printErrors: false
        onLoadFailed: {
            root.faceFile = ".face.icon";
            MatusLogger.log("Pro", "No ~/.face, falling back to ~/.face.icon");
        }
        onLoaded: MatusLogger.log("Pro", "Using ~/.face")
    }
}
