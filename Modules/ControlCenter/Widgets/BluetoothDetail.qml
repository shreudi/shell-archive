import "../../../Services" as MatusServices
import "../"
import QtQuick
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property var barWindow: null
    property var _pendingForgetModelData: null

    function showConfirmPopup(title, subtitle, description, btnLabel) {
        confirmPopup.show(title, subtitle, description, btnLabel);
    }

    anchors.fill: parent
    // No background — the outer bubble Rectangle in ConnectivitySection
    // provides the single rounded background that stretches as we expand.
    color: "transparent"
    clip: true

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
                // Fixed compact height — pill-shaped scan button
                height: 28
                radius: Theming.radiusPill
                color: scanMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.surfaceContainer

                Row {
                    anchors.centerIn: parent
                    spacing: Theming.spacingSm

                    Text {
                        text: MatusServices.MatusBluetoothService.discovering ? "stop" : "bluetooth_searching"
                        color: Theming.primary
                        font.family: Theming.fontFamilyIcon
                        font.pixelSize: Theming.fontSize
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
                    spacing: Theming.spacing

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

                            // Taller row for rich content (icons, status, actions)
                            width: pairedSection.width
                            height: 52
                            radius: Theming.radius
                            color: isConn ? Theming.primaryContainer : (deviceMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.surface)

                            Rectangle {
                                anchors.fill: parent
                                radius: parent.radius
                                visible: isConn && deviceMouseArea.containsMouse
                                color: Qt.rgba(Theming.primary.r, Theming.primary.g, Theming.primary.b, Theming.opacityHover)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: Theming.spacingMd
                                spacing: Theming.spacingSm

                                Text {
                                    text: MatusServices.MatusBluetoothService.getDeviceIcon(modelData)
                                    color: isConn ? Theming.primary : Theming.surfaceOn
                                    font.family: Theming.fontFamilyIcon
                                    font.pixelSize: Theming.iconSize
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
                                        font.pixelSize: Theming.fontSizeSm
                                    }

                                }

                                Text {
                                    visible: isBusy
                                    text: "sync"
                                    color: Theming.primary
                                    font.family: Theming.fontFamilyIcon
                                    font.pixelSize: Theming.iconSizeSm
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
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Text {
                                    visible: isConn && !isBusy
                                    text: "link_off"
                                    color: btDisconnectMA.containsMouse ? Theming.error : Theming.surfaceVariantOn
                                    font.family: Theming.fontFamilyIcon
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter

                                    MouseArea {
                                        id: btDisconnectMA

                                        anchors.fill: parent
                                        anchors.margins: -4
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: function(mouse) {
                                            mouse.accepted = true;
                                            MatusLogger.log("BtDetail", "Disconnect: " + modelData.name);
                                            MatusServices.MatusBluetoothService.disconnectDevice(modelData);
                                        }
                                    }

                                }

                                Text {
                                    visible: !isConn && !isBusy
                                    text: "delete"
                                    color: btForgetMA.containsMouse ? Theming.error : Theming.surfaceVariantOn
                                    font.family: Theming.fontFamilyIcon
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter

                                    MouseArea {
                                        id: btForgetMA

                                        anchors.fill: parent
                                        anchors.margins: -4
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: function(mouse) {
                                            mouse.accepted = true;
                                            const deviceName = modelData.name || modelData.deviceName || "Unknown Device";
                                            root.showConfirmPopup("Forget Device?", deviceName, "You will need to pair again to use this device.", "Forget");
                                            root._pendingForgetModelData = modelData;
                                        }
                                    }

                                }

                            }

                            MouseArea {
                                id: deviceMouseArea

                                z: -1
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: !isConn && !isBusy ? Qt.PointingHandCursor : Qt.ArrowCursor
                                enabled: !isConn && !isBusy
                                onClicked: {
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
                    spacing: Theming.spacing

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

                            // Taller row for rich content (icons, status, actions)
                            width: availableSection.width
                            height: 52
                            radius: Theming.radius
                            color: availMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.surface

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: Theming.spacingMd
                                spacing: Theming.spacingSm

                                Text {
                                    text: MatusServices.MatusBluetoothService.getDeviceIcon(modelData)
                                    color: Theming.surfaceOn
                                    font.family: Theming.fontFamilyIcon
                                    font.pixelSize: Theming.iconSize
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
                                        font.pixelSize: Theming.fontSizeSm
                                    }

                                }

                                Text {
                                    text: "add_circle_outline"
                                    color: Theming.primary
                                    font.family: Theming.fontFamilyIcon
                                    font.pixelSize: Theming.iconSizeSm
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
                            font.pixelSize: Theming.iconSize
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
                            font.pixelSize: Theming.iconSizeXl
                            opacity: Theming.opacityHint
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
                            font.pixelSize: Theming.fontSizeSm
                            opacity: Theming.opacitySecondary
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
                    color: Theming.withAlpha(Theming.scrim, Theming.opacityScrim)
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
                            font.pixelSize: Theming.iconSizeSm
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
                            duration: Theming.plainDurationMedium1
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
                            font.pixelSize: Theming.iconSizeXl
                            opacity: Theming.opacityHint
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
                            font.pixelSize: Theming.fontSizeSm
                            opacity: Theming.opacitySecondary
                        }

                    }

                }

            }

        }

    }

    ConfirmActionPopup {
        id: confirmPopup

        barWindow: root.barWindow
        onConfirmed: {
            if (root._pendingForgetModelData) {
                MatusLogger.log("BtDetail", "Forget: " + root._pendingForgetModelData.name);
                MatusServices.MatusBluetoothService.unpairDevice(root._pendingForgetModelData);
                root._pendingForgetModelData = null;
            }
        }
    }

}
