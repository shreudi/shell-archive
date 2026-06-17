import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Components

Item {
    id: root

    // API Properties
    property var barWindow: null
    property string toggleWidgetId: ""
    property bool isOpen: false
    property int popupWidth: 380
    property int popupHeight: 500
    property int contentHeight: 400
    property string windowNamespace: ""
    property string bgNamespace: ""
    property int spatialDuration: Theming.motionDurationFastSpatial
    property int keyboardFocus: WlrKeyboardFocus.None
    property alias contentRect: contentRect

    default property alias contentData: contentSlot.data

    // Internal layout values
    property string _anchorSection: "right"
    readonly property int _effectiveOvershoot: _overshootBuffer * 2
    readonly property int _contentX: _overshootBuffer
    readonly property int _transformOrigin: Item.Top
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0

    signal closeRequested()
    signal closeFinished()

    function open() {
        if (!barWindow)
            return ;

        const screen = barWindow.screen;
        if (!screen)
            return ;

        _anchorSection = barWindow.getSectionForWidget(toggleWidgetId);
        contentWindow.screen = screen;
        bgWindow.screen = screen;

        var barW = barWindow._isFlat ? (barWindow.width * MatusConfig.barWidth / 100) : barWindow.width;
        var barLeft = barWindow._isFlat ? ((barWindow.width - barW) / 2) : 0;
        var marginSide = barLeft + Theming.barPadding;

        contentWindow.WlrLayershell.margins.left = 0;
        contentWindow.WlrLayershell.margins.right = 0;

        if (root._anchorSection === "left")
            contentWindow.WlrLayershell.margins.left = marginSide - root._overshootBuffer;
        else if (root._anchorSection === "right")
            contentWindow.WlrLayershell.margins.right = marginSide - root._overshootBuffer;
        else if (root._anchorSection === "middle")
            contentWindow.WlrLayershell.margins.left = barWindow.getSectionAnchorX("middle", root.popupWidth, root._overshootBuffer);

        contentWindow.WlrLayershell.margins.top = barWindow.barBottomY + Theming.barPadding;

        bgWindow.visible = true;
        contentWindow.visible = true;
        isOpen = true;

        Qt.callLater(function() {
            if (contentSlot.children.length > 0) {
                contentSlot.children[0].forceActiveFocus();
            } else {
                contentHost.forceActiveFocus();
            }
        });
    }

    function close() {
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
        spatialDuration: root.spatialDuration
        onCloseFinished: {
            contentWindow.visible = false;
            bgWindow.visible = false;
            root.closeFinished();
        }
    }

    // Scrim overlay window
    PanelWindow {
        id: bgWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: root.bgNamespace !== "" ? root.bgNamespace : (root.windowNamespace + ":bg")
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
            onClicked: root.closeRequested()
        }
    }

    // Content window
    PanelWindow {
        id: contentWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: root.windowNamespace
        WlrLayershell.layer: WlrLayershell.Overlay
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: contentWindow.visible ? root.keyboardFocus : WlrKeyboardFocus.None
        implicitWidth: root.popupWidth + root._effectiveOvershoot
        implicitHeight: root.popupHeight
        anchors.left: root._anchorSection === "left" || root._anchorSection === "middle"
        anchors.right: root._anchorSection === "right"
        anchors.top: true

        Item {
            id: contentHost

            width: root.popupWidth + root._effectiveOvershoot
            height: root.popupHeight
            focus: true

            Keys.onPressed: function(event) {
                if (event.key === Qt.Key_Escape) {
                    root.closeRequested();
                    event.accepted = true;
                }
            }

            Rectangle {
                id: contentRect

                x: root._contentX
                width: root.popupWidth
                height: root.contentHeight
                radius: Theming.radiusLg
                color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
                clip: true
                opacity: panelAnim.panelOpacity
                scale: panelAnim.panelScale
                transformOrigin: root._transformOrigin
                y: panelAnim.panelOffsetY
                layer.enabled: panelAnim._animating
                layer.smooth: panelAnim._animating

                Item {
                    id: contentSlot

                    anchors.fill: parent
                }
            }

            MouseArea {
                anchors.top: contentRect.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                onClicked: root.closeRequested()
            }
        }
    }
}
