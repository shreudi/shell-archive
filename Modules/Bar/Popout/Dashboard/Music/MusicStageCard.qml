pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Components.Animations
import qs.Modules.Bar.Popout.Dashboard.Music

// Full-height Stage showcase card for Dashboard Music view: hosts the
// cross-fading active stage (Visualiser / Lyrics / Settings) below the
// MusicStageTabs strip that lives outside this card.
ClippingRectangle {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property var player: null
    property int activeTab: 0

    // --- Local State ---
    // Lyrics/Settings stages lazy-load on first tab visit, then stay warm so
    // repeated tab switches never re-incubate (same warm-loader philosophy as
    // the popout shell)
    property bool lyricsVisited: false
    property bool settingsVisited: false

    radius: Theming.radiusLg
    // Backdrop (MusicBackdrop) supplies the card surface + album art
    color: "transparent"

    onActiveTabChanged: {
        if (activeTab === 1)
            lyricsVisited = true;
        else if (activeTab === 2)
            settingsVisited = true;
    }

    // Viewport containing the active stage
    Item {
        id: stageViewport

        anchors.fill: parent
        anchors.margins: Theming.spacingSm
        clip: true

        RevealAnim {
            target: stageViewport
            trigger: root.isOpen
            fromScale: 0.96
            delayBase: 80
        }

        MusicVisualiserStage {
            anchors.fill: parent
            isOpen: root.isOpen && root.activeTab === 0
            player: root.player
            opacity: root.activeTab === 0 ? 1 : 0
            visible: opacity > 0.01

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.Emphasized
                }
            }
        }

        // Lyrics stage: lazy-loads on first tab visit, then stays warm
        Loader {
            anchors.fill: parent
            active: root.lyricsVisited

            sourceComponent: MusicLyricsStage {
                anchors.fill: parent
                isOpen: root.isOpen && root.activeTab === 1
                opacity: root.activeTab === 1 ? 1 : 0
                visible: opacity > 0.01

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.Emphasized
                    }
                }
            }
        }

        // Settings stage: lazy-loads on first tab visit, then stays warm
        Loader {
            anchors.fill: parent
            active: root.settingsVisited

            sourceComponent: MusicSettingsStage {
                anchors.fill: parent
                isOpen: root.isOpen && root.activeTab === 2
                player: root.player
                opacity: root.activeTab === 2 ? 1 : 0
                visible: opacity > 0.01

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.Emphasized
                    }
                }
            }
        }
    }
}
