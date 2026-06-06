import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Services
import qs.Components

Item {
    id: root

    property var barWindow: null
    property bool isOpen: false
    readonly property var _player: MatusMprisService.activePlayer
    readonly property string _artUrl: _player ? _player.trackArtUrl : ""
    readonly property int popupWidth: 550
    readonly property int popupMaxMargin: 80
    property string _anchorSection: "right"
    readonly property int _effectiveOvershoot: _anchorSection === "middle" ? _overshootBuffer * 2 : _overshootBuffer
    readonly property int _contentX: _anchorSection === "right" || _anchorSection === "middle" ? _overshootBuffer : 0
    readonly property int _transformOrigin: _anchorSection === "right" ? Item.TopRight : _anchorSection === "left" ? Item.TopLeft : Item.Top
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    readonly property real _maxHeight: {
        if (!barWindow || !barWindow.screen)
            return 700;

        return Math.max(400, barWindow.screen.height - popupMaxMargin);
    }

    function open() {
        if (!barWindow)
            return ;

        var screen = barWindow.screen;
        if (!screen)
            return ;

        MatusLogger.log("MP", "Opening media player");
        _anchorSection = barWindow.getSectionForWidget("mediaPlayer");
        contentWindow.screen = screen;
        bgWindow.screen = screen;

        var barW = barWindow._isFlat ? (barWindow.width * MatusConfig.barWidth / 100) : barWindow.width;
        var barLeft = barWindow._isFlat ? ((barWindow.width - barW) / 2) : 0;
        var marginSide = barLeft + Theming.barPadding;

        contentWindow.WlrLayershell.margins.left = 0;
        contentWindow.WlrLayershell.margins.right = 0;
        if (root._anchorSection === "left") {
            contentWindow.WlrLayershell.margins.left = marginSide;
        } else if (root._anchorSection === "right") {
            contentWindow.WlrLayershell.margins.right = marginSide;
        } else if (root._anchorSection === "middle") {
            contentWindow.WlrLayershell.margins.left = barWindow.getSectionAnchorX("middle", root.popupWidth, root._overshootBuffer);
        }

        var pY = barWindow.barBottomY + Theming.barPadding;
        contentWindow.WlrLayershell.margins.top = pY;
        bgWindow.visible = true;
        contentWindow.visible = true;
        isOpen = true;
        Qt.callLater(function() {
            if (contentLoader.item)
                contentLoader.item.forceActiveFocus();
        });
    }

    function close() {
        MatusLogger.log("MP", "Closing media player");
        isOpen = false;
    }

    function toggle() {
        isOpen ? close() : open();
    }

    Component.onCompleted: {
        bgWindow.visible = true;
        contentWindow.visible = true;
        Qt.callLater(function() {
            bgWindow.visible = false;
            contentWindow.visible = false;
        });
    }

    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        onCloseFinished: {
            contentWindow.visible = false;
            bgWindow.visible = false;
        }
    }

    PanelWindow {
        id: bgWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: "matushell:mediaplayer:bg"
        WlrLayershell.layer: WlrLayershell.Top
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }

        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }
    }

    // Fixed-surface pattern: pre-size the PanelWindow to max needed height, never resize during animation
    // Animations only affect inner content (scale, opacity), not the surface itself
    // This avoids Wayland compositor jitter from asynchronous surface resize
    PanelWindow {
        id: contentWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: "matushell:mediaplayer"
        WlrLayershell.layer: WlrLayershell.Overlay
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: contentWindow.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        implicitWidth: root.popupWidth + root._effectiveOvershoot
        implicitHeight: root._maxHeight

        anchors.left: root._anchorSection === "left" || root._anchorSection === "middle"
        anchors.right: root._anchorSection === "right"
        anchors.top: true

        Loader {
            id: contentLoader

            active: true
            width: root.popupWidth + root._effectiveOvershoot
            height: root._maxHeight

            sourceComponent: Item {
                id: contentHost

                width: root.popupWidth + root._effectiveOvershoot
                height: root._maxHeight
                implicitHeight: contentRect.height
                focus: true
                Keys.onPressed: function(event) {
                    if (event.key === Qt.Key_Escape) {
                        root.close();
                        event.accepted = true;
                    }
                }

                // Height chain: contentRect.height = contentInner.implicitHeight + 2*panelPadding
                // contentInner.implicitHeight = MediaPlayerContent.implicitHeight = contentColumn.implicitHeight
                // So contentRect.height = contentColumn.implicitHeight + 2*panelPadding
                // Note: contentInner provides outer padding, MediaPlayerContent provides inner padding
                // This works because MediaPlayerContent.height = contentColumn.implicitHeight (includes all content)
                Rectangle {
                    id: contentRect

                    x: root._contentX
                    width: root.popupWidth
                    height: contentInner.implicitHeight + Theming.panelPadding * 2
                    radius: Theming.radiusLg
                    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
                    clip: true
                    opacity: panelAnim.panelOpacity
                    scale: panelAnim.panelScale
                    transformOrigin: root._transformOrigin
                    y: panelAnim.panelOffsetY
                    // layer.enabled only during panel open/close to avoid GPU texture re-allocation
                    // overhead on every frame when contentRect height changes (lyrics expand/collapse)
                    layer.enabled: panelAnim._animating
                    layer.smooth: panelAnim._animating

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

                    // Outer padding container: provides margin between contentRect edge and actual content
                    // Only one child (MediaPlayerContent), so no Column spacing contribution to implicitHeight
                    Column {
                        id: contentInner

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Theming.panelPadding
                        spacing: Theming.spacingMd

                        // MediaPlayerContent handles the actual media player UI
                        // It reads implicitHeight from its internal contentColumn
                        MediaPlayerContent {
                            width: parent.width
                            onFocusRequested: {
                                if (root.isOpen)
                                    root.close();
                            }
                        }
                    }
                }

                MouseArea {
                    anchors.top: contentRect.bottom
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    onClicked: root.close()
                }
            }
        }
    }
}
