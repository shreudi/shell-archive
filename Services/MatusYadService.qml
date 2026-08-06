pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core

// Centralized yad (Yet Another Dialog) picker frontend.
// All yad spawns go through pick() so flags, styling, and the CWD are consistent.
// workingDirectory is forced to $HOME — yad would otherwise inherit the shell's
// CWD (~/.config/quickshell/Matushell) and open there.
Item {
    id: root

    // --- Internal state ---

    readonly property string home: Quickshell.env("HOME") || ("/home/" + (Quickshell.env("USER") || "user"))
    // Universal default size for a centered floating file dialog — wide enough
    // for sidebar + file list and the preview pane, compact enough to read as
    // floating. Callers may override per-pick but should not without reason.
    readonly property int defaultWidth: 840
    readonly property int defaultHeight: 560
    property var overlayRef: null
    property var callback: null

    // ponytail: no concurrent pick support — a second pick() overwrites the
    // pending callback/overlayRef. Impossible in practice given the modal
    // overlay-close/reopen flow, but single-flight by design.

    // --- Public methods ---

    // Open a yad file/folder picker. Calls `callback(selectedPath)` only on
    // success (non-empty stdout). When `overlay` is passed, it is closed on
    // pick start and reopened on exit so the picker isn't obscured.
    // options: { title, directory?, preview?, startDir?, width?, height?, overlay? }
    function pick(options, callbackFn) {
        root.overlayRef = options.overlay || null;
        root.callback = callbackFn || null;

        var args = ["yad", "--file", "--center", "--on-top"];
        args.push("--title=" + (options.title || "Select"));
        args.push("--filename=" + (options.startDir || root.home) + "/");
        args.push("--width=" + (options.width !== undefined ? options.width : root.defaultWidth));
        args.push("--height=" + (options.height !== undefined ? options.height : root.defaultHeight));
        args.push("--button=Select:0", "--button=Cancel:1");
        if (options.fileFilter !== undefined)
            args.push("--file-filter=" + options.fileFilter);
        if (options.directory === true)
            args.push("--directory");
        if (options.preview === true)
            args.push("--add-preview", "--large-preview");

        MatusLogger.log("Yad", "Opening picker: " + options.title);
        proc.exec(args);
    }

    // --- Child objects ---

    Process {
        id: proc

        workingDirectory: root.home
        stdout: StdioCollector {
            onStreamFinished: {
                var path = text.trim();
                if (path.length > 0 && root.callback)
                    root.callback(path);
            }
        }
        onStarted: if (root.overlayRef)
            root.overlayRef.close()
        onExited: function (exitCode) {
            if (exitCode !== 0)
                MatusLogger.log("Yad", "Picker cancelled (exit " + exitCode + ")");
            if (root.overlayRef)
                root.overlayRef.open();
            root.overlayRef = null;
            root.callback = null;
        }
    }
}
