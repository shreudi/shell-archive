pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services as MatusServices
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Visual
import qs.Modules.ControlCenter.Components

Rectangle {
    id: root

    property var barWindow: null
    property var _pendingForgetModelData: null

    function showConfirmPopup(title, subtitle, description, btnLabel) {
        if (!confirmPopupLoader.active) {
            confirmPopupLoader.active = true;
            Qt.callLater(() => {
                confirmPopupLoader.item.show(title, subtitle, description, btnLabel);
            });
        } else {
            confirmPopupLoader.item.show(title, subtitle, description, btnLabel);
        }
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
            Layout.minimumHeight: 20

            Text {
                text: "Bluetooth Devices"
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: Theming.fontAxesDemiBold
                Layout.fillWidth: true
            }

            MatusResetButton {
                id: scanButton

                Layout.alignment: Qt.AlignVCenter
                isModified: true
                showCursor: true
                iconName: "sync"
                spinning: MatusServices.MatusBluetoothService.discovering
                onClicked: {
                    if (MatusServices.MatusBluetoothService.btEnabled)
                        MatusServices.MatusBluetoothService.toggleDiscovery();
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
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesDemiBold
                        visible: pairedRepeater.count > 0
                    }

                    Repeater {
                        id: pairedRepeater

                        model: MatusServices.MatusBluetoothService.pairedDevices

                        delegate: Rectangle {
                            id: deviceRow

                            required property var modelData
                            readonly property bool isConn: MatusServices.MatusBluetoothService.isDeviceConnected(modelData.address)
                            readonly property bool isBusy: MatusServices.MatusBluetoothService.connectingDeviceAddress === modelData.address

                            // Taller row for rich content (icons, status, actions)
                            width: pairedSection.width
                            height: 52
                            radius: Theming.radius
                            color: isConn ? Theming.primaryContainer : (deviceMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency))

                            Rectangle {
                                anchors.fill: parent
                                radius: parent.radius
                                visible: deviceRow.isConn && deviceMouseArea.containsMouse
                                color: Theming.withAlpha(Theming.primaryContainerOn, Theming.opacityHover)
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: Theming.spacingMd
                                spacing: Theming.spacingSm

                                MatusIcon {
                                    text: MatusServices.MatusBluetoothService.getDeviceIcon(deviceRow.modelData)
                                    color: deviceRow.isConn ? Theming.primaryContainerOn : Theming.surfaceOn
                                    font.pixelSize: Theming.iconSize
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    Text {
                                        text: deviceRow.modelData.name || deviceRow.modelData.deviceName || "Unknown Device"
                                        color: Theming.surfaceOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeNormal
                                        font.variableAxes: deviceRow.isConn ? Theming.fontAxesMedium : Theming.fontAxesRegular
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: {
                                            if (deviceRow.isBusy) {
                                                const s = MatusServices.MatusBluetoothService.connectionStatus;
                                                if (s === "pairing")
                                                    return "Pairing...";

                                                if (s === "trusting")
                                                    return "Trusting...";

                                                if (s === "connecting" || s === "disconnecting")
                                                    return "Connecting...";
                                            }
                                            return deviceRow.isConn ? "Connected" : "Paired";
                                        }
                                        color: deviceRow.isBusy ? Theming.primary : (deviceRow.isConn ? Theming.primaryContainerOn : Theming.surfaceVariantOn)
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSmall
                                    }
                                }

                                MaterialLoadingIndicator {
                                    visible: deviceRow.isBusy
                                    loading: deviceRow.isBusy
                                    implicitSize: 26
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                MatusIcon {
                                    visible: deviceRow.isConn && !deviceRow.isBusy
                                    text: "check_circle"
                                    color: Theming.primaryContainerOn
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                MatusIcon {
                                    visible: deviceRow.isConn && !deviceRow.isBusy
                                    text: "link_off"
                                    color: btDisconnectMA.containsMouse ? Theming.error : Theming.surfaceVariantOn
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter

                                    MouseArea {
                                        id: btDisconnectMA

                                        anchors.fill: parent
                                        anchors.margins: -4
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: function (mouse) {
                                            mouse.accepted = true;
                                            MatusLogger.log("BtDetail", "Disconnect: " + deviceRow.modelData.name);
                                            MatusServices.MatusBluetoothService.disconnectDevice(deviceRow.modelData);
                                        }
                                    }
                                }

                                MatusIcon {
                                    visible: !deviceRow.isConn && !deviceRow.isBusy
                                    text: "delete"
                                    color: btForgetMA.containsMouse ? Theming.error : Theming.surfaceVariantOn
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter

                                    MouseArea {
                                        id: btForgetMA

                                        anchors.fill: parent
                                        anchors.margins: -4
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: function (mouse) {
                                            mouse.accepted = true;
                                            const deviceName = deviceRow.modelData.name || deviceRow.modelData.deviceName || "Unknown Device";
                                            root.showConfirmPopup("Forget Device?", deviceName, "You will need to pair again to use this device.", "Forget");
                                            root._pendingForgetModelData = deviceRow.modelData;
                                        }
                                    }
                                }
                            }

                            MouseArea {
                                id: deviceMouseArea

                                z: -1
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: !deviceRow.isConn && !deviceRow.isBusy ? Qt.PointingHandCursor : Qt.ArrowCursor
                                enabled: !deviceRow.isConn && !deviceRow.isBusy
                                onClicked: {
                                    MatusServices.MatusBluetoothService.connectDevice(deviceRow.modelData);
                                }
                            }
                        }
                    }
                }

                MatusDivider {
                    visible: pairedSection.visible && availableSection.visible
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
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesDemiBold
                    }

                    Repeater {
                        id: availableRepeater

                        model: MatusServices.MatusBluetoothService.availableDevices

                        delegate: Rectangle {
                            id: availRow

                            required property var modelData
                            readonly property bool isBusy: MatusServices.MatusBluetoothService.connectingDeviceAddress === modelData.address

                            // Taller row for rich content (icons, status, actions)
                            width: availableSection.width
                            height: 52
                            radius: Theming.radius
                            color: availMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: Theming.spacingMd
                                anchors.rightMargin: Theming.spacingMd
                                spacing: Theming.spacingSm

                                MatusIcon {
                                    text: MatusServices.MatusBluetoothService.getDeviceIcon(availRow.modelData)
                                    color: Theming.surfaceOn
                                    font.pixelSize: Theming.iconSize
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 0

                                    Text {
                                        text: availRow.modelData.name || availRow.modelData.deviceName || "Unknown Device"
                                        color: Theming.surfaceOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeNormal
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: MatusServices.MatusBluetoothService.getSignalStrength(availRow.modelData)
                                        color: Theming.surfaceVariantOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSmall
                                    }
                                }

                                MaterialLoadingIndicator {
                                    visible: availRow.isBusy
                                    loading: availRow.isBusy
                                    implicitSize: 26
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                MatusIcon {
                                    visible: !availRow.isBusy
                                    text: "add_circle_outline"
                                    color: Theming.primary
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
                                onClicked: MatusServices.MatusBluetoothService.pairDevice(availRow.modelData)
                            }
                        }
                    }
                }

                Item {
                    id: btScanningItem

                    visible: MatusServices.MatusBluetoothService.discovering && availableRepeater.count === 0 && pairedRepeater.count === 0
                    width: parent.width
                    height: visible ? devicesFlickable.height : 0

                    Column {
                        anchors.centerIn: parent
                        spacing: Theming.spacingMd

                        MaterialLoadingIndicator {
                            anchors.horizontalCenter: parent.horizontalCenter
                            implicitSize: 64
                            loading: btScanningItem.visible
                            visible: loading
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Scanning..."
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeNormal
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

                        MatusIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "bluetooth"
                            color: Theming.surfaceVariantOn
                            font.pixelSize: Theming.iconSizeXXl
                            opacity: Theming.opacityHint
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "No devices found"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeNormal
                            opacity: Theming.opacityNearFull
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Tap Scan to find nearby devices"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            opacity: Theming.opacitySecondary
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

                        MatusIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "bluetooth_disabled"
                            color: Theming.surfaceVariantOn
                            font.pixelSize: Theming.iconSizeXXl
                            opacity: Theming.opacityHint
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Bluetooth is off"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeNormal
                            opacity: Theming.opacityNearFull
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Turn Bluetooth on to scan"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            opacity: Theming.opacitySecondary
                        }
                    }
                }
            }
        }
    }

    Loader {
        id: confirmPopupLoader

        active: false

        sourceComponent: MatusConfirmPopup {
            barWindow: root.barWindow
            confirmColor: Theming.error
            confirmTextColor: Theming.errorOn
            onConfirmed: {
                if (root._pendingForgetModelData) {
                    MatusLogger.log("BtDetail", "Forget: " + root._pendingForgetModelData.name);
                    MatusServices.MatusBluetoothService.unpairDevice(root._pendingForgetModelData);
                    root._pendingForgetModelData = null;
                }
            }
        }
    }

    ConnectionStateBar {
        isError: {
            const s = MatusServices.MatusBluetoothService.connectionStatus;
            return s === "failed";
        }
        active: {
            const s = MatusServices.MatusBluetoothService.connectionStatus;
            return s === "connecting" || s === "pairing" || s === "trusting" || s === "disconnecting";
        }
        statusText: {
            const status = MatusServices.MatusBluetoothService.connectionStatus;
            const device = MatusServices.MatusBluetoothService.connectingDevice;
            if (!MatusServices.MatusBluetoothService.btEnabled || status === "")
                return "";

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
    }
}
