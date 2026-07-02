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
    property bool _passwordPopupNeeded: false
    property string _pendingPasswordSsid: ""
    property string _pendingPasswordBssid: ""
    property int _lastScanTime: 0
    property int _currentTab: 0

    function showPasswordPopup(targetSsid, targetBssid) {
        _pendingPasswordSsid = targetSsid;
        _pendingPasswordBssid = targetBssid;
        if (!wifiPasswordPopupLoader.active) {
            _passwordPopupNeeded = true;
            wifiPasswordPopupLoader.active = true;
            return;
        }
        wifiPasswordPopupLoader.item.show();
    }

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
    Component.onCompleted: {
        MatusLogger.log("NetDetail", "Network detail widget initialized");
        if (MatusServices.MatusNetworkService.networkStatus === "ethernet")
            _currentTab = 1;

        var now = Date.now();
        if (now - _lastScanTime > 10000)
            MatusServices.MatusNetworkService.scanWifi();
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingSm

        RowLayout {
            Layout.fillWidth: true
            Layout.minimumHeight: 20

            MatusConnectedButton {
                buttonHeight: Theming.barHeight // I like height 36, barHeight is exactly 36 with scaling
                iconSize: Theming.iconSizeSm
                model: [
                    {
                        "text": "Wi-Fi",
                        "icon": "wifi"
                    },
                    {
                        "text": "Ethernet",
                        "icon": "settings_ethernet"
                    }
                ]
                currentIndex: root._currentTab
                onSelected: function (index) {
                    root._currentTab = index;
                    MatusLogger.log("NetDetail", "Switched to tab: " + (index === 0 ? "Wi-Fi" : "Ethernet"));
                }
            }

            Item {
                Layout.fillWidth: true
            }

            MatusResetButton {
                id: refreshBtn

                Layout.alignment: Qt.AlignVCenter
                isModified: true
                showCursor: true
                iconName: "sync"
                spinning: root._currentTab === 0 && MatusServices.MatusNetworkService.isScanning
                onClicked: {
                    MatusLogger.log("NetDetail", "Manual refresh triggered");
                    if (root._currentTab === 0)
                        MatusServices.MatusNetworkService.scanWifi();
                    else
                        MatusServices.MatusNetworkService.refresh();
                }
            }
        }

        Flickable {
            id: networksFlickable

            visible: root._currentTab === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: networksColumn.implicitHeight
            clip: true
            interactive: contentHeight > height

            Column {
                id: networksColumn

                width: parent.width
                spacing: Theming.spacing

                Item {
                    visible: !MatusServices.MatusNetworkService.wifiEnabled
                    width: parent.width
                    height: visible ? networksFlickable.height : 0

                    Column {
                        anchors.centerIn: parent
                        spacing: Theming.spacingMd

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "signal_wifi_off"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: Theming.iconSizeXXl
                            opacity: Theming.opacityHint
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Wi-Fi is off"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeNormal
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Turn Wi-Fi on to scan"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            opacity: Theming.opacitySecondary
                        }
                    }
                }

                Item {
                    visible: MatusServices.MatusNetworkService.wifiEnabled && MatusServices.MatusNetworkService.isScanning && MatusServices.MatusNetworkService.wifiNetworks.length === 0
                    width: parent.width
                    height: 60

                    Row {
                        anchors.centerIn: parent
                        spacing: Theming.spacingSm

                        MatusSpinner {
                            opacity: 0.5
                            running: parent.visible
                        }

                        Text {
                            text: "Scanning..."
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }
                }

                Repeater {
                    id: networkRepeater

                    model: MatusServices.MatusNetworkService.wifiNetworks

                    delegate: Rectangle {
                        id: networkRow

                        required property var modelData
                        readonly property bool isConnected: modelData.ssid === MatusServices.MatusNetworkService.currentWifiSSID
                        readonly property bool isSaved: modelData.saved || (modelData.ssid in MatusServices.MatusNetworkService.ssidToConnectionName)
                        readonly property bool isConnectingNetwork: MatusServices.MatusNetworkService.isConnecting && modelData.ssid === MatusServices.MatusNetworkService.connectingSSID

                        visible: MatusServices.MatusNetworkService.wifiEnabled
                        width: networksColumn.width
                        height: 52
                        radius: Theming.radius
                        color: isConnected ? Theming.primaryContainer : (networkMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha((Theming.surfaceContainer), MatusConfig.layerTransparency))

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            visible: networkRow.isConnected && networkMouseArea.containsMouse
                            color: Qt.rgba(Theming.primary.r, Theming.primary.g, Theming.primary.b, Theming.opacityHover)
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theming.spacingMd
                            anchors.rightMargin: Theming.spacingMd
                            spacing: Theming.spacingSm

                            Text {
                                text: {
                                    const sig = networkRow.modelData.signal;
                                    if (sig >= 66)
                                        return "network_wifi";

                                    if (sig >= 33)
                                        return "network_wifi_2_bar";

                                    return "network_wifi_1_bar";
                                }
                                color: networkRow.isConnected ? Theming.primary : Theming.surfaceOn
                                font.family: Theming.fontFamilyIcon
                                font.pixelSize: Theming.iconSize
                                Layout.alignment: Qt.AlignVCenter
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    text: networkRow.modelData.ssid || "Hidden Network"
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

                                            return networkRow.isConnected ? "Connected" : (networkRow.modelData.secured ? "Secured" : "Open");
                                        }
                                        color: networkRow.isConnectingNetwork ? Theming.primary : Theming.surfaceVariantOn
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
                                        color: Theming.primary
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
                                        text: networkRow.modelData.signal + "%"
                                        color: Theming.surfaceVariantOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSmall
                                    }
                                }
                            }

                            RowLayout {
                                Layout.alignment: Qt.AlignVCenter
                                spacing: Theming.spacingSm

                                MatusSpinner {
                                    visible: networkRow.isConnectingNetwork
                                    color: Theming.primary
                                    font.pixelSize: Theming.iconSizeSm
                                    speed: 1000
                                    running: networkRow.isConnectingNetwork
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Text {
                                    visible: networkRow.isConnected && !networkRow.isConnectingNetwork
                                    text: "check_circle"
                                    color: Theming.primary
                                    font.family: Theming.fontFamilyIcon
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Text {
                                    visible: !networkRow.isConnected && networkRow.isSaved
                                    text: "bookmark"
                                    color: Theming.primary
                                    font.family: Theming.fontFamilyIcon
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Text {
                                    visible: networkRow.modelData.secured && !networkRow.isConnected
                                    text: "lock"
                                    color: Theming.surfaceVariantOn
                                    font.family: Theming.fontFamilyIcon
                                    font.pixelSize: Theming.iconSizeSm
                                    Layout.alignment: Qt.AlignVCenter
                                }

                                Text {
                                    visible: networkRow.isConnected && !networkRow.isConnectingNetwork
                                    text: "link_off"
                                    color: disconnectBtnMA.containsMouse ? Theming.error : Theming.surfaceVariantOn
                                    font.family: Theming.fontFamilyIcon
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
                                            MatusLogger.log("NetDetail", "Disconnect: " + networkRow.modelData.ssid);
                                            MatusServices.MatusNetworkService.disconnectWifi();
                                        }
                                    }
                                }

                                Text {
                                    visible: !networkRow.isConnected && networkRow.isSaved && !networkRow.isConnectingNetwork
                                    text: "delete"
                                    color: forgetBtnMA.containsMouse ? Theming.error : Theming.surfaceVariantOn
                                    font.family: Theming.fontFamilyIcon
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
                                            root.showConfirmPopup("Forget Network?", networkRow.modelData.ssid, "This device will not connect to this network automatically.", "Forget");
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
                                MatusLogger.log("NetDetail", "Click to connect: " + networkRow.modelData.ssid);
                                if (networkRow.modelData.secured && !networkRow.isSaved)
                                    root.showPasswordPopup(networkRow.modelData.ssid, networkRow.modelData.bssid);
                                else
                                    MatusServices.MatusNetworkService.connectToWifi(networkRow.modelData.ssid);
                            }
                        }
                    }
                }

                Item {
                    visible: MatusServices.MatusNetworkService.wifiEnabled && !MatusServices.MatusNetworkService.isScanning && MatusServices.MatusNetworkService.wifiNetworks.length === 0
                    width: parent.width
                    height: visible ? networksFlickable.height : 0

                    Column {
                        anchors.centerIn: parent
                        spacing: Theming.spacingMd

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "signal_wifi_0_bar"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: Theming.iconSizeXXl
                            opacity: Theming.opacityHint
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "No networks found"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeNormal
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Tap refresh to scan again"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            opacity: Theming.opacitySecondary
                        }
                    }
                }
            }
        }

        Item {
            visible: root._currentTab === 1
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true

            Column {
                anchors.centerIn: parent
                spacing: Theming.spacingMd

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "settings_ethernet"
                    color: MatusServices.MatusNetworkService.ethernetConnected ? Theming.primary : Theming.surfaceVariantOn
                    font.family: Theming.fontFamilyIcon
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

    Loader {
        id: wifiPasswordPopupLoader

        active: false
        onLoaded: {
            if (item) {
                if (root._passwordPopupNeeded) {
                    root._passwordPopupNeeded = false;
                    item.show();
                }
            }
        }

        sourceComponent: MatusConfirmPopup {
            barWindow: root.barWindow
            showInput: true
            inputPasswordToggle: true
            closeOnConfirm: false
            confirmColor: Theming.primary
            confirmTextColor: Theming.primaryOn
            title: "Wi-Fi Password"
            subtitle: root._pendingPasswordSsid
            inputLabel: "Password"
            confirmLabel: isSubmitting ? "Connecting..." : "Connect"
            confirmEnabled: inputText.length > 0 && !isSubmitting
            onConfirmed: {
                isSubmitting = true;
                errorMessage = "";
                MatusServices.MatusNetworkService.connectToWifi(root._pendingPasswordSsid, inputText, root._pendingPasswordBssid);
            }
            onCancelled: {
                MatusServices.MatusNetworkService.connectionStatus = "";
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
                MatusLogger.log("NetDetail", "Confirmed forget network");
                MatusServices.MatusNetworkService.forgetWifiNetwork(subtitle);
            }
        }
    }

    Connections {
        function onNetworksUpdated() {
            MatusLogger.log("NetDetail", "Networks updated, count: " + MatusServices.MatusNetworkService.wifiNetworks.length);
        }

        function onConnectionChanged() {
            MatusLogger.log("NetDetail", "Connection changed");
        }

        function onPasswordRequired(ssid) {
            MatusLogger.log("NetDetail", "Password required for: " + ssid);
            const network = MatusServices.MatusNetworkService.wifiNetworks.find(n => {
                return n.ssid === ssid;
            });
            root.showPasswordPopup(ssid, network ? network.bssid : "");
        }

        function onConnectionResult(status) {
            const popup = wifiPasswordPopupLoader.item;
            if (!popup || !popup.isSubmitting)
                return;

            if (status === "connected") {
                popup.isSubmitting = false;
                popup.errorMessage = "";
                popup.close();
            } else if (status === "invalid_password") {
                popup.isSubmitting = false;
                popup.errorMessage = "Wrong password. Try again.";
                popup.inputText = "";
                popup.forceFocusInput();
            } else if (status === "timeout") {
                popup.isSubmitting = false;
                popup.errorMessage = "Connection timed out.";
            } else if (status === "failed") {
                popup.isSubmitting = false;
                popup.errorMessage = "Connection failed. Try again.";
            }
        }

        target: MatusServices.MatusNetworkService
    }

    ConnectionStateBar {
        isError: {
            const s = MatusServices.MatusNetworkService.connectionStatus;
            return s === "invalid_password" || s === "timeout" || s === "failed";
        }
        active: MatusServices.MatusNetworkService.isConnecting
        statusText: {
            const status = MatusServices.MatusNetworkService.connectionStatus;
            if (status === "invalid_password")
                return "Wrong password";

            if (status === "password_required")
                return "Password required";

            if (status === "timeout")
                return "Connection timed out";

            if (status === "failed")
                return "Connection failed";

            if (status === "connected")
                return "Connected";

            if (MatusServices.MatusNetworkService.connectingSSID !== "")
                return "Connecting to " + MatusServices.MatusNetworkService.connectingSSID + "...";

            if (MatusServices.MatusNetworkService.isConnecting)
                return "Connecting...";

            return "";
        }
    }
}
