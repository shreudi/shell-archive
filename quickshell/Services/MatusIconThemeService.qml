pragma Singleton

import QtQuick
import Quickshell.Io
import qs.Core

// Monochrome icon-theme resolver for the material dock style.
Item {
    id: root

    // --- Public API ---
    readonly property string themeName: "yet-another-monochrome-icon-set"
    readonly property bool ready: _scanDone

    // Read by resolve() so dependent bindings re-evaluate when the scan lands
    property int revision: 0

    // --- Local State ---
    property bool _scanDone: false
    property var _paths: ({}) // lowercase icon name -> absolute file path

    // Returns a file:// URL for the icon within the theme, or "" if unknown.
    function resolve(name) {
        const rev = root.revision; // binding dependency: map arrives async
        if (!name || !root._scanDone)
            return "";
        const path = root._paths[name.toLowerCase()];
        return path !== undefined ? "file://" + path : "";
    }

    // One-shot boot scan. sort() lists the fixed-size dirs (16/) before
    // scalable/, so always-overwrite favors the scalable variant.
    Process {
        id: scanProcess

        running: true

        command: ["sh", "-c", "find /usr/share/icons/" + root.themeName + " \"$HOME/.local/share/icons/" + root.themeName + "\" -type f -name '*.svg' 2>/dev/null | sort"]
        stdout: SplitParser {
            onRead: data => {
                const path = data.trim();
                if (path === "")
                    return;
                const file = path.slice(path.lastIndexOf("/") + 1);
                root._paths[file.slice(0, file.lastIndexOf(".")).toLowerCase()] = path;
            }
        }
        onExited: {
            root._scanDone = true;
            root.revision++;
            MatusLogger.log("Icons", root.themeName + ": " + Object.keys(root._paths).length + " icons indexed");
        }
    }
}
