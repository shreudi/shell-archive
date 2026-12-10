pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core

// Monochrome icon-theme resolver for the material dock style.
Item {
    id: root

    // --- Public API ---
    readonly property string themeName: "yet-another-monochrome-icon-set"
    readonly property bool ready: scanDone

    // Read by resolve() so dependent bindings re-evaluate when the scan lands
    property int revision: 0

    // --- Local State ---
    property bool scanDone: false
    property bool _scanStarted: false
    property var paths: ({}) // lowercase icon name -> absolute file path

    function _ensureScan() {
        if (root._scanStarted || root.scanDone)
            return
        if (MatusConfig.dock.style !== "material")
            return
        root._scanStarted = true
        scanProcess.running = true
    }

    // Returns a file:// URL for the icon within the theme, or "" if unknown.
    function resolve(name) {
        const rev = root.revision
        // binding dependency: map arrives async
        if (!name)
            return ""
        if (!root.scanDone) {
            root._ensureScan()
            return ""
        }

        // Extract clean basename without path or extension
        const base = name.slice(name.lastIndexOf("/") + 1).replace(/\.(png|svg|xpm)$/i, "").toLowerCase()
        let path = root.paths[base]
        if (path !== undefined)
            return "file://" + path

        // Try last segment of reverse-DNS IDs (e.g. "dev.zed.zed" -> "zed")
        if (base.includes(".")) {
            const lastPart = base.slice(base.lastIndexOf(".") + 1)
            path = root.paths[lastPart]
            if (path !== undefined)
                return "file://" + path
        }

        return ""
    }

    Component.onCompleted: root._ensureScan()

    Connections {
        function onStyleChanged() {
            root._ensureScan()
        }

        target: MatusConfig.dock
    }

    // Lazy one-shot scan triggered only when material dock style is active.
    // The index overwrites per line, so ordering matters: system paths first,
    // user-local last (XDG override precedence), and sort() lists fixed-size
    // dirs (16/) before scalable/ so the scalable variant wins within each root.
    Process {
        id: scanProcess

        running: false

        command: ["sh", "-c", "find /usr/share/icons/" + root.themeName + " -type f -name '*.svg' 2>/dev/null | sort; find \"$HOME/.local/share/icons/" + root.themeName + "\" -type f -name '*.svg' 2>/dev/null | sort"]
        stdout: SplitParser {
            onRead: data => {
                const path = data.trim()
                if (path === "")
                    return
                const file = path.slice(path.lastIndexOf("/") + 1)
                root.paths[file.slice(0, file.lastIndexOf(".")).toLowerCase()] = path
            }
        }
        onExited: {
            root.scanDone = true
            root.revision++
            MatusLogger.log("Icons", root.themeName + ": " + Object.keys(root.paths).length + " icons indexed")
        }
    }
}
