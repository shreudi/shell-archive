import QtQuick

// Reusable panel loader with two modes:
//   retainOnClose: false (default) — destroy-on-close. The instance is freed when
//     it emits closeFinished. For rarely-accessed panels (Settings, PowerMenu, Hub,
//     Lockscreen, Polkit).
//   retainOnClose: true — warm-cache. The instance survives closeFinished so
//     re-opens are instant; the caller frees it via flush() on sleep/screen-off
//     or automatically after inactivityInterval ms of inactivity.
//     For frequently-accessed panels (ControlCenter, NotificationPanel,
//     MediaPlayer, PowerProfile, Dashboard).
// Usage: MatusDestroyableLoader { id: foo; sourceComponent: SomePanel { bar: root } }
Loader {
    id: root

    // --- Public API ---
    property int initInterval: 0
    // Warm-cache mode: keep the instance after closeFinished until flush() is called.
    property bool retainOnClose: false
    // Evict warm-cache instance after this many ms of inactivity (0 disables).
    property int inactivityInterval: 300000

    // --- Local State ---
    property bool pendingToggle: false
    property string pendingMethod: "toggle"
    property var pendingArgs: null

    function toggle() {
        toggleAs("toggle");
    }

    // Deep-link entry: invoke a non-default method on the loaded item (e.g.
    // "toggleWallpaperPicker") instead of the default "toggle". Optional args
    // are stored and forwarded once the item finishes loading.
    function toggleAs(methodName, args) {
        inactivityTimer.stop();
        pendingMethod = methodName;
        pendingArgs = args !== undefined ? args : null;
        if (!active) {
            pendingToggle = true;
            active = true;
        } else if (item) {
            initTimer.stop();
            item[methodName].apply(null, pendingArgs || []);
        }
    }

    // Free a warm-cache instance only if it is currently closed. No-op for
    // destroy-on-close loaders (the instance is already gone after closeFinished).
    function flush() {
        inactivityTimer.stop();
        if (retainOnClose && active && (!item || !item.isOpen))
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
            else if (root.inactivityInterval > 0)
                inactivityTimer.restart();
        }

        function onIsOpenChanged() {
            if (root.item && root.item.isOpen)
                inactivityTimer.stop();
            else if (root.item && !root.item.isOpen && root.retainOnClose && root.inactivityInterval > 0)
                inactivityTimer.restart();
        }

        target: root.item
        ignoreUnknownSignals: true
    }

    Timer {
        id: initTimer

        interval: root.initInterval
        onTriggered: {
            if (root.item)
                root.item[root.pendingMethod].apply(null, root.pendingArgs || []);

            root.pendingMethod = "toggle";
            root.pendingArgs = null;
        }
    }

    Timer {
        id: inactivityTimer

        interval: root.inactivityInterval
        repeat: false
        onTriggered: {
            if (root.retainOnClose && root.active && (!root.item || !root.item.isOpen))
                root.active = false;
        }
    }
}
