import "../../../Services" as MatusServices
import "../"
import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components

Rectangle {
    id: root

    property var barWindow: null
    property bool _passwordPopupNeeded: false
    property string _pendingPasswordSsid: ""
    property string _pendingPasswordBssid: ""
    property int _lastScanTime: 0
    property int _currentTab: 0

    function showPasswordPopup(targetSsid, targetBssid) {
        if (!wifiPasswordPopupLoader.active) {
            _passwordPopupNeeded = true;
            _pendingPasswordSsid = targetSsid;
            _pendingPasswordBssid = targetBssid;
            wifiPasswordPopupLoader.active = true;
            return ;
        }
        wifiPasswordPopupLoader.item.show(targetSsid, targetBssid);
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
                buttonHeight: Theming.barHeight // I like height 35, barHeight is exactly 35 with scaling
                fontSize: Theming.fontSizeSm
                iconSize: Theming.iconSizeSm
                model: [{
                    "text": "Wi-Fi",
                    "icon": "wifi"
                }, {
                    "text": "Ethernet",
                    "icon": "settings_ethernet"
                }]
                currentIndex: root._currentTab
                onSelected: function(index) {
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
                            font.pixelSize: Theming.iconSizeXl
                            opacity: Theming.opacityHint
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Wi-Fi is off"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Turn Wi-Fi on to scan"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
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

                Repeater {
                    id: networkRepeater

                    model: MatusServices.MatusNetworkService.wifiNetworks

                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool isConnected: modelData.ssid === MatusServices.MatusNetworkService.currentWifiSSID
                        readonly property bool isSaved: modelData.saved || (modelData.ssid in MatusServices.MatusNetworkService.ssidToConnectionName)
                        readonly property bool isConnectingNetwork: MatusServices.MatusNetworkService.isConnecting && modelData.ssid === MatusServices.MatusNetworkService.connectingSSID

                        visible: MatusServices.MatusNetworkService.wifiEnabled
                        width: networksColumn.width
                        height: 52
                        radius: Theming.radius
                        color: isConnected ? Theming.primaryContainer : (networkMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.surface)

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            visible: isConnected && networkMouseArea.containsMouse
                            color: Qt.rgba(Theming.primary.r, Theming.primary.g, Theming.primary.b, Theming.opacityHover)
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theming.spacingMd
                            anchors.rightMargin: Theming.spacingMd
                            spacing: Theming.spacingSm

                            Text {
                                text: {
                                    const sig = modelData.signal;
                                    if (sig >= 66)
                                        return "network_wifi";

                                    if (sig >= 33)
                                        return "network_wifi_2_bar";

                                    return "network_wifi_1_bar";
                                }
                                color: isConnected ? Theming.primary : Theming.surfaceOn
                                font.family: Theming.fontFamilyIcon
                                font.pixelSize: Theming.iconSize
                                Layout.alignment: Qt.AlignVCenter
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    text: modelData.ssid || "Hidden Network"
                                    color: Theming.surfaceOn
                                    font.family: Theming.fontFamily
                                    font.pixelSize: Theming.fontSizeSm
                                    font.bold: isConnected
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }

                                Row {
                                    spacing: Theming.spacing

                                    Text {
                                        text: {
                                            if (isConnectingNetwork)
                                                return "Connecting...";

                                            return isConnected ? "Connected" : (modelData.secured ? "Secured" : "Open");
                                        }
                                        color: isConnectingNetwork ? Theming.primary : Theming.surfaceVariantOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSm
                                    }

                                    Text {
                                        text: "\u2022"
                                        color: Theming.surfaceVariantOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSm
                                        visible: isSaved
                                    }

                                    Text {
                                        text: "Saved"
                                        color: Theming.primary
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSm
                                        visible: isSaved
                                    }

                                    Text {
                                        text: "\u2022"
                                        color: Theming.surfaceVariantOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSm
                                    }

                                    Text {
                                        text: modelData.signal + "%"
                                        color: Theming.surfaceVariantOn
                                        font.family: Theming.fontFamily
                                        font.pixelSize: Theming.fontSizeSm
                                    }
                                }
                            }

                            Text {
                                visible: isConnectingNetwork
                                text: "sync"
                                color: Theming.primary
                                font.family: Theming.fontFamilyIcon
                                font.pixelSize: Theming.iconSizeSm
                                Layout.alignment: Qt.AlignVCenter

                                RotationAnimator on rotation {
                                    running: isConnectingNetwork
                                    loops: Animation.Infinite
                                    from: 0
                                    to: 360
                                    duration: 1000
                                }
                            }

                            Text {
                                visible: isConnected && !isConnectingNetwork
                                text: "check_circle"
                                color: Theming.primary
                                font.family: Theming.fontFamilyIcon
                                font.pixelSize: Theming.iconSizeSm
                                Layout.alignment: Qt.AlignVCenter
                            }

                            Text {
                                visible: !isConnected && isSaved
                                text: "bookmark"
                                color: Theming.primary
                                font.family: Theming.fontFamilyIcon
                                font.pixelSize: Theming.fontSize
                                Layout.alignment: Qt.AlignVCenter
                            }

                            Text {
                                visible: modelData.secured && !isConnected
                                text: "lock"
                                color: Theming.surfaceVariantOn
                                font.family: Theming.fontFamilyIcon
                                font.pixelSize: Theming.fontSize
                                Layout.alignment: Qt.AlignVCenter
                            }

                            Text {
                                visible: isConnected && !isConnectingNetwork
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
                                    onClicked: function(mouse) {
                                        mouse.accepted = true;
                                        MatusLogger.log("NetDetail", "Disconnect: " + modelData.ssid);
                                        MatusServices.MatusNetworkService.disconnectWifi();
                                    }
                                }
                            }

                            Text {
                                visible: !isConnected && isSaved && !isConnectingNetwork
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
                                    onClicked: function(mouse) {
                                        mouse.accepted = true;
                                        root.showConfirmPopup("Forget Network?", modelData.ssid, "This device will not connect to this network automatically.", "Forget");
                                    }
                                }
                            }
                        }

                        MouseArea {
                            id: networkMouseArea

                            z: -1
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: !isConnected && !MatusServices.MatusNetworkService.isConnecting ? Qt.PointingHandCursor : Qt.ArrowCursor
                            enabled: !isConnected && !MatusServices.MatusNetworkService.isConnecting
                            onClicked: function(mouse) {
                                mouse.accepted = true;
                                MatusLogger.log("NetDetail", "Click to connect: " + modelData.ssid);
                                if (modelData.secured && !isSaved)
                                    root.showPasswordPopup(modelData.ssid, modelData.bssid);
                                else
                                    MatusServices.MatusNetworkService.connectToWifi(modelData.ssid);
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
                            font.pixelSize: Theming.iconSizeXl
                            opacity: Theming.opacityHint
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "No networks found"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Tap refresh to scan again"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSm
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
                    font.pixelSize: Theming.iconSizeXl
                    opacity: MatusServices.MatusNetworkService.ethernetConnected ? 1 : Theming.opacityHint
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: MatusServices.MatusNetworkService.ethernetConnected ? "Ethernet Connected" : "Ethernet Disconnected"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                }

                Text {
                    visible: MatusServices.MatusNetworkService.ethernetConnected && MatusServices.MatusNetworkService.ethernetName
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: MatusServices.MatusNetworkService.ethernetName || ""
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                    opacity: Theming.opacitySecondary
                }

                Text {
                    visible: MatusServices.MatusNetworkService.ethernetConnected && MatusServices.MatusNetworkService.ethernetIP
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: MatusServices.MatusNetworkService.ethernetIP || ""
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamilyMono
                    font.pixelSize: Theming.fontSizeSm
                    opacity: Theming.opacitySecondary
                }

                Text {
                    visible: !MatusServices.MatusNetworkService.ethernetConnected
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Connect an Ethernet cable"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                    opacity: Theming.opacitySecondary
                }
            }
        }
    }

    Loader {
        id: wifiPasswordPopupLoader

        active: false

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

        onLoaded: {
            if (item) {
                if (root._passwordPopupNeeded) {
                    root._passwordPopupNeeded = false;
                    item.show("Wi-Fi Password", root._pendingPasswordSsid, "", "Connect");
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
            const network = MatusServices.MatusNetworkService.wifiNetworks.find((n) => {
                return n.ssid === ssid;
            });
            root.showPasswordPopup(ssid, network ? network.bssid : "");
        }

        function onConnectionResult(status) {
            const popup = wifiPasswordPopupLoader.item;
            if (!popup || !popup.isSubmitting)
                return ;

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

    Rectangle {
        id: connectionStateBar

        readonly property bool _isError: {
            const s = MatusServices.MatusNetworkService.connectionStatus;
            return s === "invalid_password" || s === "timeout" || s === "failed";
        }

        visible: {
            const s = MatusServices.MatusNetworkService.connectionStatus;
            return MatusServices.MatusNetworkService.isConnecting || s !== "";
        }
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theming.spacingMd
        anchors.bottomMargin: Theming.spacingMd
        height: connectingRow.height + Theming.spacingSm
        radius: Theming.radius
        color: Theming.surfaceContainerHighest
        opacity: 0
        onVisibleChanged: {
            opacity = visible ? 1 : 0;
        }

        Row {
            id: connectingRow

            anchors.centerIn: parent
            spacing: Theming.spacingSm

            Text {
                text: {
                    if (connectionStateBar._isError)
                        return "error";

                    if (MatusServices.MatusNetworkService.connectionStatus === "connected")
                        return "check_circle";

                    return "sync";
                }
                color: connectionStateBar._isError ? Theming.error : Theming.primary
                font.family: Theming.fontFamilyIcon
                font.pixelSize: Theming.iconSizeSm
                anchors.verticalCenter: parent.verticalCenter

                RotationAnimator on rotation {
                    running: MatusServices.MatusNetworkService.isConnecting
                    loops: Animation.Infinite
                    from: 0
                    to: 360
                    duration: 1000
                }
            }

            Text {
                text: {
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

                    return "Connecting...";
                }
                color: connectionStateBar._isError ? Theming.error : Theming.primary
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Theming.plainDurationShort4
            }
        }
    }
}
