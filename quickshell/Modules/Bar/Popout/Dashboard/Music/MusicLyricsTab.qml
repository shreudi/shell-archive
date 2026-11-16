pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services

// Dedicated Lyrics tab for Dashboard Music view:
// wraps LyricsView with smooth container framing.
// The MatusLyricsService clock runs globally, so no lifecycle syncing here.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false

    LyricsView {
        anchors.fill: parent
        anchors.leftMargin: Theming.panelPaddingSm
        anchors.rightMargin: Theming.panelPaddingSm
        anchors.topMargin: Theming.spacingXs
        anchors.bottomMargin: Theming.spacingXs
    }
}
