pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Mpris
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Components

// Media playback widget for the Dynamic Island rest state:
// Shows album art, elided title, and mini cava visualiser while audio plays.
RowLayout {
    id: root

    // --- Public API ---
    property bool active: false

    // --- Local State ---
    readonly property var activePlayer: MatusMprisService.activePlayer

    readonly property string mediaTitle: activePlayer ? (activePlayer.trackTitle || "Playing") : ""

    spacing: Theming.spacing
    onActiveChanged: cavaBars.syncRetain()

    // Album art (rounded-rect crop, music_note placeholder)
    MatusMaskedImage {
        source: root.activePlayer ? root.activePlayer.trackArtUrl : ""
        sourceSize: Qt.size(width, height)
        cache: false
        Layout.preferredWidth: Math.round(30 * Theming.paddingMultiplier)
        Layout.preferredHeight: Math.round(20 * Theming.paddingMultiplier)
        radius: Theming.radiusSm
        color: Theming.surfaceVariant
        fallbackIcon: "music_note"
        fallbackIconColor: Theming.primary
        fallbackIconSize: Math.round(width * 0.46)
        Layout.alignment: Qt.AlignVCenter
    }

    MatusText {
        text: root.mediaTitle
        color: Theming.surfaceOn
        size: Theming.fontSizeSmall
        weight: MatusText.Weight.Medium
        elide: Text.ElideRight
        Layout.alignment: Qt.AlignVCenter
        Layout.maximumWidth: Math.round(240 * Theming.paddingMultiplier)
    }

    // Mini frequency visualiser beside the track title. Cava hold is
    // sound-driven for 10 seconds
    MatusCavaBars {
        id: cavaBars

        property bool retained: false

        readonly property bool soundActive: root.active && (!MatusCavaService.isSilent || (root.activePlayer && root.activePlayer.isPlaying))

        function syncRetain() {
            if (soundActive) {
                silenceTimer.stop();
                if (!retained) {
                    retained = true;
                    MatusCavaService.retain();
                }
                return;
            }

            if (retained && !silenceTimer.running)
                silenceTimer.restart();
        }

        visible: root.active
        barCount: 5
        maxBarHeight: Math.round(16 * Theming.paddingMultiplier)
        Layout.alignment: Qt.AlignVCenter

        onSoundActiveChanged: syncRetain()
        Component.onCompleted: syncRetain()
        Component.onDestruction: if (retained)
            MatusCavaService.release()

        Timer {
            id: silenceTimer

            interval: 5000
            onTriggered: {
                if (cavaBars.retained && !cavaBars.soundActive) {
                    cavaBars.retained = false;
                    MatusCavaService.release();
                }
            }
        }
    }
}
