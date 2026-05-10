pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Bluetooth
import qs.Core

Item {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool enabled: (adapter && adapter.enabled) ?? false
    readonly property bool discovering: (adapter && adapter.discovering) ?? false
    readonly property bool connected: {
        if (!adapter || !adapter.devices)
            return false;
        let isConnected = false;
        adapter.devices.values.forEach(dev => {
            if (dev.connected)
                isConnected = true;
        });
        return isConnected;
    }

    readonly property var devices: adapter ? adapter.devices : null

    function toggle() {
        if (!adapter)
            return;
        MatusLogger.log("BT", "Toggling enabled");
        adapter.enabled = !adapter.enabled;
    }

    function toggleDiscovery() {
        if (!adapter)
            return;
        MatusLogger.log("BT", "Toggling discovery");
        adapter.discovering = !adapter.discovering;
    }
}
