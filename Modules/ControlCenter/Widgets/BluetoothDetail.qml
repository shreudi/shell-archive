pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Services as MatusServices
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

    readonly property var statusMessages: ({
            "connecting": "Connecting...",
            "pairing": "Pairing...",
            "trusting": "Trusting...",
            "disconnecting": "Disconnecting...",
            "connected": "Connected",
            "disconnected": "Disconnected",
            "failed": "Connection failed"
        })

    readonly property var errorStatuses: ["failed"]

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

                        delegate: BluetoothDeviceRow {
                            id: pairedDelegate

                            deviceName: MatusServices.MatusBluetoothService.getDeviceDisplayName(modelData)
                            deviceIcon: MatusServices.MatusBluetoothService.getDeviceIcon(modelData)
                            isLast: index === pairedRepeater.count - 1 && availableRepeater.count === 0
                            isConnected: MatusServices.MatusBluetoothService.isDeviceConnected(modelData.address)
                            isBusy: MatusServices.MatusBluetoothService.connectingDeviceAddress === modelData.address
                            busyStatus: MatusServices.MatusBluetoothService.connectionStatus
                            isPaired: true
                            canInteract: !isConnected && !isBusy

                            onConnectRequested: {
                                MatusLogger.log("BtDetail", "Connect: " + modelData.name);
                                MatusServices.MatusBluetoothService.connectDevice(modelData);
                            }
                            onDisconnectRequested: {
                                MatusLogger.log("BtDetail", "Disconnect: " + modelData.name);
                                MatusServices.MatusBluetoothService.disconnectDevice(modelData);
                            }
                            onForgetRequested: {
                                confirmPopup.show("Forget Device?", pairedDelegate.deviceName, "You will need to pair again to use this device.", "Forget");
                                root.pendingForgetModelData = modelData;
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

                        delegate: BluetoothDeviceRow {
                            deviceName: MatusServices.MatusBluetoothService.getDeviceDisplayName(modelData)
                            deviceIcon: MatusServices.MatusBluetoothService.getDeviceIcon(modelData)
                            isLast: index === availableRepeater.count - 1
                            isBusy: MatusServices.MatusBluetoothService.connectingDeviceAddress === modelData.address
                            isPaired: false
                            canInteract: MatusServices.MatusBluetoothService.connectingDevice === ""
                            signalStrength: MatusServices.MatusBluetoothService.getSignalStrength(modelData)

                            onPairRequested: MatusServices.MatusBluetoothService.pairDevice(modelData)
                        }
                    }
                }

                // Bottom cap: closes the rounded container when the connected
                // device's full-pill radius would float without a bottom closure,
                // and serves as the "no results" placeholder when no devices found.
                ClippingRectangle {
                    visible: MatusServices.MatusBluetoothService.btEnabled && ((!MatusServices.MatusBluetoothService.discovering && pairedRepeater.count === 0 && availableRepeater.count === 0) || (pairedRepeater.count === 1 && availableRepeater.count === 0 && MatusServices.MatusBluetoothService.connected))
                    width: devicesColumn.width
                    height: visible ? 50 * Theming.paddingMultiplier : 0
                    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency)
                    topLeftRadius: Theming.radiusSm
                    topRightRadius: Theming.radiusSm
                    bottomLeftRadius: height / 2
                    bottomRightRadius: height / 2

                    Text {
                        anchors.centerIn: parent
                        text: pairedRepeater.count === 0 ? "No devices found" : "No other devices found"
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmaller
                        opacity: Theming.opacityHint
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
        isError: root.errorStatuses.includes(MatusServices.MatusBluetoothService.connectionStatus)
        statusText: MatusServices.MatusBluetoothService.btEnabled ? root.statusMessages[MatusServices.MatusBluetoothService.connectionStatus] ?? "" : ""
    }
}
