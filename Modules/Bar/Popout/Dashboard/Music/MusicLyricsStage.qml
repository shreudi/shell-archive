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

    // Service gates load/anchor on dashboardOpen, so keep it in sync with the
    // stage lifecycle (same guarded pattern as the cava retain/release)
    onIsOpenChanged: MatusLyricsService.dashboardOpen = isOpen

    Component.onCompleted: {
        if (isOpen)
            MatusLyricsService.dashboardOpen = true;
    }

    Component.onDestruction: {
        if (isOpen)
            MatusLyricsService.dashboardOpen = false;
    }

    LyricsView {
        anchors.fill: parent
        anchors.margins: Theming.spacingXs
    }
}
