import "../../Services" as MatusServices
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Components
import qs.Core

Item {
    id: root

    property var barWindow: null
    property var settingsToggleFn: null
    property bool isOpen: false
    readonly property int popupWidth: 360
    readonly property int popupMaxMargin: 80
    readonly property int _overshootBuffer: MatusConfig.animOvershootEnabled ? Theming.panelOvershootBuffer : 0
    property string expandedSection: ""
    property real _collapsedContentHeight: 400
    property real _sessionMaxHeight: 400
    property real _contentRectHeight: 400
    readonly property real _maxHeight: {
        if (!barWindow || !barWindow.screen)
            return 600;

        return Math.max(300, barWindow.screen.height - popupMaxMargin);
    }

    function _detailHeightForSection(section) {
        var available = Math.max(100, _maxHeight - _collapsedContentHeight);
        switch (section) {
        case "network":
        case "bluetooth":
            return Math.min(240, available);
        case "audioOutput":
        case "audioInput":
            return Math.min(220, available);
        default:
            return Math.min(250, available);
        }
    }

    function _captureHeights() {
        if (!contentLoader.item)
            return ;

        _collapsedContentHeight = contentLoader.item.implicitHeight;
        _contentRectHeight = _collapsedContentHeight;
        _sessionMaxHeight = Math.min(_maxHeight, _collapsedContentHeight + _detailHeightForSection("network") + Theming.panelPadding);
    }

    function _toggleExpand(section) {
        if (expandedSection === section) {
            expandedSection = "";
            _contentRectHeight = _collapsedContentHeight;
            MatusLogger.log("CC", section + " detail collapsed");
        } else {
            if (expandedSection === "" && contentLoader.item)
                _collapsedContentHeight = contentLoader.item.implicitHeight;

            expandedSection = section;
            _contentRectHeight = _collapsedContentHeight + _detailHeightForSection(section) + Theming.panelPadding;
            MatusLogger.log("CC", section + " detail expanded");
        }
    }

    function open() {
        if (!barWindow)
            return ;

        const screen = barWindow.screen;
        if (!screen)
            return ;

        MatusLogger.log("CC", "Opening control center");
        contentWindow.screen = screen;
        bgWindow.screen = screen;
        const pX = screen.width - popupWidth - Theming.barPadding - root._overshootBuffer;
        const pY = barWindow.implicitHeight + Theming.barPadding * 2;
        contentWindow.WlrLayershell.margins.left = pX;
        contentWindow.WlrLayershell.margins.top = pY;
        bgWindow.visible = true;
        contentWindow.visible = true;
        isOpen = true;
        expandedSection = "";
        _heightCaptureTimer.start();
    }

    function close() {
        MatusLogger.log("CC", "Closing control center");
        isOpen = false;
        expandedSection = "";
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

    Timer {
        id: _heightCaptureTimer

        interval: 50
        onTriggered: root._captureHeights()
    }

    PanelWindow {
        id: bgWindow

        visible: false
        color: "transparent"
        WlrLayershell.namespace: "matushell:cc:bg"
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
        WlrLayershell.namespace: "matushell:cc"
        WlrLayershell.layer: WlrLayershell.Overlay
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: contentWindow.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        implicitWidth: root.popupWidth + root._overshootBuffer
        implicitHeight: root._sessionMaxHeight

        anchors {
            left: true
            top: true
        }

        Loader {
            id: contentLoader

            active: true
            width: root.popupWidth + root._overshootBuffer
            height: root._sessionMaxHeight

            sourceComponent: Item {
                id: contentHost

                width: root.popupWidth + root._overshootBuffer
                height: root._sessionMaxHeight
                implicitHeight: contentInner.implicitHeight + Theming.panelPadding * 2

                Rectangle {
                    id: contentRect

                    x: root._overshootBuffer
                    width: root.popupWidth
                    height: root._contentRectHeight
                    radius: Theming.radiusLg
                    color: Theming.surfaceContainer
                    clip: true
                    opacity: panelAnim.panelOpacity
                    scale: panelAnim.panelScale
                    transformOrigin: Item.TopRight
                    y: panelAnim.panelOffsetY
                    layer.enabled: true
                    layer.smooth: true
                    Keys.onPressed: function(event) {
                        if (event.key === Qt.Key_Escape) {
                            if (root.expandedSection !== "")
                                root.expandedSection = "";
                            else
                                root.close();
                            event.accepted = true;
                        }
                    }

                    Column {
                        id: contentInner

                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Theming.panelPadding
                        spacing: Theming.spacingMd

                        Column {
                            width: parent.width
                            spacing: Theming.spacingMd

                            Text {
                                text: "Control Center"
                                color: Theming.surfaceOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeLg
                                font.bold: true
                            }

                            Rectangle {
                                width: parent.width
                                height: 1
                                color: Theming.outlineVariant
                            }

                        }

                        ConnectivitySection {
                            width: parent.width
                            detailHeightForSection: root._detailHeightForSection
                            expandedSection: root.expandedSection
                            barWindow: root.barWindow
                            onExpandRequested: function(section) {
                                root._toggleExpand(section);
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 1
                            color: Theming.outlineVariant
                        }

                        MediaSection {
                            width: parent.width
                            detailHeightForSection: root._detailHeightForSection
                            expandedSection: root.expandedSection
                            onExpandRequested: function(section) {
                                root._toggleExpand(section);
                            }
                        }

                        Rectangle {
                            width: parent.width
                            height: 1
                            color: Theming.outlineVariant
                        }

                        QuickActions {
                            width: parent.width
                            settingsToggleFn: root.settingsToggleFn
                            onCloseRequested: root.close()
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
