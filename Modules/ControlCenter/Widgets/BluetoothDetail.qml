import "../../../Services" as MatusServices
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    anchors.fill: parent
    radius: Theming.radius
    color: Theming.surfaceContainerHigh
    border.color: Theming.outlineVariant
    border.width: 1
    clip: true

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
            text: btContextMenu.currentDevice && MatusServices.MatusBluetoothService.isDeviceConnected(btContextMenu.currentDevice.address) ? "Disconnect" : "Connect"
            onTriggered: {
                if (!btContextMenu.currentDevice)
                    return ;

                if (MatusServices.MatusBluetoothService.isDeviceConnected(btContextMenu.currentDevice.address))
                    MatusServices.MatusBluetoothService.disconnectDevice(btContextMenu.currentDevice);
                else
                    MatusServices.MatusBluetoothService.connectDevice(btContextMenu.currentDevice);
            }

            contentItem: Text {
                text: btConnectDisconnectItem.text
                color: btContextMenu.currentDevice && MatusServices.MatusBluetoothService.isDeviceConnected(btContextMenu.currentDevice.address) ? Theming.error : Theming.surfaceOn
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

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingSm

        RowLayout {
            Layout.fillWidth: true
            Layout.preferredHeight: 30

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

        Flickable {
            id: devicesFlickable

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: devicesColumn.implicitHeight
            clip: true
            interactive: contentHeight > height

            Column {
                id: devicesColumn

                width: parent.width
                spacing: Theming.spacingSm

                Column {
                    id: pairedSection

                    visible: pairedRepeater.count > 0
                    width: parent.width
                    spacing: 8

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

                        model: MatusServices.MatusBluetoothService.pairedDevices

                        delegate: Rectangle {
                            required property var modelData
                            readonly property bool isConn: MatusServices.MatusBluetoothService.isDeviceConnected(modelData.address)
                            readonly property bool isBusy: MatusServices.MatusBluetoothService.connectingDeviceAddress === modelData.address

                            width: pairedSection.width
                            height: 52
                            radius: Theming.radius
                            color: deviceMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.surface
                            border.color: isConn ? Theming.primary : Theming.outlineVariant
                            border.width: isConn ? 2 : 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: Theming.spacingMd
                                spacing: Theming.spacingSm

                                Text {
                                    text: MatusServices.MatusBluetoothService.getDeviceIcon(modelData)
                                    color: isConn ? Theming.primary : Theming.surfaceOn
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
                                        font.bold: isConn
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: {
                                            if (isBusy) {
                                                const s = MatusServices.MatusBluetoothService.connectionStatus;
                                                if (s === "pairing")
                                                    return "Pairing...";

                                                if (s === "trusting")
                                                    return "Trusting...";

                                                if (s === "connecting" || s === "disconnecting")
                                                    return "Connecting...";

                                            }
                                            return isConn ? "Connected" : "Paired";
                                        }
                                        color: isBusy ? Theming.primary : (isConn ? Theming.primary : Theming.surfaceVariantOn)
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSm - 2
                                    }

                                }

                                Text {
                                    visible: isBusy
                                    text: "sync"
                                    color: Theming.primary
                                    font.family: Theming.fontFamilyIcon
                                    font.pixelSize: 16
                                    Layout.alignment: Qt.AlignVCenter

                                    RotationAnimator on rotation {
                                        running: isBusy
                                        loops: Animation.Infinite
                                        from: 0
                                        to: 360
                                        duration: 1000
                                    }

                                }

                                Text {
                                    visible: isConn && !isBusy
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
                                cursorShape: MatusServices.MatusBluetoothService.connectingDevice !== "" ? Qt.BusyCursor : Qt.PointingHandCursor
                                enabled: MatusServices.MatusBluetoothService.connectingDevice === ""
                                onClicked: {
                                    if (isConn)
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
                    spacing: 8

                    Text {
                        text: "Available Devices"
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                        font.bold: true
                    }

                    Repeater {
                        id: availableRepeater

                        model: MatusServices.MatusBluetoothService.availableDevices

                        delegate: Rectangle {
                            required property var modelData

                            width: availableSection.width
                            height: 52
                            radius: Theming.radius
                            color: availMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.surface
                            border.color: Theming.outlineVariant
                            border.width: 1

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: Theming.spacingMd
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
                                cursorShape: MatusServices.MatusBluetoothService.connectingDevice !== "" ? Qt.BusyCursor : Qt.PointingHandCursor
                                enabled: MatusServices.MatusBluetoothService.connectingDevice === ""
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
                    visible: MatusServices.MatusBluetoothService.btEnabled && !MatusServices.MatusBluetoothService.discovering && pairedRepeater.count === 0 && availableRepeater.count === 0
                    width: parent.width
                    height: visible ? devicesFlickable.height : 0

                    Column {
                        anchors.centerIn: parent
                        spacing: Theming.spacingMd

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "bluetooth"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: 36
                            opacity: 0.6
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "No devices found"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
                            opacity: 0.9
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Tap Scan to find nearby devices"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm - 2
                            opacity: 0.7
                        }

                    }

                }

                Rectangle {
                    id: btConnectionStateBar

                    readonly property bool _isError: {
                        const s = MatusServices.MatusBluetoothService.connectionStatus;
                        return s === "failed";
                    }

                    visible: {
                        const s = MatusServices.MatusBluetoothService.connectionStatus;
                        return s !== "" && MatusServices.MatusBluetoothService.btEnabled;
                    }
                    width: parent.width
                    height: btConnectingRow.height + Theming.spacingSm
                    radius: Theming.radius
                    color: _isError ? Qt.rgba(Theming.error.r, Theming.error.g, Theming.error.b, 0.1) : Qt.rgba(Theming.primary.r, Theming.primary.g, Theming.primary.b, 0.1)
                    border.width: 1
                    border.color: _isError ? Theming.error : Theming.primary
                    opacity: 0
                    onVisibleChanged: {
                        opacity = visible ? 1 : 0;
                    }

                    Row {
                        id: btConnectingRow

                        anchors.centerIn: parent
                        spacing: Theming.spacingSm

                        Text {
                            text: btConnectionStateBar._isError ? "error" : "sync"
                            color: btConnectionStateBar._isError ? Theming.error : Theming.primary
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: 16
                            anchors.verticalCenter: parent.verticalCenter

                            RotationAnimator on rotation {
                                running: MatusServices.MatusBluetoothService.connectionStatus !== "" && !btConnectionStateBar._isError
                                loops: Animation.Infinite
                                from: 0
                                to: 360
                                duration: 1000
                            }

                        }

                        Text {
                            text: {
                                const status = MatusServices.MatusBluetoothService.connectionStatus;
                                const device = MatusServices.MatusBluetoothService.connectingDevice;
                                if (status === "pairing")
                                    return "Pairing with " + device + "...";

                                if (status === "trusting")
                                    return "Trusting " + device + "...";

                                if (status === "connecting")
                                    return "Connecting to " + device + "...";

                                if (status === "disconnecting")
                                    return "Disconnecting...";

                                if (status === "connected")
                                    return "Connected to " + device;

                                if (status === "disconnected")
                                    return "Disconnected";

                                if (status === "failed")
                                    return "Connection failed";

                                return "";
                            }
                            color: btConnectionStateBar._isError ? Theming.error : Theming.primary
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
                            anchors.verticalCenter: parent.verticalCenter
                        }

                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theming.animDurationMedium
                        }

                    }

                }

                Item {
                    visible: !MatusServices.MatusBluetoothService.btEnabled
                    width: parent.width
                    height: visible ? devicesFlickable.height : 0

                    Column {
                        anchors.centerIn: parent
                        spacing: Theming.spacingMd

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "bluetooth_disabled"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: 36
                            opacity: 0.6
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Bluetooth is off"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
                            opacity: 0.9
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Turn Bluetooth on to scan"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm - 2
                            opacity: 0.7
                        }

                    }

                }

            }

        }

    }

}
