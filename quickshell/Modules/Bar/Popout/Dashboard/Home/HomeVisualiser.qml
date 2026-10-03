pragma ComponentBehavior: Bound

import QtQuick
import qs.Services
import qs.Modules.Bar.Popout.Dashboard.Components

// Audio visualiser card content: full-art disc in an audio-reactive spoke halo.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false

    VinylDisc {
        anchors.fill: parent
        isOpen: root.isOpen
        player: MatusMprisService.activePlayer
    }
}
