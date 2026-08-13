import QtQuick

// Reusable panel loader with two modes:
//   retainOnClose: false (default) — destroy-on-close. The instance is freed when
//     it emits closeFinished. For rarely-accessed panels (Settings, PowerMenu, Hub,
//     Lockscreen, Polkit).
//   retainOnClose: true — warm-cache. The instance survives closeFinished so
//     re-opens are instant; the caller frees it via flush() on sleep/screen-off.
//     For frequently-accessed panels (ControlCenter, NotificationPanel,
//     MediaPlayer, PowerProfile).
// Usage: MatusDestroyableLoader { id: foo; sourceComponent: SomePanel { barWindow: root } }
Loader {
    id: root

    // --- Public API ---
    property int initInterval: 0
    // Warm-cache mode: keep the instance after closeFinished until flush() is called.
    property bool retainOnClose: false

    // --- Local State ---
    property bool pendingToggle: false
    property string pendingMethod: "toggle"

    function toggle() {
        toggleAs("toggle");
    }

    // Deep-link entry: invoke a non-default method on the loaded item (e.g.
    // "toggleWallpaperPicker") instead of the default "toggle".
    function toggleAs(methodName) {
        if (!active) {
            pendingMethod = methodName;
            pendingToggle = true;
            active = true;
        } else if (item) {
            initTimer.stop();
            pendingMethod = methodName;
            item[methodName]();
        }
    }

    // Free a warm-cache instance only if it is currently closed. No-op for
    // destroy-on-close loaders (the instance is already gone after closeFinished).
    function flush() {
        if (retainOnClose && active && item && !item.isOpen)
            active = false;
    }

    active: false
    onLoaded: {
        if (pendingToggle) {
            pendingToggle = false;
            initTimer.start();
        }
    }

    Connections {
        function onCloseFinished() {
            if (!root.retainOnClose)
                root.active = false;
        }

        target: root.item
        ignoreUnknownSignals: true
    }

    Timer {
        id: initTimer

        interval: root.initInterval
        onTriggered: {
            if (root.item)
                root.item[root.pendingMethod]();

            root.pendingMethod = "toggle";
        }
    }
}
