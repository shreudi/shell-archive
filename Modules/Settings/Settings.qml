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

    function open() {
        if (!barWindow)
            return ;

        const screen = barWindow.screen;
        if (!screen)
            return ;

        MatusLogger.log("Set", "Opening settings");
        panelWindow.screen = screen;
        panelWindow.visible = true;
        isOpen = true;
    }

    function close() {
        MatusLogger.log("Set", "Closing settings");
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
            color: Theming.withAlpha(Theming.scrim, Theming.opacityScrimHeavy)
            opacity: root.isOpen ? 1 : 0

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
                color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.panelTransparency)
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

                MouseArea {
                    anchors.fill: parent
                    onClicked: function(event) {
                        event.accepted = true;
                    }
                }

                Flickable {
                    id: flickable

                    anchors.fill: parent
                    // Content area uses larger padding to give settings room to breathe.
                    // The right margin is reduced to tuck the scrollbar closer to the
                    // panel edge so it doesn't overlap with content.
                    anchors.leftMargin: Theming.spacingXl + Theming.spacingLg
                    anchors.topMargin: Theming.spacingXl + Theming.spacingLg
                    anchors.bottomMargin: Theming.spacingXl + Theming.spacingLg
                    anchors.rightMargin: Theming.spacingXl + Theming.spacingMd
                    contentWidth: contentColumn.width
                    contentHeight: contentColumn.implicitHeight
                    clip: true
                    flickableDirection: Flickable.VerticalFlick

                    Column {
                        id: contentColumn

                        // Subtract the scrollbar width from content so text doesn't run
                        // under it when scrolling.
                        width: flickable.width - scrollBar.implicitWidth
                        spacing: Theming.spacingLg

                        Column {
                            width: parent.width
                            spacing: Theming.spacingMd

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

                        ScalingSettings {
                            width: parent.width
                        }

                        TransparencySettings {
                            width: parent.width
                        }

                        BarSettings {
                            width: parent.width
                        }

                        WorkspaceSettings {
                            width: parent.width
                        }

                        TooltipSettings {
                            width: parent.width
                        }

                        AnimationSettings {
                            width: parent.width
                        }

                        NightLightSettings {
                            width: parent.width
                        }

                        WeatherSettings {
                            width: parent.width
                        }

                        IdleSettings {
                            width: parent.width
                        }

                        NotificationSettings {
                            width: parent.width
                        }

                        LauncherSettings {
                            width: parent.width
                        }

                    }

                    ScrollBar.vertical: ScrollBar {
                        id: scrollBar

                        active: flickable.moving || flickable.contentHeight > flickable.height
                        policy: ScrollBar.AsNeeded
                        implicitWidth: Theming.spacingMd
                        visible: flickable.contentHeight > flickable.height

                        contentItem: Rectangle {
                            radius: Theming.radiusHandle
                            color: Theming.outlineVariant
                            opacity: scrollBar.active ? Theming.opacitySecondary : 0

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Theming.plainDurationShort3
                                }

                            }

                        }

                    }

                }

            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Theming.motionDurationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }

            }

        }

    }

}
