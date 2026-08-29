pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Overlays
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Bar.Popout.ControlCenter.Components

Rectangle {
    id: root

    // --- Public API ---
    property var bar: null

    // --- Local State ---
    property string pendingForgetAddress: ""
    property bool progressVisible: false
    property bool manualScan: false

    readonly property var statusMessages: ({
            "connected": "Connected",
            "disconnected": "Disconnected",
            "failed": "Connection failed"
        })

    readonly property var errorStatuses: ["failed"]

    // Warm-detail expansion hook (called by MatusDetailHost on every expand).
    function detailExpanded() {
        root.openLifecycle();
    }

    // Open-time lifecycle — run on cold load (Component.onCompleted) AND on
    // every expand. A quick popout reopen cancels MatusDetailHost's flush, so
    // warm content survives holder closes and Component.onCompleted never
    // re-runs; without this hook the detail would keep the previous session's
    // terminal status feedback ("Connected", errors) and discovery would stay
    // dead after BlueZ stops it, silently emptying the available-devices list.
    function openLifecycle() {
        if (MatusBluetoothService.hasTerminalStatus)
            MatusBluetoothService.connectionStatus = "";
        if (!MatusBluetoothService.btEnabled) {
            offCookie.triggerLeap();
            return;
        }
        // Discovery kept running while warm — revive visuals only
        if (MatusBluetoothService.discovering)
            progressShowDelay.restart();
        else
            MatusBluetoothService.startDiscovery();
    }

    anchors.fill: parent
    color: "transparent"
    clip: true

    // Discovery lifecycle: start on first open; it keeps running while the
    // detail stays warm and is stopped when the holder flushes the content.
    Component.onCompleted: {
        MatusLogger.log("BtDetail", "Bluetooth detail opened, starting discovery");
        root.openLifecycle();
    }

    Component.onDestruction: {
        if (MatusBluetoothService.discovering)
            MatusBluetoothService.stopDiscovery();
    }

    // Delayed discovery start after adapter power-on (prevents Resource Not Ready error)
    Timer {
        id: discoveryDelay

        interval: 1000
        repeat: false
        onTriggered: {
            if (MatusBluetoothService.btEnabled)
                MatusBluetoothService.startDiscovery();
        }
    }

    // Progress bar delayed reveal on scan
    Timer {
        id: progressShowDelay

        interval: 700
        repeat: false
        onTriggered: {
            if (MatusBluetoothService.discovering) {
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
            if (!MatusBluetoothService.btEnabled) {
                MatusBluetoothService.stopDiscovery();
                offCookie.triggerLeap();
            } else {
                discoveryDelay.restart();
            }
        }

        function onDiscoveringChanged() {
            if (MatusBluetoothService.discovering) {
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

        target: MatusBluetoothService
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
            visible: MatusBluetoothService.btEnabled
            implicitHeight: 50 * Theming.paddingMultiplier
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency)
            topLeftRadius: height / 2
            topRightRadius: height / 2
            bottomLeftRadius: Theming.radiusSm
            bottomRightRadius: Theming.radiusSm

            Text {
                anchors.left: parent.left
                anchors.leftMargin: Theming.spacingLg
                anchors.verticalCenter: parent.verticalCenter
                text: "Bluetooth Devices"
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: Theming.fontAxesDemiBold
            }

            MatusLoadingIndicator {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                running: root.progressVisible
            }

            MouseArea {
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.manualScan = true;
                    MatusBluetoothService.toggleDiscovery();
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

                    visible: MatusBluetoothService.btEnabled && pairedRepeater.count > 0
                    width: parent.width
                    spacing: Theming.spacingSm

                    Repeater {
                        id: pairedRepeater

                        model: MatusBluetoothService.pairedDevicesModel

                        delegate: BluetoothDeviceRow {
                            id: pairedDelegate

                            deviceName: modelData.name || modelData.deviceName || modelData.address || "Unknown Device"
                            deviceIcon: MatusBluetoothService.getDeviceIcon(modelData)
                            isLast: index === pairedRepeater.count - 1 && availableRepeater.count === 0
                            isConnected: modelData.connected
                            isBusy: MatusBluetoothService.connectingDeviceAddress === modelData.address
                            busyStatus: isBusy ? MatusBluetoothService.connectionStatus : ""
                            isPaired: true
                            canInteract: !isConnected && !isBusy

                            onConnectRequested: {
                                MatusLogger.log("BtDetail", "Connect: " + modelData.address);
                                MatusBluetoothService.connectDevice(modelData);
                            }
                            onDisconnectRequested: {
                                MatusLogger.log("BtDetail", "Disconnect: " + modelData.address);
                                MatusBluetoothService.disconnectDevice(modelData);
                            }
                            onForgetRequested: {
                                confirmPopup.show("Forget Device?", pairedDelegate.deviceName, "You will need to pair again to use this device.", "Forget");
                                root.pendingForgetAddress = modelData.address;
                            }
                        }
                    }
                }

                // Available (discovered) devices section
                Column {
                    id: availableSection

                    visible: MatusBluetoothService.discovering && availableRepeater.count > 0
                    width: parent.width
                    spacing: Theming.spacingSm

                    Repeater {
                        id: availableRepeater

                        model: MatusBluetoothService.availableDevicesModel

                        delegate: BluetoothDeviceRow {
                            deviceName: modelData.name || modelData.deviceName || modelData.address || "Unknown Device"
                            deviceIcon: MatusBluetoothService.getDeviceIcon(modelData)
                            isLast: index === availableRepeater.count - 1
                            // Unbonded devices can transiently report connected
                            // (implicit-pair attempts) — reflect it so the row
                            // can't be tapped mid-connection
                            isConnected: modelData.connected
                            isBusy: MatusBluetoothService.connectingDeviceAddress === modelData.address
                            busyStatus: isBusy ? MatusBluetoothService.connectionStatus : ""
                            isPaired: false
                            canInteract: !isConnected && !isBusy

                            onPairRequested: MatusBluetoothService.pairDevice(modelData)
                            // Unbonded rows can transiently report connected
                            // (implicit-pair attempts) — keep their disconnect
                            // affordance functional too
                            onDisconnectRequested: MatusBluetoothService.disconnectDevice(modelData)
                        }
                    }
                }

                // Bottom cap: closes the rounded container when the connected
                // device's full-pill radius would float without a bottom closure,
                // and serves as the "no results" placeholder when no devices found.
                Rectangle {
                    visible: MatusBluetoothService.btEnabled && ((!MatusBluetoothService.discovering && pairedRepeater.count === 0 && availableRepeater.count === 0) || (pairedRepeater.count === 1 && availableRepeater.count === 0 && MatusBluetoothService.connected))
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
                    visible: !MatusBluetoothService.btEnabled
                    width: parent.width
                    height: visible ? devicesFlickable.height : 0

                    MaterialStateCookie {
                        id: offCookie

                        opacity: MatusBluetoothService.btEnabled ? 0 : 1
                        shapePreset: MaterialStateCookie.ShapePreset.Cookie7Sided
                        contentMode: MaterialStateCookie.ContentMode.IconAndText
                        iconName: "bluetooth_disabled"
                        labelText: "Bluetooth Off"
                        verticalCenterOffset: -Theming.spacingMd // move slightly up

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
    MatusConfirmPopup {
        id: confirmPopup

        bar: root.bar
        confirmColor: Theming.error
        confirmTextColor: Theming.errorOn
        onConfirmed: {
            if (root.pendingForgetAddress !== "") {
                MatusLogger.log("BtDetail", "Forget: " + root.pendingForgetAddress);
                MatusBluetoothService.unpairDevice(root.pendingForgetAddress);
                root.pendingForgetAddress = "";
            }
        }
    }

    // Connection status bar
    ConnectionStateBar {
        isError: root.errorStatuses.includes(MatusBluetoothService.connectionStatus)
        statusText: MatusBluetoothService.btEnabled ? root.statusMessages[MatusBluetoothService.connectionStatus] ?? "" : ""
    }
}
