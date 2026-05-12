import "../../../Services" as MatusServices
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property var barWindow: null

    function showPasswordPopup(targetSsid, targetBssid) {
        if (!wifiPasswordPopupLoader.item)
            return ;

        wifiPasswordPopupLoader.item.show(targetSsid, targetBssid);
    }

    implicitHeight: contentColumn.height + Theming.spacingMd * 2
    radius: Theming.radius
    color: Theming.surfaceContainerHigh
    border.color: Theming.outlineVariant
    border.width: 1
    Component.onCompleted: {
        MatusServices.MatusNetworkService.addRef();
        MatusLogger.log("NetDetail", "Network detail widget initialized");
    }
    Component.onDestruction: {
        MatusServices.MatusNetworkService.removeRef();
    }

    // Context menu for network actions
    Menu {
        id: networkContextMenu

        property string currentSSID: ""
        property bool currentSecured: false
        property bool currentConnected: false
        property bool currentSaved: false
        property string currentBssid: ""

        width: 160
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutsideParent
        onClosed: {
            currentSSID = "";
            currentSecured = false;
            currentConnected = false;
            currentSaved = false;
            currentBssid = "";
        }

        MenuItem {
            id: connectDisconnectItem

            height: 36
            text: networkContextMenu.currentConnected ? "Disconnect" : "Connect"
            onTriggered: {
                if (networkContextMenu.currentConnected) {
                    MatusServices.MatusNetworkService.disconnectWifi();
                } else {
                    // Check if we need password
                    if (networkContextMenu.currentSecured && !networkContextMenu.currentSaved)
                        root.showPasswordPopup(networkContextMenu.currentSSID, networkContextMenu.currentBssid);
                    else
                        MatusServices.MatusNetworkService.connectToWifi(networkContextMenu.currentSSID);
                }
            }

            contentItem: Text {
                text: connectDisconnectItem.text
                color: networkContextMenu.currentConnected ? Theming.error : Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                leftPadding: Theming.spacingSm
                verticalAlignment: Text.AlignVCenter
            }

            background: Rectangle {
                color: connectDisconnectItem.hovered ? Theming.surfaceContainerHighest : "transparent"
                radius: Theming.radius / 2
            }

        }

        MenuItem {
            id: forgetItem

            height: networkContextMenu.currentSaved || networkContextMenu.currentConnected ? 36 : 0
            visible: networkContextMenu.currentSaved || networkContextMenu.currentConnected
            text: "Forget Network"
            onTriggered: {
                MatusServices.MatusNetworkService.forgetWifiNetwork(networkContextMenu.currentSSID);
            }

            contentItem: Text {
                text: forgetItem.text
                color: Theming.error
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                leftPadding: Theming.spacingSm
                verticalAlignment: Text.AlignVCenter
            }

            background: Rectangle {
                color: forgetItem.hovered ? Qt.rgba(Theming.error.r, Theming.error.g, Theming.error.b, 0.1) : "transparent"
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

    Column {
        id: contentColumn

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingSm

        RowLayout {
            width: parent.width

            Text {
                text: "Wi-Fi Networks"
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
                font.bold: true
                Layout.fillWidth: true
            }

            // Scanning indicator
            Rectangle {
                visible: MatusServices.MatusNetworkService.isScanning
                width: 20
                height: 20
                radius: 10
                color: "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "sync"
                    color: Theming.primary
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: 16

                    RotationAnimator on rotation {
                        running: MatusServices.MatusNetworkService.isScanning
                        loops: Animation.Infinite
                        from: 0
                        to: 360
                        duration: 1000
                    }

                }

            }

            // Refresh button
            Text {
                text: "refresh"
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamilyIcon
                font.pixelSize: 16
                Layout.alignment: Qt.AlignVCenter

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        MatusLogger.log("NetDetail", "Manual refresh triggered");
                        MatusServices.MatusNetworkService.scanWifi();
                    }
                }

            }

        }

        Item {
            width: parent.width
            height: wifiOffView.visible ? wifiOffView.height : (networkList.height > 0 ? networkList.height : emptyView.height)

            Column {
                id: wifiOffView

                visible: !MatusServices.MatusNetworkService.wifiEnabled
                width: parent.width
                spacing: Theming.spacingMd

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "signal_wifi_off"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamilyIcon
                    font.pixelSize: 32
                    opacity: 0.5
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Wi-Fi is off"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: enableWifiText.contentWidth + Theming.spacingMd * 2
                    height: enableWifiText.contentHeight + Theming.spacingSm * 2
                    radius: height / 2
                    color: enableWifiArea.containsMouse ? Qt.darker(Theming.primary, 1.1) : Theming.primary
                    border.width: 0

                    Text {
                        id: enableWifiText

                        anchors.centerIn: parent
                        text: "Enable Wi-Fi"
                        color: Theming.primaryOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                        font.bold: true
                    }

                    MouseArea {
                        id: enableWifiArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            MatusLogger.log("NetDetail", "Enable Wi-Fi clicked");
                            MatusServices.MatusNetworkService.enableWifiDevice();
                        }
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: 150
                        }

                    }

                }

            }

            Column {
                id: emptyView

                visible: MatusServices.MatusNetworkService.wifiEnabled && networkList.count === 0 && !MatusServices.MatusNetworkService.isScanning
                width: parent.width

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "No networks found"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSm
                }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: scanAgainText.contentWidth + Theming.spacingMd * 2
                    height: scanAgainText.contentHeight + Theming.spacingSm * 2
                    radius: height / 2
                    color: Theming.surfaceContainer
                    border.width: 1
                    border.color: Theming.outlineVariant

                    Text {
                        id: scanAgainText

                        anchors.centerIn: parent
                        text: "Scan Again"
                        color: Theming.primary
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSm
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            MatusLogger.log("NetDetail", "Scan again clicked");
                            MatusServices.MatusNetworkService.scanWifi();
                        }
                    }

                }

            }

            ListView {
                id: networkList

                visible: MatusServices.MatusNetworkService.wifiEnabled && count > 0
                width: parent.width
                height: Math.min(contentHeight, 280)
                clip: true
                spacing: 4
                model: MatusServices.MatusNetworkService.wifiNetworks
                interactive: contentHeight > height

                delegate: Rectangle {
                    required property var modelData
                    readonly property bool isConnected: modelData.ssid === MatusServices.MatusNetworkService.currentWifiSSID
                    readonly property bool isSaved: modelData.saved || (modelData.ssid in MatusServices.MatusNetworkService.ssidToConnectionName)
                    readonly property bool isConnectingNetwork: MatusServices.MatusNetworkService.isConnecting && modelData.ssid === MatusServices.MatusNetworkService.connectingSSID

                    width: networkList.width
                    height: 52
                    radius: Theming.radius
                    color: networkMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.surface
                    border.color: isConnected ? Theming.primary : Theming.outlineVariant
                    border.width: isConnected ? 2 : 1

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theming.spacingMd
                        anchors.rightMargin: Theming.spacingMd
                        spacing: Theming.spacingSm

                        // Signal strength icon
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
                            font.pixelSize: 18
                            Layout.alignment: Qt.AlignVCenter
                        }

                        // Network info column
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
                                spacing: 8

                                Text {
                                    text: {
                                        if (isConnectingNetwork)
                                            return "Connecting...";

                                        return isConnected ? "Connected" : (modelData.secured ? "Secured" : "Open");
                                    }
                                    color: isConnectingNetwork ? Theming.primary : Theming.surfaceVariantOn
                                    font.family: Theming.fontFamily
                                    font.pixelSize: Theming.fontSizeSm - 2
                                }

                                Text {
                                    text: "•"
                                    color: Theming.surfaceVariantOn
                                    font.family: Theming.fontFamily
                                    font.pixelSize: Theming.fontSizeSm - 2
                                    visible: isSaved
                                }

                                Text {
                                    text: "Saved"
                                    color: Theming.primary
                                    font.family: Theming.fontFamily
                                    font.pixelSize: Theming.fontSizeSm - 2
                                    visible: isSaved
                                }

                                Text {
                                    text: "•"
                                    color: Theming.surfaceVariantOn
                                    font.family: Theming.fontFamily
                                    font.pixelSize: Theming.fontSizeSm - 2
                                }

                                Text {
                                    text: modelData.signal + "%"
                                    color: Theming.surfaceVariantOn
                                    font.family: Theming.fontFamily
                                    font.pixelSize: Theming.fontSizeSm - 2
                                }

                            }

                        }

                        // Status icons
                        Text {
                            visible: isConnectingNetwork
                            text: "sync"
                            color: Theming.primary
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: 16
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
                            font.pixelSize: 16
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            visible: !isConnected && isSaved
                            text: "bookmark"
                            color: Theming.primary
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: 14
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Text {
                            visible: modelData.secured && !isConnected
                            text: "lock"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: 14
                            Layout.alignment: Qt.AlignVCenter
                        }

                        // Options button (three dots)
                        Text {
                            id: optionsButton

                            text: "more_vert"
                            color: Theming.surfaceVariantOn
                            font.family: Theming.fontFamilyIcon
                            font.pixelSize: 16
                            Layout.alignment: Qt.AlignVCenter

                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -8
                                cursorShape: Qt.PointingHandCursor
                                enabled: !MatusServices.MatusNetworkService.isConnecting
                                onClicked: function(mouse) {
                                    mouse.accepted = true;
                                    networkContextMenu.currentSSID = modelData.ssid;
                                    networkContextMenu.currentSecured = modelData.secured;
                                    networkContextMenu.currentConnected = isConnected;
                                    networkContextMenu.currentSaved = isSaved;
                                    networkContextMenu.currentBssid = modelData.bssid || "";
                                    // Position menu near the button
                                    const pos = mapToItem(null, width, height);
                                    networkContextMenu.popup();
                                    networkContextMenu.x = pos.x - networkContextMenu.width + width;
                                    networkContextMenu.y = pos.y;
                                }
                            }

                        }

                    }

                    // Main click area for connect/disconnect
                    MouseArea {
                        id: networkMouseArea

                        anchors.fill: parent
                        anchors.rightMargin: optionsButton.width + 16
                        hoverEnabled: true
                        cursorShape: MatusServices.MatusNetworkService.isConnecting ? Qt.BusyCursor : Qt.PointingHandCursor
                        enabled: !MatusServices.MatusNetworkService.isConnecting
                        onClicked: function(mouse) {
                            mouse.accepted = true;
                            if (isConnected) {
                                MatusLogger.log("NetDetail", "Click on connected network: " + modelData.ssid);
                                // Don't disconnect on click, show context menu instead
                                networkContextMenu.currentSSID = modelData.ssid;
                                networkContextMenu.currentSecured = modelData.secured;
                                networkContextMenu.currentConnected = true;
                                networkContextMenu.currentSaved = isSaved;
                                networkContextMenu.currentBssid = modelData.bssid || "";
                                const pos = mapToItem(null, width, height);
                                networkContextMenu.popup();
                                networkContextMenu.x = pos.x - networkContextMenu.width;
                                networkContextMenu.y = pos.y;
                            } else {
                                MatusLogger.log("NetDetail", "Click to connect: " + modelData.ssid);
                                // Check if network needs password
                                if (modelData.secured && !isSaved)
                                    root.showPasswordPopup(modelData.ssid, modelData.bssid);
                                else
                                    MatusServices.MatusNetworkService.connectToWifi(modelData.ssid);
                            }
                        }
                    }

                }

            }

        }

    }

    // Password popup loader
    Loader {
        id: wifiPasswordPopupLoader

        active: true
        source: "MatusWifiPasswordPopup.qml"
        onLoaded: {
            if (item)
                item.barWindow = root.barWindow;

        }
    }

    // Bind barWindow property to popup
    Binding {
        target: wifiPasswordPopupLoader.item
        property: "barWindow"
        value: root.barWindow
        when: wifiPasswordPopupLoader.item !== null
    }

    // Connection monitoring - refresh UI when connections change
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

        target: MatusServices.MatusNetworkService
    }

    // Connection state display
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
        color: _isError ? Qt.rgba(Theming.error.r, Theming.error.g, Theming.error.b, 0.1) : Qt.rgba(Theming.primary.r, Theming.primary.g, Theming.primary.b, 0.1)
        border.width: 1
        border.color: _isError ? Theming.error : Theming.primary
        opacity: 0
        onVisibleChanged: {
            if (visible)
                opacity = 1;
            else
                opacity = 0;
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
                font.pixelSize: 16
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
                duration: 200
            }

        }

    }

}
