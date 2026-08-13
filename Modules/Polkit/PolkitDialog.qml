pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Services
import qs.Components.Overlays

Item {
    id: root

    MatusDestroyableLoader {
        id: polkitLoader

        initInterval: 0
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
