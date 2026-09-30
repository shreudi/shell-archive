pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Overlays

// Polkit dialog is a floating window
Item {
    id: root

    // Destroyable loader, destroy on close and load on demand
    MatusDestroyableLoader {
        id: polkitLoader

        sourceComponent: PolkitDialogContent {}

        Connections {
            function onAuthWindowVisibleChanged() {
                if (polkitLoader.item && !polkitLoader.item.authWindowVisible) {
                    polkitLoader.active = false;
                }
            }

            target: polkitLoader.item
        }
    }

    Connections {
        function onAuthenticationRequestStarted() {
            // Island bar mode hosts auth inline in the Dynamic Island;
            // the floating window is the fallback for float/connected modes.
            if (!MatusConfig.bar.isIsland)
                polkitLoader.active = true;
        }

        target: MatusPolkitService.agent
    }
}
