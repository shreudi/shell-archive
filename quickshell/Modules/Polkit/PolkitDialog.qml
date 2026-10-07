pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Services

// Polkit dialog is a floating window
Item {
    id: root

    // Destroy on close and load on demand
    LazyLoader {
        id: polkitLoader

        active: false

        PolkitDialogContent {}
    }

    // Connection must live outside the loader
    Connections {
        function onAuthWindowVisibleChanged() {
            if (polkitLoader.item && !polkitLoader.item.authWindowVisible)
                polkitLoader.active = false;
        }

        target: polkitLoader.item
    }

    Connections {
        function onAuthenticationRequestStarted() {
            // Island bar mode hosts auth inline in the Dynamic Island;
            // the floating window is the fallback for float/connected modes,
            // or island with the polkit add-on opted out.
            if (MatusConfig.bar.mode !== "island" || !MatusConfig.bar.island.polkit)
                polkitLoader.active = true;
        }

        target: MatusPolkitService.agent
    }
}
