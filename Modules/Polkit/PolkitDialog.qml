pragma ComponentBehavior: Bound

import QtQuick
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
            polkitLoader.active = true;
        }

        target: MatusPolkitService.agent
    }
}
