import QtQuick

// Reusable destroy-on-close loader pattern for panels accessed rarely (Settings, PowerMenu, Hub).
// Wraps a Loader with the toggle/pending/timer dance so callers don't copy-paste it.
// Usage: MatusDestroyableLoader { id: foo; sourceComponent: SomePanel { barWindow: root } }
Loader {
    id: root

    // --- Public API ---
    // Layer-surface panels (PowerMenu) need ~100ms for the compositor to register the
    // surface before their focus grab activates; FloatingWindow types (Hub) set 0 since
    // they create their surface on visible=true and have no grab to settle.
    property int initInterval: 100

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

    active: false
    onLoaded: {
        if (pendingToggle) {
            pendingToggle = false;
            initTimer.start();
        }
    }

    Connections {
        function onCloseFinished() {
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
