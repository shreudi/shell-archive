pragma ComponentBehavior: Bound

import QtQuick
import qs.Services
import qs.Modules.Bar.Popout.Dashboard.Components

// Audio visualiser card content: full-art disc in an audio-reactive spoke halo.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Local State ---
    property bool cavaRetained: false

    function syncCavaRetain() {
        if (isOpen && !root.cavaRetained) {
            root.cavaRetained = true;
            MatusCavaService.retain();
        } else if (!isOpen && root.cavaRetained) {
            root.cavaRetained = false;
            MatusCavaService.release();
        }
    }

    onIsOpenChanged: root.syncCavaRetain()

    Component.onCompleted: root.syncCavaRetain()

    Component.onDestruction: {
        if (root.cavaRetained)
            MatusCavaService.release();
    }

    VinylDisc {
        anchors.fill: parent
        isOpen: root.isOpen
        player: MatusMprisService.activePlayer
    }
}
