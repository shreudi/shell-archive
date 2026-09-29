pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Modules.Bar.Popout.MediaPlayer

// Dedicated Lyrics Stage for Dashboard Music view:
// wraps LyricsView with smooth container framing.
// The MatusLyricsService clock runs globally, so no lifecycle syncing here.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false

    LyricsView {
        anchors.fill: parent
        anchors.margins: Theming.spacingXs
    }
}
