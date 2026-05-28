import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Components
import qs.Core

Item {
    id: root

    property var barWindow: null
    property bool isOpen: false

    readonly property int popupWidth: 550
    readonly property int popupMaxMargin: 80
    property string _anchorSection: "right"
    readonly property int _effectiveOvershoot: _anchorSection === "middle" ? _overshootBuffer * 2 : _overshootBuffer
    readonly property int _contentX: _anchorSection === "right" || _anchorSection === "middle" ? _overshootBuffer : 0
    readonly property int _transformOrigin: _anchorSection === "right" ? Item.TopRight : _anchorSection === "left" ? Item.TopLeft : Item.Top
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    readonly property real _maxHeight: {
        if (!barWindow || !barWindow.screen)
            return 700

        return Math.max(400, barWindow.screen.height - popupMaxMargin)
    }

    function open() {
        if (!barWindow)
            return

        var screen = barWindow.screen
        if (!screen)
            return

        MatusLogger.log("MP", "Opening media player")
        _anchorSection = barWindow.getSectionForWidget("mediaPlayer")
        contentWindow.screen = screen
        bgWindow.screen = screen
        var pX = barWindow.getSectionAnchorX(_anchorSection, popupWidth, root._overshootBuffer)
        var pY = barWindow.barBottomY + Theming.barPadding * 2
        contentWindow.WlrLayershell.margins.left = pX
        contentWindow.WlrLayershell.margins.top = pY
        bgWindow.visible = true
        contentWindow.visible = true
        isOpen = true
        Qt.callLater(function() {
            if (contentLoader.item)
                contentLoader.item.forceActiveFocus()

        })
    }

    function close() {
        MatusLogger.log("MP", "Closing media player")
        isOpen = false
    }

    function toggle() {
        isOpen ? close() : open()
    }

    Component.onCompleted: {
        bgWindow.visible = true
        contentWindow.visible = true
        Qt.callLater(function() {
            bgWindow.visible = false
            contentWindow.visible = false
        })
    }

    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        onCloseFinished: {
            contentWindow.visible = false
            bgWindow.visible = false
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

        anchors {
            left: true
            top: true
        }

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
                        root.close()
                        event.accepted = true
                    }
                }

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
                    layer.enabled: panelAnim._animating
                    layer.smooth: panelAnim._animating

                    Column {
                        id: contentInner

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Theming.panelPadding
                        spacing: Theming.spacingMd

                        MediaPlayerContent {
                            width: parent.width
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
