import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components

Item {
    id: root

    property var barWindow: null
    property alias isOpen: overlay.isOpen
    readonly property var _player: MatusMprisService.activePlayer
    readonly property string _artUrl: _player ? _player.trackArtUrl : ""
    readonly property int popupWidth: 550
    readonly property int popupMaxMargin: 80

    readonly property real _maxHeight: {
        if (!barWindow || !barWindow.screen)
            return 700;

        return Math.max(400, barWindow.screen.height - popupMaxMargin);
    }

    function open() {
        MatusLogger.log("MP", "Opening media player");
        overlay.open();
    }

    function close() {
        MatusLogger.log("MP", "Closing media player");
        overlay.close();
    }

    function toggle() {
        overlay.toggle();
    }

    MatusAnchoredOverlay {
        id: overlay

        barWindow: root.barWindow
        toggleWidgetId: "mediaPlayer"
        popupWidth: root.popupWidth
        popupHeight: root._maxHeight
        contentHeight: contentInner.implicitHeight + Theming.panelPadding * 2
        windowNamespace: "matushell:mediaplayer"
        keyboardFocus: WlrKeyboardFocus.OnDemand

        onCloseRequested: root.close()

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
                layer.enabled: root._artUrl.length > 0
                opacity: MatusConfig.panelTransparency
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: bgArtMask
                    maskSpreadAtMin: 1
                    maskThresholdMin: 0.5
                }

                // Album art image: only used as source for blur MultiEffect, not rendered directly
                Image {
                    id: bgArt

                    anchors.fill: parent
                    source: root._artUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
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
                color: Theming.withAlpha(Theming.surface, MatusConfig.panelTransparency * 0.75)
                radius: Theming.radiusLg
                visible: root._artUrl.length > 0
            }

            Column {
                id: contentInner

                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theming.panelPadding
                spacing: Theming.spacingMd
                focus: true

                Keys.onPressed: function(event) {
                    if (event.key === Qt.Key_Escape) {
                        root.close();
                        event.accepted = true;
                    }
                }

                MediaPlayerContent {
                    width: parent.width
                    onFocusRequested: {
                        if (root.isOpen)
                            root.close();
                    }
                }
            }
        }
    }
}
