import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Components
import qs.Core
import qs.Services

Item {
    id: root

    property var barWindow: null
    property bool isOpen: false
    property var _scrimEasing: Theming.animEasingEmphasizedDecel

    function open() {
        if (!barWindow)
            return ;

        const screen = barWindow.screen;
        if (!screen)
            return ;

        MatusLogger.log("Set", "Opening settings");
        _scrimEasing = Theming.animEasingEmphasizedDecel;
        panelWindow.screen = screen;
        panelWindow.visible = true;
        isOpen = true;
    }

    function close() {
        MatusLogger.log("Set", "Closing settings");
        _scrimEasing = Theming.animEasingEmphasizedAccel;
        isOpen = false;
    }

    function toggle() {
        isOpen ? close() : open();
    }

    Component.onCompleted: {
        panelWindow.visible = true;
        Qt.callLater(() => {
            panelWindow.visible = false;
        });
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

                Column {
                    id: contentColumn

                    anchors.fill: parent
                    anchors.margins: 24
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

                    Column {
                        width: parent.width
                        spacing: Theming.spacing

                        Text {
                            text: "Tooltips"
                            color: Theming.primary
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSize
                            font.bold: true
                        }

                        Rectangle {
                            id: tooltipToggle

                            width: parent.width
                            height: 48
                            radius: Theming.radius
                            color: Theming.surfaceContainerHigh
                            border.color: Theming.outlineVariant
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: Theming.spacingMd
                                spacing: Theming.spacingMd

                                Rectangle {
                                    Layout.alignment: Qt.AlignVCenter
                                    width: 32
                                    height: 32
                                    radius: 16
                                    color: MatusConfig.tooltipClickToShow ? Theming.primaryContainer : Theming.surfaceContainerHighest

                                    Text {
                                        anchors.centerIn: parent
                                        text: "ads_click"
                                        color: MatusConfig.tooltipClickToShow ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                                        font.family: Theming.fontFamilyIcon
                                        font.pixelSize: 16
                                    }

                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 1

                                    Text {
                                        text: "Click to show"
                                        color: Theming.surfaceOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSize
                                        font.bold: true
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: "Show tooltips on click instead of hover"
                                        color: Theming.surfaceVariantOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSm
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                }

                                Rectangle {
                                    Layout.alignment: Qt.AlignVCenter
                                    width: 44
                                    height: 24
                                    radius: 12
                                    color: MatusConfig.tooltipClickToShow ? Theming.primary : Theming.outlineVariant

                                    Rectangle {
                                        width: 18
                                        height: 18
                                        radius: 9
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: MatusConfig.tooltipClickToShow ? (parent.width - width - 3) : 3
                                        color: MatusConfig.tooltipClickToShow ? Theming.primaryOn : Theming.surfaceOn

                                        Behavior on x {
                                            NumberAnimation {
                                                duration: 120
                                            }

                                        }

                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: {
                                            MatusConfig.tooltipClickToShow = !MatusConfig.tooltipClickToShow;
                                            MatusLogger.log("Set", "Tooltip click mode: " + MatusConfig.tooltipClickToShow);
                                        }
                                    }

                                }

                            }

                            MouseArea {
                                anchors.fill: parent
                                z: -1
                                onClicked: {
                                    MatusConfig.tooltipClickToShow = !MatusConfig.tooltipClickToShow;
                                    MatusLogger.log("Set", "Tooltip click mode: " + MatusConfig.tooltipClickToShow);
                                }
                            }

                        }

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

                        Rectangle {
                            id: simultaneousExpandToggle

                            width: parent.width
                            height: 48
                            radius: Theming.radius
                            color: Theming.surfaceContainerHigh
                            border.color: Theming.outlineVariant
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: Theming.spacingMd
                                spacing: Theming.spacingMd

                                Rectangle {
                                    Layout.alignment: Qt.AlignVCenter
                                    width: 32
                                    height: 32
                                    radius: 16
                                    color: MatusConfig.ccSimultaneousExpand ? Theming.primaryContainer : Theming.surfaceContainerHighest

                                    Text {
                                        anchors.centerIn: parent
                                        text: "expand"
                                        color: MatusConfig.ccSimultaneousExpand ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                                        font.family: Theming.fontFamilyIcon
                                        font.pixelSize: 16
                                    }

                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 1

                                    Text {
                                        text: "Expand multiple panels"
                                        color: Theming.surfaceOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSize
                                        font.bold: true
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: "Allow network and bluetooth details open at the same time"
                                        color: Theming.surfaceVariantOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSm
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                }

                                Rectangle {
                                    Layout.alignment: Qt.AlignVCenter
                                    width: 44
                                    height: 24
                                    radius: 12
                                    color: MatusConfig.ccSimultaneousExpand ? Theming.primary : Theming.outlineVariant

                                    Rectangle {
                                        width: 18
                                        height: 18
                                        radius: 9
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: MatusConfig.ccSimultaneousExpand ? (parent.width - width - 3) : 3
                                        color: MatusConfig.ccSimultaneousExpand ? Theming.primaryOn : Theming.surfaceOn

                                        Behavior on x {
                                            NumberAnimation {
                                                duration: 120
                                            }

                                        }

                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        onClicked: {
                                            MatusConfig.ccSimultaneousExpand = !MatusConfig.ccSimultaneousExpand;
                                            MatusLogger.log("Set", "Simultaneous expand: " + MatusConfig.ccSimultaneousExpand);
                                        }
                                    }

                                }

                            }

                            MouseArea {
                                anchors.fill: parent
                                z: -1
                                onClicked: {
                                    MatusConfig.ccSimultaneousExpand = !MatusConfig.ccSimultaneousExpand;
                                    MatusLogger.log("Set", "Simultaneous expand: " + MatusConfig.ccSimultaneousExpand);
                                }
                            }

                        }

                    }

                    Column {
                        width: parent.width
                        spacing: Theming.spacing

                        Text {
                            text: "Weather"
                            color: Theming.primary
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSize
                            font.bold: true
                        }

                        Rectangle {
                            width: parent.width
                            height: 48
                            radius: Theming.radius
                            color: Theming.surfaceContainerHigh
                            border.color: Theming.outlineVariant
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: Theming.spacingMd
                                spacing: Theming.spacingMd

                                Rectangle {
                                    Layout.alignment: Qt.AlignVCenter
                                    width: 32
                                    height: 32
                                    radius: 16
                                    color: Theming.primaryContainer

                                    Text {
                                        anchors.centerIn: parent
                                        text: "location_on"
                                        color: Theming.primaryContainerOn
                                        font.family: Theming.fontFamilyIcon
                                        font.pixelSize: 16
                                    }

                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.alignment: Qt.AlignVCenter
                                    spacing: 1

                                    Text {
                                        text: "Weather location"
                                        color: Theming.surfaceOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSize
                                        font.bold: true
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: "Leave empty to auto-detect, or enter a city name"
                                        color: Theming.surfaceVariantOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSm
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                }

                                Rectangle {
                                    Layout.alignment: Qt.AlignVCenter
                                    Layout.fillWidth: false
                                    implicitWidth: 140
                                    height: 28
                                    radius: Theming.radiusSm
                                    color: Theming.surfaceContainerHighest
                                    border.color: Theming.outlineVariant
                                    border.width: 1

                                    TextInput {
                                        id: locationInput

                                        anchors.fill: parent
                                        anchors.leftMargin: Theming.spacingSm
                                        anchors.rightMargin: Theming.spacingSm
                                        anchors.verticalCenter: parent.verticalCenter
                                        color: Theming.surfaceOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSm
                                        verticalAlignment: Text.AlignVCenter
                                        clip: true
                                        text: MatusConfig.weatherLocation
                                        onAccepted: {
                                            MatusConfig.weatherLocation = text.trim();
                                            MatusWeatherService._fetchWeather();
                                            MatusLogger.log("Set", "Weather location: " + MatusConfig.weatherLocation);
                                        }
                                        onActiveFocusChanged: {
                                            if (!activeFocus && text !== MatusConfig.weatherLocation) {
                                                MatusConfig.weatherLocation = text.trim();
                                                MatusWeatherService._fetchWeather();
                                                MatusLogger.log("Set", "Weather location: " + MatusConfig.weatherLocation);
                                            }
                                        }
                                        Keys.onReturnPressed: {
                                            MatusConfig.weatherLocation = text.trim();
                                            MatusWeatherService._fetchWeather();
                                            locationInput.focus = false;
                                            MatusLogger.log("Set", "Weather location: " + MatusConfig.weatherLocation);
                                        }
                                        Keys.onEnterPressed: {
                                            MatusConfig.weatherLocation = text.trim();
                                            MatusWeatherService._fetchWeather();
                                            locationInput.focus = false;
                                            MatusLogger.log("Set", "Weather location: " + MatusConfig.weatherLocation);
                                        }
                                    }

                                }

                            }

                        }

                    }

                }

            }

            Behavior on opacity {
                NumberAnimation {
                    duration: Theming.animDurationMedium
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: root._scrimEasing
                }

            }

        }

    }

}
