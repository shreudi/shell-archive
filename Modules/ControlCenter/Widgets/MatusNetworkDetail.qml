import "../../../Services" as MatusServices
import QtQuick
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property var barWindow: null

    function showPasswordPopup(targetSsid) {
        if (!wifiPasswordPopupLoader.item)
            return ;

        wifiPasswordPopupLoader.item.show(targetSsid);
    }

    implicitHeight: contentColumn.height + Theming.spacingMd * 2
    radius: Theming.radius
    color: Theming.surfaceContainerHigh
    border.color: Theming.outlineVariant
    border.width: 1
    Component.onCompleted: {
        MatusServices.MatusNetworkService.addRef();
    }
    Component.onDestruction: {
        MatusServices.MatusNetworkService.removeRef();
    }

    Column {
        id: contentColumn

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingSm

        RowLayout {
            width: parent.width

            Text {
                text: "Wi-Fi Networks"
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
                font.bold: true
                Layout.fillWidth: true
            }

            Rectangle {
                visible: MatusServices.MatusNetworkService.isScanning
                width: 20
                height: 20
                radius: 10
                color: "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "sync"
                    color: Theming.primary
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: 16

                    RotationAnimator on rotation {
                        running: MatusServices.MatusNetworkService.isScanning
                        loops: Animation.Infinite
                        from: 0
                        to: 360
                        duration: 1000
                    }

                }

            }

            Text {
                text: "refresh"
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamilyIcon
                font.pixelSize: 16
                Layout.alignment: Qt.AlignVCenter

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: MatusServices.MatusNetworkService.scanWifi()
                }

            }

        }

        Item {
            width: parent.width
            height: wifiOffView.visible ? wifiOffView.height : (networkList.height > 0 ? networkList.height : emptyView.height)

            Column {
                id: wifiOffView

                visible: !MatusServices.MatusNetworkService.wifiEnabled
                width: parent.width
                spacing: Theming.spacingMd

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "signal_wifi_off"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: 32
                    opacity: 0.5
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Wi-Fi is off"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                }

            }

            Column {
                id: emptyView

                visible: MatusServices.MatusNetworkService.wifiEnabled && networkList.count === 0 && !MatusServices.MatusNetworkService.isScanning
                width: parent.width

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "No networks found"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                }

            }

            ListView {
                id: networkList

                visible: MatusServices.MatusNetworkService.wifiEnabled && count > 0
                width: parent.width
                height: Math.min(contentHeight, 280)
                clip: true
                spacing: 4
                model: MatusServices.MatusNetworkService.wifiNetworks

                delegate: Rectangle {
                    required property var modelData

                    width: networkList.width
                    height: 44
                    radius: Theming.radius
                    color: networkMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.surface
                    border.color: modelData.connected ? Theming.primary : Theming.outlineVariant
                    border.width: modelData.connected ? 2 : 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theming.spacingSm
                        anchors.rightMargin: Theming.spacingSm
                        spacing: Theming.spacingSm

                        Text {
                            text: {
                                const sig = modelData.signal;
                                if (sig >= 50)
                                    return "network_wifi";

                                if (sig >= 25)
                                    return "network_wifi_2_bar";

                                return "network_wifi_1_bar";
                            }
                            color: modelData.connected ? Theming.primary : Theming.surfaceOn
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: 18
                            Layout.alignment: Qt.AlignVCenter
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                text: modelData.ssid
                                color: Theming.surfaceOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSm
                                font.bold: modelData.connected
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Text {
                                text: (modelData.connected ? "Connected" : (modelData.secured ? "Secured" : "Open")) + " \u2022 " + modelData.signal + "%"
                                color: Theming.surfaceVariantOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSm - 2
                            }

                        }

                        Text {
                            visible: modelData.connected
                            text: "check_circle"
                            color: Theming.primary
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: 16
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            visible: !modelData.connected
                            text: "settings_ethernet"
                            color: Theming.primary
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: 16
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            visible: modelData.connected
                            text: "link_off"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: 14
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            visible: modelData.secured && !modelData.connected
                            text: "lock"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: 14
                            Layout.alignment: Qt.AlignVCenter
                        }

                    }

                    MouseArea {
                        id: networkMouseArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.connected)
                                MatusServices.MatusNetworkService.disconnectWifi();
                            else
                                MatusServices.MatusNetworkService.connectToWifi(modelData.ssid);
                        }
                    }

                }

            }

        }

    }

    Loader {
        id: wifiPasswordPopupLoader

        active: true
        source: "MatusWifiPasswordPopup.qml"
        onLoaded: {
            if (item)
                item.barWindow = root.barWindow;

        }
    }

    Binding {
        target: wifiPasswordPopupLoader.item
        property: "barWindow"
        value: root.barWindow
        when: wifiPasswordPopupLoader.item !== null
    }

    Connections {
        function onPasswordRequired(ssid) {
            root.showPasswordPopup(ssid);
        }

        target: MatusServices.MatusNetworkService
    }

}
