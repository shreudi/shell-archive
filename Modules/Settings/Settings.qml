import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Components
import qs.Core

Item {
    id: root

    property var barWindow: null
    property bool isOpen: false
    property var _scrimEasing: Theming.panelOpenEasing

    function open() {
        if (!barWindow)
            return ;

        const screen = barWindow.screen;
        if (!screen)
            return ;

        MatusLogger.log("Set", "Opening settings");
        _scrimEasing = Theming.panelOpenEasing;
        panelWindow.screen = screen;
        panelWindow.visible = true;
        isOpen = true;
    }

    function close() {
        MatusLogger.log("Set", "Closing settings");
        _scrimEasing = Theming.panelCloseEasing;
        isOpen = false;
    }

    function toggle() {
        isOpen ? close() : open();
    }

    MatusPanelAnimation {
        id: panelAnim

        isOpen: root.isOpen
        onCloseFinished: panelWindow.visible = false
    }

    PanelWindow {
        id: panelWindow

        visible: false
        color: "transparent"
        exclusiveZone: 0
        WlrLayershell.namespace: "matushell:settings"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: panelWindow.visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        Rectangle {
            anchors.fill: parent
            color: Theming.withAlpha(Theming.scrim, 0.5)
            opacity: root.isOpen ? 1 : 0
            layer.enabled: true

            MouseArea {
                anchors.fill: parent
                onClicked: root.close()
            }

            Rectangle {
                id: settingsPanel

                anchors.centerIn: parent
                anchors.verticalCenterOffset: panelAnim.panelOffsetY
                width: Math.min(parent.width - 80, 1000)
                height: Math.min(parent.height - 80, 660)
                color: Theming.surfaceContainer
                border.color: Theming.outlineVariant
                border.width: 1
                radius: Theming.radiusLg
                opacity: panelAnim.panelOpacity
                scale: panelAnim.panelScale
                transformOrigin: Item.Center
                Keys.onPressed: function(event) {
                    if (event.key === Qt.Key_Escape) {
                        root.close();
                        event.accepted = true;
                    }
                }

                Flickable {
                    id: flickable

                    anchors.fill: parent
                    anchors.leftMargin: 32
                    anchors.topMargin: 28
                    anchors.bottomMargin: 28
                    anchors.rightMargin: 8
                    contentWidth: contentColumn.width
                    contentHeight: contentColumn.implicitHeight
                    clip: true

                    Column {
                        id: contentColumn

                        width: flickable.width - 24
                        spacing: Theming.spacingMd

                        Column {
                            width: parent.width
                            spacing: Theming.spacingSm

                            Text {
                                text: "Settings"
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

                        TooltipSettings {
                            width: parent.width
                        }

                        AnimationSettings {
                            width: parent.width
                        }

                        Column {
                            width: parent.width
                            spacing: Theming.spacing

                            Text {
                                text: "Control Center"
                                color: Theming.primary
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSize
                                font.bold: true
                            }

                        }

                        NightLightSettings {
                            width: parent.width
                        }

                        WeatherSettings {
                            width: parent.width
                        }

                    }

                    ScrollBar.vertical: ScrollBar {
                        id: scrollBar

                        active: flickable.moving || flickable.contentHeight > flickable.height
                        policy: ScrollBar.AsNeeded
                        implicitWidth: 10
                        visible: flickable.contentHeight > flickable.height

                        contentItem: Rectangle {
                            radius: 5
                            color: Theming.outlineVariant
                            opacity: scrollBar.active ? 0.7 : 0

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Theming.animDurationShort
                                }

                            }

                        }

                    }

                }

            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Theming.animDurationPanel
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root._scrimEasing
                }

            }

        }

    }

}
