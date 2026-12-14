pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons

// Pill play/pause button (MatusButton) in the primary tone, shared by the
// media widget variants that use a wide playback button.
MatusButton {
    id: root

    property var player: null

    readonly property bool isPlaying: root.player ? root.player.isPlaying : false

    iconName: root.isPlaying ? "pause" : "play_arrow"
    iconFill: 1
    showText: false
    customColor: Theming.primary
    customTextColor: Theming.primaryOn

    onClicked: {
        if (root.player)
            root.player.togglePlaying()
    }
}
