import QtQuick

// Reusable lazy-load pattern for panels accessed rarely (Settings, PowerMenu).
// Wraps a Loader with the toggle/pending/timer dance so callers don't copy-paste it.
// Usage: MatusLazyLoader { id: foo; sourceComponent: SomePanel { barWindow: root } }
Loader {
    id: root

    property bool _pendingToggle: false

    function toggle() {
        if (!active) {
            _pendingToggle = true;
            active = true;
        } else if (item) {
            item.toggle();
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
                root.item.toggle();
        }
    }
}
