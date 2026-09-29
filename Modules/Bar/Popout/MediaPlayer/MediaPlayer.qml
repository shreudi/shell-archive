pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Services
import qs.Modules.Bar.Popout

// Media player popout: BarPopout wrapper hosting the blurred-art surface
// and MediaPlayerContent. Loaded warm inside ShellOverlays.
Item {
    id: root

    // --- Public API ---
    property var bar: null
    property alias isOpen: overlay.isOpen

    // --- Panel Sizing ---
    readonly property int popupWidth: 580
    readonly property int popupMaxMargin: 80
    readonly property real maxHeight: !bar || !bar.screen ? 700 : Math.max(400, bar.screen.height - popupMaxMargin)
    property real collapsedContentHeight: 320
    // Vertical content padding — taller than panelPadding so the media popout breathes
    readonly property real contentPadding: 18 * Theming.paddingMultiplier
    readonly property real lyricsDetailHeight: 260 * Theming.paddingMultiplier // matches MatusDetailHost.detailHeight in MediaPlayerContent.qml
    readonly property real sessionMaxHeight: Math.min(maxHeight, collapsedContentHeight + lyricsDetailHeight + contentPadding * 2)

    // --- Local State ---
    readonly property var player: MatusMprisService.activePlayer

    signal closeFinished

    function open() {
        MatusLogger.log("MP", "Opening media player");
        overlay.open();
    }

    function close() {
        MatusLogger.log("MP", "Closing media player");
        overlay.close();
    }

    function toggle() {
        overlay.anchorSection = bar ? bar.getSectionForWidget("mediaPlayer") : "right";
        overlay.toggle();
    }

    // Visualiser entry: resolve the section from the clicked widget's actual
    // position (repeatable widgets can't be resolved from the layout config).
    function toggleWithAnchor(widget) {
        overlay.anchorSection = bar && widget ? bar.getSectionForWidgetItem(widget) : "right";
        overlay.toggle();
    }

    anchors.fill: parent

    BarPopout {
        id: overlay

        bar: root.bar
        popupWidth: root.popupWidth
        popupHeight: root.sessionMaxHeight
        contentHeight: contentInner.implicitHeight + root.contentPadding * 2
        onCloseRequested: root.close()
        onCloseFinished: root.closeFinished()

        Item {
            anchors.fill: parent

            // Background art mask: rounded rectangle for clipping the blurred art
            Rectangle {
                id: bgArtMask

                anchors.fill: parent
                radius: Theming.radiusLg
                visible: false
                layer.enabled: true
            }

            // Blurred album art background: masked to rounded corners
            Item {
                anchors.fill: parent
                layer.enabled: root.player && root.player.trackArtUrl.length > 0
                opacity: MatusConfig.appearance.baseTransparency
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: bgArtMask
                    maskSpreadAtMin: 1
                    maskThresholdMin: 0.5
                }

                // Album art image: only used as source for blur MultiEffect, not rendered directly.
                // Capped decode size — the backdrop is fully blurred so full-res art is wasted VRAM.
                Image {
                    id: bgArt

                    anchors.fill: parent
                    source: root.player ? root.player.trackArtUrl : ""
                    sourceSize.height: 300
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    visible: false
                }

                MultiEffect {
                    anchors.fill: bgArt
                    source: bgArt
                    blurEnabled: true
                    blur: 1
                    saturation: 0.3
                    brightness: -0.3
                }
            }

            Rectangle {
                anchors.fill: parent
                color: Theming.withAlpha(Theming.surface, MatusConfig.appearance.baseTransparency * 0.75)
                radius: Theming.radiusLg
                visible: root.player && root.player.trackArtUrl.length > 0
            }

            Column {
                id: contentInner

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.leftMargin: Theming.panelPadding + 15 * Theming.paddingMultiplier
                anchors.rightMargin: Theming.panelPadding + 15 * Theming.paddingMultiplier
                anchors.topMargin: root.contentPadding
                spacing: Theming.spacingLg
                focus: true
                Keys.onPressed: function (event) {
                    if (event.key === Qt.Key_Escape) {
                        root.close();
                        event.accepted = true;
                    }
                }
                // Recalibrate collapsed height, debounced so the timer only fires after the
                // lyrics expand/collapse animation settles. The active lyrics detail height is
                // subtracted so this also calibrates when lyrics are persisted open across
                // shell restarts (the detail host jumps straight to detailHeight with no
                // animation on cold start). Mirrors ControlCenter's heightUpdateTimer pattern.
                onImplicitHeightChanged: heightUpdateTimer.restart()

                MediaPlayerContent {
                    width: parent.width
                    revealActive: root.isOpen
                    holderOpen: root.isOpen
                    isOpen: root.isOpen
                    onFocusRequested: {
                        if (root.isOpen)
                            root.close();
                    }
                }
            }
        }
    }

    Timer {
        id: heightUpdateTimer

        interval: 200
        repeat: false
        onTriggered: {
            if (contentInner)
                root.collapsedContentHeight = contentInner.implicitHeight - (MatusLyricsService.lyricsVisible ? root.lyricsDetailHeight : 0);
        }
    }
}
