import "../../../Services" as MatusServices
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell.Bluetooth
import qs.Core

Rectangle {
    id: root

    implicitHeight: contentColumn.height + Theming.spacingMd * 2
    radius: Theming.radius
    color: Theming.surfaceContainerHigh
    border.color: Theming.outlineVariant
    border.width: 1

    Menu {
        id: btContextMenu

        property var currentDevice: null

        width: 160
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        onClosed: {
            currentDevice = null;
        }

        MenuItem {
            id: btConnectDisconnectItem

            height: 36
            text: btContextMenu.currentDevice && btContextMenu.currentDevice.connected ? "Disconnect" : "Connect"
            onTriggered: {
                if (!btContextMenu.currentDevice)
                    return ;

                if (btContextMenu.currentDevice.connected)
                    MatusServices.MatusBluetoothService.disconnectDevice(btContextMenu.currentDevice);
                else
                    MatusServices.MatusBluetoothService.connectDevice(btContextMenu.currentDevice);
            }

            contentItem: Text {
                text: btConnectDisconnectItem.text
                color: btContextMenu.currentDevice && btContextMenu.currentDevice.connected ? Theming.error : Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                leftPadding: Theming.spacingSm
                verticalAlignment: Text.AlignVCenter
            }

            background: Rectangle {
                color: btConnectDisconnectItem.hovered ? Theming.surfaceContainerHighest : "transparent"
                radius: Theming.radius / 2
            }

        }

        MenuItem {
            id: btForgetItem

            height: 36
            text: "Forget Device"
            onTriggered: {
                if (btContextMenu.currentDevice)
                    MatusServices.MatusBluetoothService.unpairDevice(btContextMenu.currentDevice);

            }

            contentItem: Text {
                text: btForgetItem.text
                color: Theming.error
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                leftPadding: Theming.spacingSm
                verticalAlignment: Text.AlignVCenter
            }

            background: Rectangle {
                color: btForgetItem.hovered ? Qt.rgba(Theming.error.r, Theming.error.g, Theming.error.b, 0.1) : "transparent"
                radius: Theming.radius / 2
            }

        }

        background: Rectangle {
            color: Theming.surfaceContainer
            radius: Theming.radius
            border.width: 1
            border.color: Theming.outlineVariant
        }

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
                text: "Bluetooth Devices"
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
                font.bold: true
                Layout.fillWidth: true
            }

            Rectangle {
                id: scanButton

                visible: MatusServices.MatusBluetoothService.btEnabled
                Layout.alignment: Qt.AlignVCenter
                Layout.preferredWidth: 96
                Layout.minimumWidth: 80
                height: 28
                radius: Theming.radiusPill
                color: scanMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.surfaceContainer
                border.color: Theming.outlineVariant
                border.width: 1

                Row {
                    anchors.centerIn: parent
                    spacing: 4

                    Text {
                        text: MatusServices.MatusBluetoothService.discovering ? "stop" : "bluetooth_searching"
                        color: Theming.primary
                        font.family: Theming.fontFamilyIcon
                        font.pixelSize: 14
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: MatusServices.MatusBluetoothService.discovering ? "Stop" : "Scan"
                        color: Theming.primary
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                        font.bold: true
                        anchors.verticalCenter: parent.verticalCenter
                    }

                }

                MouseArea {
                    id: scanMouseArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: MatusServices.MatusBluetoothService.toggleDiscovery()
                }

            }

        }

        Column {
            id: pairedSection

            visible: pairedRepeater.count > 0
            width: parent.width
            spacing: 4

            Text {
                text: "Paired Devices"
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                font.bold: true
                visible: pairedRepeater.count > 0
            }

            Repeater {
                id: pairedRepeater

                model: {
                    const devs = MatusServices.MatusBluetoothService.pairedDevices;
                    if (!devs)
                        return [];

                    return devs.slice().sort((a, b) => {
                        if (a.connected !== b.connected)
                            return a.connected ? -1 : 1;

                        return (b.signalStrength || 0) - (a.signalStrength || 0);
                    });
                }

                delegate: Rectangle {
                    required property var modelData

                    width: pairedSection.width
                    height: 48
                    radius: Theming.radius
                    color: deviceMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.surface
                    border.color: modelData.connected ? Theming.primary : Theming.outlineVariant
                    border.width: modelData.connected ? 2 : 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theming.spacingSm
                        anchors.rightMargin: Theming.spacingSm
                        spacing: Theming.spacingSm

                        Text {
                            text: MatusServices.MatusBluetoothService.getDeviceIcon(modelData)
                            color: modelData.connected ? Theming.primary : Theming.surfaceOn
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: 18
                            Layout.alignment: Qt.AlignVCenter
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                text: modelData.name || modelData.deviceName || "Unknown Device"
                                color: Theming.surfaceOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSm
                                font.bold: modelData.connected
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Text {
                                text: modelData.connected ? "Connected" : "Paired"
                                color: modelData.connected ? Theming.primary : Theming.surfaceVariantOn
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
                            id: btOptionsButton

                            text: "more_vert"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: 16
                            Layout.alignment: Qt.AlignVCenter

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -8
                                cursorShape: Qt.PointingHandCursor
                                onClicked: function(mouse) {
                                    mouse.accepted = true;
                                    btContextMenu.currentDevice = modelData;
                                    const pos = mapToItem(null, width, height);
                                    btContextMenu.popup();
                                    btContextMenu.x = pos.x - btContextMenu.width + width;
                                    btContextMenu.y = pos.y;
                                }
                            }

                        }

                    }

                    MouseArea {
                        id: deviceMouseArea

                        anchors.fill: parent
                        anchors.rightMargin: btOptionsButton.width + 16
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modelData.connected)
                                MatusServices.MatusBluetoothService.disconnectDevice(modelData);
                            else
                                MatusServices.MatusBluetoothService.connectDevice(modelData);
                        }
                    }

                }

            }

        }

        Rectangle {
            visible: pairedSection.visible && availableSection.visible
            width: parent.width
            height: 1
            color: Theming.outlineVariant
        }

        Column {
            id: availableSection

            visible: MatusServices.MatusBluetoothService.discovering && availableRepeater.count > 0
            width: parent.width
            spacing: 4

            Text {
                text: "Available Devices"
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                font.bold: true
            }

            Repeater {
                id: availableRepeater

                model: {
                    const devs = MatusServices.MatusBluetoothService.availableDevices;
                    if (!devs)
                        return [];

                    return devs.slice().sort((a, b) => {
                        return (b.signalStrength || 0) - (a.signalStrength || 0);
                    });
                }

                delegate: Rectangle {
                    required property var modelData

                    width: availableSection.width
                    height: 48
                    radius: Theming.radius
                    color: availMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.surface
                    border.color: Theming.outlineVariant
                    border.width: 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theming.spacingSm
                        anchors.rightMargin: Theming.spacingSm
                        spacing: Theming.spacingSm

                        Text {
                            text: MatusServices.MatusBluetoothService.getDeviceIcon(modelData)
                            color: Theming.surfaceOn
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: 18
                            Layout.alignment: Qt.AlignVCenter
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                text: modelData.name || modelData.deviceName || "Unknown Device"
                                color: Theming.surfaceOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSm
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Text {
                                text: MatusServices.MatusBluetoothService.getSignalStrength(modelData)
                                color: Theming.surfaceVariantOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSm - 2
                            }

                        }

                        Text {
                            text: "add_circle_outline"
                            color: Theming.primary
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: 16
                            Layout.alignment: Qt.AlignVCenter
                        }

                    }

                    MouseArea {
                        id: availMouseArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: MatusServices.MatusBluetoothService.pairDevice(modelData)
                    }

                }

            }

        }

        Item {
            visible: MatusServices.MatusBluetoothService.discovering && availableRepeater.count === 0 && pairedRepeater.count === 0
            width: parent.width
            height: 60

            Row {
                anchors.centerIn: parent
                spacing: Theming.spacingSm

                Text {
                    text: "sync"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: 18
                    opacity: 0.5

                    RotationAnimator on rotation {
                        running: parent.visible
                        loops: Animation.Infinite
                        from: 0
                        to: 360
                        duration: 1500
                    }

                }

                Text {
                    text: "Scanning..."
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                    anchors.verticalCenter: parent.verticalCenter
                }

            }

        }

        Item {
            visible: !MatusServices.MatusBluetoothService.btEnabled
            width: parent.width
            height: 60

            Text {
                anchors.centerIn: parent
                text: "Bluetooth is off"
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
            }

        }

    }

}
