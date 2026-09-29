pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Modules.Bar.Popout.MediaPlayer

// Dedicated Lyrics Stage for Dashboard Music view:
// wraps LyricsView with smooth container framing, automatic load triggers,
// and synchronized karaoke playback.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false

    onIsOpenChanged: {
        if (isOpen)
            MatusLyricsService.loadLyrics();
    }

    Component.onCompleted: {
        if (isOpen)
            MatusLyricsService.loadLyrics();
    }

    LyricsView {
        anchors.fill: parent
        anchors.margins: Theming.spacingXs
    }
}
