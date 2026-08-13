import QtQuick

// Warm-cache loader that retains the loaded component instance between opens.
// Deactivation (destruction) is deferred and must be triggered externally via flush().
Loader {
    id: root

    // --- Public API ---
    property int initInterval: 0

    // --- Local State ---
    property bool pendingToggle: false
    property string pendingMethod: "toggle"

    function toggle() {
        toggleAs("toggle");
    }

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

    function flush() {
        if (active && item && !item.isOpen) {
            active = false;
        }
    }

    active: false

    onLoaded: {
        if (pendingToggle) {
            pendingToggle = false;
            initTimer.start();
        }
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
