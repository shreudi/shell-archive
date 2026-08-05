import QtQuick

// Reusable lazy-load pattern for panels accessed rarely (Settings, PowerMenu).
// Wraps a Loader with the toggle/pending/timer dance so callers don't copy-paste it.
// Usage: MatusLazyLoader { id: foo; sourceComponent: SomePanel { barWindow: root } }
Loader {
    id: root

    property bool _pendingToggle: false
    property string _pendingMethod: "toggle"

    function toggle() {
        _doToggle("toggle");
    }

    // Toggle via a non-default method on the loaded item (e.g. "toggleWallpaperPicker").
    function toggleAs(methodName) {
        _doToggle(methodName);
    }

    function _doToggle(methodName) {
        if (!active) {
            _pendingMethod = methodName;
            _pendingToggle = true;
            active = true;
        } else if (item) {
            _initTimer.stop();
            _pendingMethod = methodName;
            item[methodName]();
        }
    }

    active: false
    onLoaded: {
        if (_pendingToggle) {
            _pendingToggle = false;
            _initTimer.start();
        }
    }

    Timer {
        id: _initTimer

        interval: 100
        onTriggered: {
            if (root.item)
                root.item[root._pendingMethod]();

            root._pendingMethod = "toggle";
        }
    }
}
