pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Overlays
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.ControlCenter.Components

Rectangle {
    id: root

    // --- Public API ---
    property var barWindow: null

    // --- Local State ---
    property bool passwordPopupNeeded: false
    property string pendingPasswordSsid: ""
    property string pendingPasswordBssid: ""
    property bool enterprisePopupNeeded: false
    property string pendingEnterpriseSsid: ""
    property bool progressVisible: false
    property bool manualScan: false
    property bool scanStarted: false

    // Ethernet link status check
    readonly property bool showEthernet: MatusNetworkService.ethernetConnected

    readonly property var statusMessages: ({
            "invalid_password": "Wrong password",
            "invalid_credentials": "Wrong credentials",
            "timeout": "Connection timed out",
            "failed": "Connection failed",
            "connected": "Connected"
        })

    readonly property var errorStatuses: ["invalid_password", "invalid_credentials", "timeout", "failed"]

    function showPasswordPopup(targetSsid, targetBssid) {
        pendingPasswordSsid = targetSsid;
        pendingPasswordBssid = targetBssid;
        if (!wifiPasswordPopupLoader.active) {
            passwordPopupNeeded = true;
            wifiPasswordPopupLoader.active = true;
            return;
        }
        wifiPasswordPopupLoader.item.show();
    }

    function showEnterprisePopup(targetSsid) {
        pendingEnterpriseSsid = targetSsid;
        if (!wifiEnterprisePopupLoader.active) {
            enterprisePopupNeeded = true;
            wifiEnterprisePopupLoader.active = true;
            return;
        }
        wifiEnterprisePopupLoader.item.show();
    }

    anchors.fill: parent
    color: "transparent"
    clip: true

    // Scan lifecycle: start scan on open, stop on close
    Component.onCompleted: {
        MatusLogger.log("NetDetail", "Network detail opened, triggering scan");
        if (!root.showEthernet) {
            if (MatusNetworkService.wifiEnabled) {
                root.scanStarted = true;
                MatusNetworkService.scanWifi();
            } else {
                offCookie.triggerLeap();
            }
        }
    }

    Component.onDestruction: {
        if (MatusNetworkService.isScanning)
            MatusNetworkService.stopScan();
    }

    // Progress bar delayed reveal on scan
    Timer {
        id: progressShowDelay

        interval: 700
        repeat: false
        onTriggered: {
            if (MatusNetworkService.isScanning) {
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
            visible: !root.showEthernet && MatusNetworkService.wifiEnabled
            implicitHeight: 50 * Theming.paddingMultiplier
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency)
            topLeftRadius: height / 2
            topRightRadius: height / 2
            bottomLeftRadius: Theming.radiusSm
            bottomRightRadius: Theming.radiusSm

            Text {
                id: wifiHeaderLabel

                anchors.left: parent.left
                anchors.leftMargin: Theming.spacingLg
                anchors.verticalCenter: parent.verticalCenter
                text: "Wi-Fi Networks"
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
                id: scanHeaderMA

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                enabled: !MatusNetworkService.isScanning
                onClicked: {
                    MatusLogger.log("NetDetail", "Rescan via header tap");
                    root.manualScan = true;
                    MatusNetworkService.scanWifi();
                }
            }
        }

        // Scrollable network list
        Flickable {
            id: networksFlickable

            visible: !root.showEthernet
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: networksColumn.implicitHeight
            clip: true
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: networksColumn

                width: parent.width
                spacing: Theming.spacingSm

                // Wi-Fi off placeholder with cookie animation
                Item {
                    visible: !MatusNetworkService.wifiEnabled
                    width: parent.width
                    height: visible ? networksFlickable.height : 0

                    MaterialStateCookie {
                        id: offCookie

                        opacity: MatusNetworkService.wifiEnabled ? 0 : 1
                        shapePreset: MaterialStateCookie.ShapePreset.Cookie6Sided
                        contentMode: MaterialStateCookie.ContentMode.IconAndText
                        iconName: "signal_wifi_off"
                        labelText: "Wi-Fi off"
                        verticalCenterOffset: -Theming.spacingSm // move slightly up

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Theming.plainDurationMedium3
                            }
                        }
                    }
                }

                // Networks list repeater
                Repeater {
                    id: networkRepeater

                    model: MatusNetworkService.wifiEnabled ? MatusNetworkService.wifiNetworks : null

                    delegate: NetworkRow {
                        isLast: index === networkRepeater.count - 1
                        isConnected: ssid === MatusNetworkService.currentWifiSSID
                        isConnectingNetwork: MatusNetworkService.isConnecting && ssid === MatusNetworkService.connectingSSID
                        canConnect: !isConnected && !MatusNetworkService.isConnecting

                        onConnectRequested: {
                            MatusLogger.log("NetDetail", "Connect: " + ssid);
                            if (enterprise && !saved)
                                root.showEnterprisePopup(ssid);
                            else if (secured && !saved)
                                root.showPasswordPopup(ssid, "");
                            else
                                MatusNetworkService.connectToWifi(ssid);
                        }
                        onDisconnectRequested: {
                            MatusLogger.log("NetDetail", "Disconnect: " + ssid);
                            MatusNetworkService.disconnectWifi();
                        }
                        onForgetRequested: {
                            confirmPopup.show("Forget Network?", ssid, "This device will not connect to this network automatically.", "Forget");
                        }
                    }
                }

                // Bottom cap: closes the rounded container when the connected
                // network's full-pill radius would float without a bottom closure,
                // and serves as the "no results" placeholder when no networks found.
                Rectangle {
                    visible: MatusNetworkService.wifiEnabled && ((!MatusNetworkService.isScanning && root.scanStarted && networkRepeater.count === 0) || (networkRepeater.count === 1 && MatusNetworkService.wifiConnected))
                    width: networksColumn.width
                    height: visible ? 50 * Theming.paddingMultiplier : 0
                    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency)
                    topLeftRadius: Theming.radiusSm
                    topRightRadius: Theming.radiusSm
                    bottomLeftRadius: height / 2
                    bottomRightRadius: height / 2

                    Text {
                        anchors.centerIn: parent
                        text: networkRepeater.count === 0 ? "No networks found" : "No other networks found"
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmaller
                        opacity: Theming.opacityHint
                    }
                }
            }
        }

        // Ethernet status placeholder view
        Item {
            visible: root.showEthernet
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Column {
                anchors.centerIn: parent
                spacing: Theming.spacingMd

                MatusIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "settings_ethernet"
                    color: MatusNetworkService.ethernetConnected ? Theming.primary : Theming.surfaceVariantOn
                    font.pixelSize: Theming.iconSizeXXl
                    opacity: MatusNetworkService.ethernetConnected ? 1 : Theming.opacityHint
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: MatusNetworkService.ethernetConnected ? "Ethernet Connected" : "Ethernet Disconnected"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                }

                Text {
                    visible: MatusNetworkService.ethernetConnected && MatusNetworkService.ethernetName
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: MatusNetworkService.ethernetName || ""
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    opacity: Theming.opacitySecondary
                }

                Text {
                    visible: MatusNetworkService.ethernetConnected && MatusNetworkService.ethernetIP
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: MatusNetworkService.ethernetIP || ""
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamilyMono
                    font.pixelSize: Theming.fontSizeSmall
                    opacity: Theming.opacitySecondary
                }

                Text {
                    visible: !MatusNetworkService.ethernetConnected
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Connect an Ethernet cable"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    opacity: Theming.opacitySecondary
                }
            }
        }
    }

    // Lazy wifi password popup loader
    MatusDestroyableLoader {
        id: wifiPasswordPopupLoader

        active: false
        onLoaded: {
            if (item) {
                if (root.passwordPopupNeeded) {
                    root.passwordPopupNeeded = false;
                    item.show();
                }
            }
        }

        sourceComponent: MatusConfirmPopup {
            barWindow: root.barWindow
            mode: MatusConfirmPopup.Mode.Password
            confirmColor: Theming.primary
            confirmTextColor: Theming.primaryOn
            title: "Wi-Fi Password"
            subtitle: root.pendingPasswordSsid
            inputLabel: "Password"
            confirmLabel: "Connect"
            confirmEnabled: inputText.length > 0
            onConfirmed: {
                MatusNetworkService.connectToWifi(root.pendingPasswordSsid, inputText, root.pendingPasswordBssid);
            }
            onCancelled: {
                MatusNetworkService.connectionStatus = "";
            }
        }
    }

    // Lazy enterprise (WPA-EAP / 802.1X) credentials popup loader
    MatusDestroyableLoader {
        id: wifiEnterprisePopupLoader

        active: false
        onLoaded: {
            if (item) {
                if (root.enterprisePopupNeeded) {
                    root.enterprisePopupNeeded = false;
                    item.show();
                }
            }
        }

        sourceComponent: MatusConfirmPopup {
            barWindow: root.barWindow
            mode: MatusConfirmPopup.Mode.Credentials
            confirmColor: Theming.primary
            confirmTextColor: Theming.primaryOn
            title: "Wi-Fi Login"
            subtitle: root.pendingEnterpriseSsid
            identityLabel: "Identity"
            inputLabel: "Password"
            confirmLabel: "Connect"
            confirmEnabled: identityText.length > 0 && inputText.length > 0
            onConfirmed: {
                MatusNetworkService.connectToEnterpriseWifi(root.pendingEnterpriseSsid, identityText, inputText);
            }
            onCancelled: {
                MatusNetworkService.cancelPendingConnect();
            }
        }
    }

    // Confirm popup for forgetting network
    MatusLazyConfirmPopup {
        id: confirmPopup

        barWindow: root.barWindow
        confirmColor: Theming.error
        confirmTextColor: Theming.errorOn
        onConfirmed: {
            MatusLogger.log("NetDetail", "Confirmed forget network");
            MatusNetworkService.forgetWifiNetwork(subtitle);
        }
    }

    // React to network state and connection signals
    Connections {
        function onNetworksUpdated() {
            MatusLogger.log("NetDetail", "Networks updated, count: " + MatusNetworkService.wifiNetworks.count);
        }

        function onConnectionChanged() {
            MatusLogger.log("NetDetail", "Connection changed");
        }

        function onPasswordRequired(ssid) {
            MatusLogger.log("NetDetail", "Password required for: " + ssid);
            root.showPasswordPopup(ssid, "");
        }

        function onEnterpriseCredentialsRequired(ssid) {
            MatusLogger.log("NetDetail", "Enterprise credentials required for: " + ssid);
            root.showEnterprisePopup(ssid);
        }

        function onWifiEnabledChanged() {
            if (!MatusNetworkService.wifiEnabled) {
                if (MatusNetworkService.isScanning)
                    MatusNetworkService.stopScan();
                offCookie.triggerLeap();
            } else if (!root.showEthernet) {
                MatusNetworkService.scanWifi();
            }
        }

        function onIsScanningChanged() {
            if (MatusNetworkService.isScanning) {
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

        target: MatusNetworkService
    }

    // Connection status bar overlay
    ConnectionStateBar {
        isError: root.errorStatuses.includes(MatusNetworkService.connectionStatus)
        statusText: root.statusMessages[MatusNetworkService.connectionStatus] ?? ""
    }
}
