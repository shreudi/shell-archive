pragma ComponentBehavior: Bound

import QtQuick
import qs.Services
import qs.Components.Visual

// Audio visualiser card content: full-art disc in an audio-reactive spoke halo.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false

    MatusVinylDisc {
        anchors.fill: parent
        isOpen: root.isOpen
        player: MatusMprisService.activePlayer
    }
}
