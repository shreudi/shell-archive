pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Components.Animations
import qs.Modules.Bar.Popout.Dashboard.Music

// Full-height tab showcase card for Dashboard Music view: hosts the
// cross-fading active tab (Visualiser / Lyrics / Settings) below the
// shared MatusTabStrip that lives outside this card.
ClippingRectangle {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property var player: null
    property int activeTab: 0

    // --- Local State ---
    // Lyrics/Settings tabs lazy-load on first tab visit, then stay warm so
    // repeated tab switches never re-incubate (same warm-loader philosophy as
    // the popout shell)
    property bool lyricsVisited: false
    property bool settingsVisited: false

    radius: Theming.radiusLg
    // Backdrop (MusicBackdrop) supplies the card surface + album art
    color: "transparent"

    onActiveTabChanged: {
        if (activeTab === 1)
            lyricsVisited = true
        else if (activeTab === 2)
            settingsVisited = true
    }

    // Viewport containing the active tab
    Item {
        id: tabViewport

        anchors.fill: parent
        anchors.margins: Theming.spacingSm
        clip: true

        RevealAnim {
            target: tabViewport
            trigger: root.isOpen
            fromScale: 0.96
            delayBase: 80
        }

        MusicVisualiserTab {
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

        // Lyrics tab: lazy-loads on first tab visit, then stays warm
        Loader {
            anchors.fill: parent
            active: root.lyricsVisited

            sourceComponent: MusicLyricsTab {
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

        // Settings tab: lazy-loads on first tab visit, then stays warm
        Loader {
            anchors.fill: parent
            active: root.settingsVisited

            sourceComponent: MusicSettingsTab {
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
