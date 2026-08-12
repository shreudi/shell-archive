import QtQuick

// Reusable lazy-load pattern for panels accessed rarely (Settings, PowerMenu).
// Wraps a Loader with the toggle/pending/timer dance so callers don't copy-paste it.
// Usage: MatusLazyLoader { id: foo; sourceComponent: SomePanel { barWindow: root } }
Loader {
    id: root

    // Delay between load completion and invoking the pending toggle method.
    // Layer-surface panels (PowerMenu etc.) need ~100ms for the compositor to
    // register the surface before their focus grab activates; FloatingWindow
    // types (Hub) set this to 0 since they have no grab and create their surface
    // on visible=true instead.
    property int initInterval: 100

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

        interval: root.initInterval
        onTriggered: {
            if (root.item)
                root.item[root._pendingMethod]();

            root._pendingMethod = "toggle";
        }
    }
}
