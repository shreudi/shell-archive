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
    property bool passwordPopupNeeded: false
    property string pendingPasswordSsid: ""
    property string pendingPasswordBssid: ""
    property bool enterprisePopupNeeded: false
    property string pendingEnterpriseSsid: ""
    property bool progressVisible: false
    property bool manualScan: false
    property bool _scanStarted: false

    // Ethernet link status check
    readonly property bool showEthernet: MatusServices.MatusNetworkService.ethernetConnected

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
            if (MatusServices.MatusNetworkService.wifiEnabled) {
                root._scanStarted = true;
                MatusServices.MatusNetworkService.scanWifi();
            } else {
                offCookie.triggerLeap();
            }
        }
    }

    Component.onDestruction: {
        if (MatusServices.MatusNetworkService.isScanning)
            MatusServices.MatusNetworkService.stopScan();
    }

    // Progress bar delayed reveal on scan
    Timer {
        id: progressShowDelay

        interval: 700
        repeat: false
        onTriggered: {
            if (MatusServices.MatusNetworkService.isScanning) {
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
            visible: !root.showEthernet && MatusServices.MatusNetworkService.wifiEnabled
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
                enabled: !MatusServices.MatusNetworkService.isScanning
                onClicked: {
                    MatusLogger.log("NetDetail", "Rescan via header tap");
                    root.manualScan = true;
                    MatusServices.MatusNetworkService.scanWifi();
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
                    visible: !MatusServices.MatusNetworkService.wifiEnabled
                    width: parent.width
                    height: visible ? networksFlickable.height : 0

                    MaterialStateCookie {
                        id: offCookie

                        opacity: MatusServices.MatusNetworkService.wifiEnabled ? 0 : 1
                        shapePreset: MaterialStateCookie.ShapePreset.Cookie6Sided
                        contentMode: MaterialStateCookie.ContentMode.IconAndText
                        iconName: "signal_wifi_off"
                        labelText: "Wi-Fi off"
                        verticalCenterOffset: -Theming.spacingMd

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

                    model: MatusServices.MatusNetworkService.wifiNetworks

                    delegate: ClippingRectangle {
                        id: networkRow

                        required property string ssid
                        required property int signal
                        required property bool secured
                        required property bool enterprise
                        required property bool saved
                        required property bool connected
                        required property int index
                        readonly property bool isLast: index === networkRepeater.count - 1
                        readonly property bool isConnected: networkRow.ssid === MatusServices.MatusNetworkService.currentWifiSSID
                        readonly property bool isSaved: networkRow.saved
                        readonly property bool isConnectingNetwork: MatusServices.MatusNetworkService.isConnecting && networkRow.ssid === MatusServices.MatusNetworkService.connectingSSID

                        visible: MatusServices.MatusNetworkService.wifiEnabled
                        width: networksColumn.width
                        height: 50 * Theming.paddingMultiplier
                        radius: networkRow.isConnected ? height / 2 : Theming.radiusSm
                        bottomLeftRadius: networkRow.isLast ? height / 2 : radius
                        bottomRightRadius: networkRow.isLast ? height / 2 : radius
                        color: isConnected ? Theming.primaryContainer : (networkMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha((Theming.surfaceContainer), MatusConfig.layerTransparency))

                        Rectangle {
                            anchors.fill: parent
                            radius: networkRow.radius
                            visible: networkRow.isConnected && networkMouseArea.containsMouse
                            color: Theming.withAlpha(Theming.primaryContainerOn, Theming.opacityHover)
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theming.spacingMd
                            anchors.rightMargin: Theming.spacingMd
                            spacing: Theming.spacingSm

                            MatusIcon {
                                text: {
                                    const sig = networkRow.signal;
                                    if (sig >= 66)
                                        return "network_wifi";

                                    if (sig >= 33)
                                        return "network_wifi_2_bar";

                                    return "network_wifi_1_bar";
                                }
                                color: networkRow.isConnected ? Theming.primaryContainerOn : Theming.surfaceOn
                                font.pixelSize: Theming.iconSize
                                Layout.alignment: Qt.AlignVCenter
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0

                                Text {
                                    text: networkRow.ssid || "Hidden Network"
                                    color: Theming.surfaceOn
                                    font.family: Theming.fontFamily
                                    font.pixelSize: Theming.fontSizeNormal
                                    font.variableAxes: networkRow.isConnected ? Theming.fontAxesMedium : Theming.fontAxesRegular
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }

                                Row {
                                    spacing: Theming.spacing

                                    Text {
                                        text: {
                                            if (networkRow.isConnectingNetwork)
                                                return "Connecting...";

                                            if (networkRow.isConnected)
                                                return "Connected";
                                            if (networkRow.enterprise)
                                                return "Enterprise";
                                            return networkRow.secured ? "Secured" : "Open";
                                        }
                                        color: networkRow.isConnected || networkRow.isConnectingNetwork ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSmall
                                    }

                                    Text {
                                        text: "\u2022"
                                        color: Theming.surfaceVariantOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSmall
                                        visible: networkRow.isSaved
                                    }

                                    Text {
                                        text: "Saved"
                                        color: networkRow.isConnected ? Theming.primaryContainerOn : Theming.primary
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSmall
                                        visible: networkRow.isSaved
                                    }

                                    Text {
                                        text: "\u2022"
                                        color: Theming.surfaceVariantOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSmall
                                    }

                                    Text {
                                        text: networkRow.signal + "%"
                                        color: Theming.surfaceVariantOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSmall
                                    }
                                }
                            }

                            RowLayout {
                                Layout.alignment: Qt.AlignVCenter
                                spacing: Theming.spacingSm

                                MaterialLoadingIndicator {
                                    visible: networkRow.isConnectingNetwork
                                    loading: networkRow.isConnectingNetwork
                                    implicitSize: 26
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                MatusIcon {
                                    visible: networkRow.isConnected && !networkRow.isConnectingNetwork
                                    text: "check_circle"
                                    color: Theming.primaryContainerOn
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                MatusIcon {
                                    visible: !networkRow.isConnected && networkRow.isSaved && !networkRow.isConnectingNetwork
                                    text: "bookmark"
                                    color: Theming.primary
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                MatusIcon {
                                    visible: networkRow.secured && !networkRow.isConnected && !networkRow.isConnectingNetwork
                                    text: "lock"
                                    color: Theming.surfaceVariantOn
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                MatusIcon {
                                    visible: networkRow.isConnected && !networkRow.isConnectingNetwork
                                    text: "link_off"
                                    color: disconnectBtnMA.containsMouse ? Theming.error : Theming.surfaceVariantOn
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter

                                    MouseArea {
                                        id: disconnectBtnMA

                                        anchors.fill: parent
                                        anchors.margins: -4
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: function (mouse) {
                                            mouse.accepted = true;
                                            MatusLogger.log("NetDetail", "Disconnect: " + networkRow.ssid);
                                            MatusServices.MatusNetworkService.disconnectWifi();
                                        }
                                    }
                                }

                                MatusIcon {
                                    visible: !networkRow.isConnected && networkRow.isSaved && !networkRow.isConnectingNetwork
                                    text: "delete"
                                    color: forgetBtnMA.containsMouse ? Theming.error : Theming.surfaceVariantOn
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter

                                    MouseArea {
                                        id: forgetBtnMA

                                        anchors.fill: parent
                                        anchors.margins: -4
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: function (mouse) {
                                            mouse.accepted = true;
                                            confirmPopup.show("Forget Network?", networkRow.ssid, "This device will not connect to this network automatically.", "Forget");
                                        }
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: networkMouseArea

                            z: -1
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: !networkRow.isConnected && !MatusServices.MatusNetworkService.isConnecting ? Qt.PointingHandCursor : Qt.ArrowCursor
                            enabled: !networkRow.isConnected && !MatusServices.MatusNetworkService.isConnecting
                            onClicked: function (mouse) {
                                mouse.accepted = true;
                                MatusLogger.log("NetDetail", "Click to connect: " + networkRow.ssid);
                                if (networkRow.enterprise && !networkRow.isSaved)
                                    root.showEnterprisePopup(networkRow.ssid);
                                else if (networkRow.secured && !networkRow.isSaved)
                                    root.showPasswordPopup(networkRow.ssid, "");
                                else
                                    MatusServices.MatusNetworkService.connectToWifi(networkRow.ssid);
                            }
                        }
                    }
                }

                // Bottom cap: closes the rounded container when the connected
                // network's full-pill radius would float without a bottom closure,
                // and serves as the "no results" placeholder when no networks found.
                ClippingRectangle {
                    visible: MatusServices.MatusNetworkService.wifiEnabled
                        && (
                            (!MatusServices.MatusNetworkService.isScanning && root._scanStarted && networkRepeater.count === 0)
                            || (networkRepeater.count === 1 && MatusServices.MatusNetworkService.wifiConnected)
                        )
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
                    color: MatusServices.MatusNetworkService.ethernetConnected ? Theming.primary : Theming.surfaceVariantOn
                    font.pixelSize: Theming.iconSizeXXl
                    opacity: MatusServices.MatusNetworkService.ethernetConnected ? 1 : Theming.opacityHint
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: MatusServices.MatusNetworkService.ethernetConnected ? "Ethernet Connected" : "Ethernet Disconnected"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                }

                Text {
                    visible: MatusServices.MatusNetworkService.ethernetConnected && MatusServices.MatusNetworkService.ethernetName
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: MatusServices.MatusNetworkService.ethernetName || ""
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    opacity: Theming.opacitySecondary
                }

                Text {
                    visible: MatusServices.MatusNetworkService.ethernetConnected && MatusServices.MatusNetworkService.ethernetIP
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: MatusServices.MatusNetworkService.ethernetIP || ""
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamilyMono
                    font.pixelSize: Theming.fontSizeSmall
                    opacity: Theming.opacitySecondary
                }

                Text {
                    visible: !MatusServices.MatusNetworkService.ethernetConnected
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
    Loader {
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
                MatusServices.MatusNetworkService.connectToWifi(root.pendingPasswordSsid, inputText, root.pendingPasswordBssid);
            }
            onCancelled: {
                MatusServices.MatusNetworkService.connectionStatus = "";
            }
        }
    }

    // Lazy enterprise (WPA-EAP / 802.1X) credentials popup loader
    Loader {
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
                const method = eapMethodIndex === 1 ? "ttls" : "peap";
                MatusServices.MatusNetworkService.connectToEnterpriseWifi(root.pendingEnterpriseSsid, identityText, inputText, method, caCertText);
            }
            onCancelled: {
                MatusServices.MatusNetworkService.cancelPendingConnect();
            }
        }
    }

    // Confirm popup for forgetting network
    LazyConfirmPopup {
        id: confirmPopup

        barWindow: root.barWindow
        confirmColor: Theming.error
        confirmTextColor: Theming.errorOn
        onConfirmed: {
            MatusLogger.log("NetDetail", "Confirmed forget network");
            MatusServices.MatusNetworkService.forgetWifiNetwork(subtitle);
        }
    }

    // React to network state and connection signals
    Connections {
        function onNetworksUpdated() {
            MatusLogger.log("NetDetail", "Networks updated, count: " + MatusServices.MatusNetworkService.wifiNetworks.count);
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
            if (!MatusServices.MatusNetworkService.wifiEnabled) {
                if (MatusServices.MatusNetworkService.isScanning)
                    MatusServices.MatusNetworkService.stopScan();
                offCookie.triggerLeap();
            } else if (!root.showEthernet) {
                MatusServices.MatusNetworkService.scanWifi();
            }
        }

        function onIsScanningChanged() {
            if (MatusServices.MatusNetworkService.isScanning) {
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

        target: MatusServices.MatusNetworkService
    }

    // Connection status bar overlay
    ConnectionStateBar {
        isError: {
            const s = MatusServices.MatusNetworkService.connectionStatus;
            return s === "invalid_password" || s === "invalid_credentials" || s === "timeout" || s === "failed";
        }
        statusText: {
            const status = MatusServices.MatusNetworkService.connectionStatus;
            if (status === "invalid_password")
                return "Wrong password";

            if (status === "invalid_credentials")
                return "Wrong credentials";

            if (status === "password_required")
                return "Password required";

            if (status === "enterprise_required")
                return "Login required";

            if (status === "timeout")
                return "Connection timed out";

            if (status === "failed")
                return "Connection failed";

            if (status === "connected")
                return "Connected";

            return "";
        }
    }
}
