pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services as MatusServices
import qs.Components.Overlays
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.ControlCenter.Components

Rectangle {
    id: root

    // --- Public API ---
    property var barWindow: null

    // --- Local State ---
    property var pendingForgetModelData: null
    property bool progressVisible: false
    property bool manualScan: false

    anchors.fill: parent
    color: "transparent"
    clip: true

    // Discovery lifecycle: start on open, stop on close
    Component.onCompleted: {
        MatusLogger.log("BtDetail", "Bluetooth detail opened, starting discovery");
        if (MatusServices.MatusBluetoothService.btEnabled) {
            MatusServices.MatusBluetoothService.startDiscovery();
        } else {
            offCookie.triggerLeap();
        }
    }

    Component.onDestruction: {
        if (MatusServices.MatusBluetoothService.discovering)
            MatusServices.MatusBluetoothService.stopDiscovery();
    }

    // Delayed discovery start after adapter power-on (prevents Resource Not Ready error)
    Timer {
        id: discoveryDelay

        interval: 1000
        repeat: false
        onTriggered: {
            if (MatusServices.MatusBluetoothService.btEnabled)
                MatusServices.MatusBluetoothService.startDiscovery();
        }
    }

    // Progress bar delayed reveal on scan
    Timer {
        id: progressShowDelay

        interval: 700
        repeat: false
        onTriggered: {
            if (MatusServices.MatusBluetoothService.discovering) {
                root.progressVisible = true;
                progressHideTimer.restart();
            }
        }
    }

    // Scan timeout cap (prevents infinite scan visual)
    Timer {
        id: progressHideTimer

        interval: 7000
        repeat: false
        onTriggered: root.progressVisible = false
    }

    // React to BT adapter and scanning state changes
    Connections {
        function onBtEnabledChanged() {
            if (!MatusServices.MatusBluetoothService.btEnabled) {
                MatusServices.MatusBluetoothService.stopDiscovery();
                offCookie.triggerLeap();
            } else {
                discoveryDelay.restart();
            }
        }

        function onDiscoveringChanged() {
            if (MatusServices.MatusBluetoothService.discovering) {
                if (root.manualScan) {
                    root.manualScan = false;
                    root.progressVisible = true;
                    progressHideTimer.restart();
                } else {
                    progressShowDelay.restart();
                }
            } else {
                root.progressVisible = false;
                root.manualScan = false;
                progressShowDelay.stop();
                progressHideTimer.stop();
            }
        }

        target: MatusServices.MatusBluetoothService
    }

    // Main layout container
    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: Theming.spacingSm
        anchors.bottomMargin: Theming.spacingMd
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingSm

        // Scan header with tap-to-rescan
        ClippingRectangle {
            Layout.fillWidth: true
            visible: MatusServices.MatusBluetoothService.btEnabled
            implicitHeight: 50 * Theming.paddingMultiplier
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency)
            topLeftRadius: height / 2
            topRightRadius: height / 2
            bottomLeftRadius: Theming.radiusSm
            bottomRightRadius: Theming.radiusSm

            Text {
                id: btHeaderLabel

                anchors.left: parent.left
                anchors.leftMargin: Theming.spacingLg
                anchors.verticalCenter: parent.verticalCenter
                text: "Bluetooth Devices"
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: Theming.fontAxesDemiBold
            }

            MatusLinearProgress {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                running: root.progressVisible
            }

            MouseArea {
                id: btHeaderMA

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.manualScan = true;
                    MatusServices.MatusBluetoothService.toggleDiscovery();
                }
            }
        }

        // Scrollable device list
        Flickable {
            id: devicesFlickable

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: devicesColumn.implicitHeight
            clip: true
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: devicesColumn

                width: parent.width
                spacing: Theming.spacingSm

                // Paired devices section
                Column {
                    id: pairedSection

                    visible: MatusServices.MatusBluetoothService.btEnabled && pairedRepeater.count > 0
                    width: parent.width
                    spacing: Theming.spacingSm

                    Repeater {
                        id: pairedRepeater

                        model: MatusServices.MatusBluetoothService.pairedDevices

                        delegate: ClippingRectangle {
                            id: deviceRow

                            required property var modelData
                            required property int index
                            readonly property bool isLast: index === pairedRepeater.count - 1 && availableRepeater.count === 0
                            readonly property bool isConn: MatusServices.MatusBluetoothService.isDeviceConnected(modelData.address)
                            readonly property bool isBusy: MatusServices.MatusBluetoothService.connectingDeviceAddress === modelData.address

                            width: pairedSection.width
                            height: 50 * Theming.paddingMultiplier
                            radius: deviceRow.isConn ? height / 2 : Theming.radiusSm
                            bottomLeftRadius: deviceRow.isLast ? height / 2 : radius
                            bottomRightRadius: deviceRow.isLast ? height / 2 : radius
                            color: isConn ? Theming.primaryContainer : (deviceMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency))

                            Rectangle {
                                anchors.fill: parent
                                radius: deviceRow.radius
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
                                            confirmPopup.show("Forget Device?", deviceName, "You will need to pair again to use this device.", "Forget");
                                            root.pendingForgetModelData = deviceRow.modelData;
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

                // Available (discovered) devices section
                Column {
                    id: availableSection

                    visible: MatusServices.MatusBluetoothService.discovering && availableRepeater.count > 0
                    width: parent.width
                    spacing: Theming.spacingSm

                    Repeater {
                        id: availableRepeater

                        model: MatusServices.MatusBluetoothService.availableDevices

                        delegate: ClippingRectangle {
                            id: availRow

                            required property var modelData
                            required property int index
                            readonly property bool isLast: index === availableRepeater.count - 1
                            readonly property bool isBusy: MatusServices.MatusBluetoothService.connectingDeviceAddress === modelData.address

                            width: availableSection.width
                            height: 50 * Theming.paddingMultiplier
                            radius: Theming.radiusSm
                            bottomLeftRadius: availRow.isLast ? height / 2 : radius
                            bottomRightRadius: availRow.isLast ? height / 2 : radius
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

                // Bottom cap when only the connected paired device is present —
                // the connected row's full-pill radius otherwise floats without
                // a rounded bottom closure.
                ClippingRectangle {
                    visible: MatusServices.MatusBluetoothService.btEnabled
                        && pairedRepeater.count === 1
                        && availableRepeater.count === 0
                        && MatusServices.MatusBluetoothService.connected
                    width: devicesColumn.width
                    height: visible ? 50 * Theming.paddingMultiplier : 0
                    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency)
                    topLeftRadius: Theming.radiusSm
                    topRightRadius: Theming.radiusSm
                    bottomLeftRadius: height / 2
                    bottomRightRadius: height / 2

                    Text {
                        anchors.centerIn: parent
                        text: "No other devices found"
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmaller
                        opacity: Theming.opacityHint
                    }
                }

                // Empty state when BT enabled but no devices found
                Item {
                    visible: MatusServices.MatusBluetoothService.btEnabled && !MatusServices.MatusBluetoothService.discovering && pairedRepeater.count === 0 && availableRepeater.count === 0
                    width: parent.width
                    height: visible ? devicesFlickable.height : 0

                    Column {
                        anchors.centerIn: parent
                        spacing: Theming.spacingMd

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
                            text: "Tap \"Bluetooth Devices\" to scan"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            opacity: Theming.opacitySecondary
                        }
                    }
                }

                // BT-off placeholder with cookie animation
                Item {
                    visible: !MatusServices.MatusBluetoothService.btEnabled
                    width: parent.width
                    height: visible ? devicesFlickable.height : 0

                    MaterialStateCookie {
                        id: offCookie

                        opacity: MatusServices.MatusBluetoothService.btEnabled ? 0 : 1
                        shapePreset: MaterialStateCookie.ShapePreset.Cookie7Sided
                        contentMode: MaterialStateCookie.ContentMode.IconAndText
                        iconName: "bluetooth_disabled"
                        labelText: "Bluetooth Off"
                        verticalCenterOffset: -Theming.spacingLg

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Theming.plainDurationMedium3
                            }
                        }
                    }
                }
            }
        }
    }

    // Confirm popup for unpairing
    LazyConfirmPopup {
        id: confirmPopup

        barWindow: root.barWindow
        confirmColor: Theming.error
        confirmTextColor: Theming.errorOn
        onConfirmed: {
            if (root.pendingForgetModelData) {
                MatusLogger.log("BtDetail", "Forget: " + root.pendingForgetModelData.name);
                MatusServices.MatusBluetoothService.unpairDevice(root.pendingForgetModelData);
                root.pendingForgetModelData = null;
            }
        }
    }

    // Connection status bar
    ConnectionStateBar {
        isError: {
            const s = MatusServices.MatusBluetoothService.connectionStatus;
            return s === "failed";
        }
        statusText: {
            const status = MatusServices.MatusBluetoothService.connectionStatus;
            const device = MatusServices.MatusBluetoothService.lastConnectingDevice;
            if (!MatusServices.MatusBluetoothService.btEnabled || status === "")
                return "";

            if (status === "connected")
                return "Connected to " + device;

            if (status === "failed")
                return "Connection failed";

            return "";
        }
    }
}
