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
    readonly property int popupWidth: 340
    readonly property int popupPadding: 14
    readonly property int popupMaxMargin: 80
    readonly property real detailHeight: 300
    property string expandedSection: ""
    property bool _networkFirstScanned: false
    readonly property real _maxHeight: {
        if (!barWindow || !barWindow.screen)
            return 600;

        return Math.max(300, barWindow.screen.height - popupMaxMargin);
    }

    function _toggleExpand(section) {
        if (expandedSection === section) {
            expandedSection = "";
            MatusLogger.log("CC", section + " detail collapsed");
        } else {
            expandedSection = section;
            MatusLogger.log("CC", section + " detail expanded");
            if (section === "network" && !root._networkFirstScanned) {
                root._networkFirstScanned = true;
                MatusServices.MatusNetworkService.scanWifi();
            }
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
        const pX = screen.width - popupWidth - Theming.barPadding;
        const pY = barWindow.implicitHeight + Theming.barPadding * 2;
        contentWindow.WlrLayershell.margins.left = pX;
        contentWindow.WlrLayershell.margins.top = pY;
        bgWindow.visible = true;
        contentWindow.visible = true;
        isOpen = true;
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
        implicitWidth: root.popupWidth
        implicitHeight: Math.min(root._maxHeight, contentLoader.item ? contentLoader.item.implicitHeight : 400)

        anchors {
            left: true
            top: true
        }

        Loader {
            id: contentLoader

            active: true
            width: root.popupWidth
            height: contentWindow.implicitHeight

            sourceComponent: Rectangle {
                id: contentRect

                anchors.fill: parent
                implicitHeight: contentInner.implicitHeight + root.popupPadding * 2
                implicitWidth: root.popupWidth
                radius: Theming.radiusLg
                color: Theming.surfaceContainer
                border.color: Theming.outlineVariant
                border.width: 1
                clip: true
                opacity: panelAnim.panelOpacity
                scale: panelAnim.panelScale
                transformOrigin: Item.TopRight
                y: panelAnim.panelOffsetY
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

                    anchors.fill: parent
                    anchors.margins: root.popupPadding
                    spacing: Theming.spacingMd

                    Column {
                        width: parent.width
                        spacing: Theming.spacingSm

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

                    MatusCCConnectivitySection {
                        width: parent.width
                        detailHeight: root.detailHeight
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

                    MatusCCMediaSection {
                        width: parent.width
                    }

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Theming.outlineVariant
                    }

                    MatusCCQuickActions {
                        width: parent.width
                        settingsToggleFn: root.settingsToggleFn
                        onCloseRequested: root.close()
                    }

                }

            }

        }

        Behavior on implicitHeight {
            SmoothedAnimation {
                duration: 150
            }

        }

    }

}
