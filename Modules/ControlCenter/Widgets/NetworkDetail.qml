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

    property var barWindow: null
    property bool _passwordPopupNeeded: false
    property string _pendingPasswordSsid: ""
    property string _pendingPasswordBssid: ""
    property bool _progressVisible: false
    property bool _manualScan: false

    // Ethernet takes priority over Wi-Fi: when an ethernet link is up the
    // detail shows the ethernet status, otherwise the Wi-Fi network list.
    readonly property bool showEthernet: MatusServices.MatusNetworkService.ethernetConnected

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
    // Scan when the detail opens; the detail's Loader (MatusControlRow)
    // keeps the item alive only while expanded (+ collapse animation), so
    // onCompleted fires per-open.
    Component.onCompleted: {
        MatusLogger.log("NetDetail", "Network detail opened, triggering scan");
        if (!root.showEthernet) {
            if (MatusServices.MatusNetworkService.wifiEnabled) {
                MatusServices.MatusNetworkService.scanWifi();
            } else {
                offCookie._leapRotation = offCookie._leapStartAngle;
                offCookie._springSettled = false;
                offSpringClock.restart();
            }
        }
    }

    // Stop scanning when the detail closes (scannerEnabled is now the source of
    // truth; stopScan() sets it false on the device).
    Component.onDestruction: {
        if (MatusServices.MatusNetworkService.isScanning)
            MatusServices.MatusNetworkService.stopScan();
    }

    // Visual-only: delay the progress bar on scan start, cap it at 7s max so
    // the detail doesn't look like it's perpetually scanning.
    Timer {
        id: progressShowDelay

        interval: 700
        repeat: false
        onTriggered: {
            if (MatusServices.MatusNetworkService.isScanning) {
                root._progressVisible = true;
                progressHideTimer.restart();
            }
        }
    }

    Timer {
        id: progressHideTimer

        interval: 7000
        repeat: false
        onTriggered: root._progressVisible = false
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: Theming.spacingSm
        anchors.bottomMargin: Theming.spacingMd
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingSm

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
                running: root._progressVisible
            }

            MouseArea {
                id: scanHeaderMA

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                enabled: !MatusServices.MatusNetworkService.isScanning
                onClicked: {
                    MatusLogger.log("NetDetail", "Rescan via header tap");
                    root._manualScan = true;
                    MatusServices.MatusNetworkService.scanWifi();
                }
            }
        }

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

                Item {
                    visible: !MatusServices.MatusNetworkService.wifiEnabled
                    width: parent.width
                    height: visible ? networksFlickable.height : 0

                    // Cookie9Sided must be square — ShapeCanvas scales by
                    // min(w,h) when polygonIsNormalized, so we size to content
                    // rather than filling the wide Item. The lift offsets for
                    // the toggle row above so the blob hits visual center.
                    MaterialShape {
                        id: offCookie

                        readonly property real _stiffness: 180
                        readonly property real _dampingRatio: 0.99
                        readonly property real _visibilityThreshold: 0.005
                        readonly property real _leapStartAngle: -35
                        readonly property real _springWn: Math.sqrt(_stiffness)
                        readonly property real _springWd: _springWn * Math.sqrt(1 - _dampingRatio * _dampingRatio)
                        readonly property real _springZa: _dampingRatio * _springWn
                        readonly property real _springR: _springZa / _springWd
                        readonly property real _springDuration: Math.log(_visibilityThreshold * Math.sqrt(1 - _dampingRatio * _dampingRatio)) / (-_springZa)

                        property real _leapRotation: 0
                        property bool _springSettled: true

                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: -Theming.spacingMd
                        shape: MaterialShape.Shape.Cookie9Sided
                        color: Theming.primaryContainer
                        implicitSize: 150 * Theming.paddingMultiplier
                        transformOrigin: Item.Center
                        opacity: MatusServices.MatusNetworkService.wifiEnabled ? 0 : 1
                        rotation: _leapRotation

                        // One-shot spring settle — mirrors MaterialLoadingIndicator's
                        // morph leap physics (stiffness 180, dampingRatio 0.99). The
                        // cookie appears pre-rotated and springs to rest with a slight
                        // overshoot, matching the shape-morph spin feel.
                        Behavior on opacity {
                            NumberAnimation {
                                duration: Theming.plainDurationMedium3
                            }
                        }

                        ElapsedTimer {
                            id: offSpringClock
                        }

                        FrameAnimation {
                            running: !offCookie._springSettled
                            onTriggered: {
                                const t = offSpringClock.elapsed();
                                if (t >= offCookie._springDuration) {
                                    offCookie._leapRotation = 0;
                                    offCookie._springSettled = true;
                                    return;
                                }
                                const decay = Math.exp(-offCookie._springZa * t);
                                const pos = 1 - decay * (Math.cos(offCookie._springWd * t) + offCookie._springR * Math.sin(offCookie._springWd * t));
                                offCookie._leapRotation = offCookie._leapStartAngle * (1 - pos);
                            }
                        }

                        Column {
                            anchors.centerIn: parent
                            transformOrigin: Item.Center
                            rotation: -parent.rotation
                            spacing: Theming.spacingMd

                            MatusIcon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "signal_wifi_off"
                                color: Theming.primaryContainerOn
                                font.pixelSize: Theming.iconSizeXXl
                                opacity: Theming.opacityNearFull
                            }

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "Wi-Fi is off"
                                color: Theming.primaryContainerOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeNormal
                            }
                        }
                    }
                }

                Repeater {
                    id: networkRepeater

                    model: MatusServices.MatusNetworkService.wifiNetworks

                    delegate: ClippingRectangle {
                        id: networkRow

                        required property var modelData
                        required property int index
                        readonly property bool isLast: index === networkRepeater.count - 1
                        readonly property bool isConnected: modelData.ssid === MatusServices.MatusNetworkService.currentWifiSSID
                        readonly property bool isSaved: modelData.saved
                        readonly property bool isConnectingNetwork: MatusServices.MatusNetworkService.isConnecting && modelData.ssid === MatusServices.MatusNetworkService.connectingSSID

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
                                    const sig = networkRow.modelData.signal;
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
                                        color: networkRow.isConnected || networkRow.isConnectingNetwork ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                                        //color: networkRow.isConnectingNetwork ? Theming.primary : Theming.surfaceVariantOn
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
                                    visible: networkRow.modelData.secured && !networkRow.isConnected && !networkRow.isConnectingNetwork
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
                                            MatusLogger.log("NetDetail", "Disconnect: " + networkRow.modelData.ssid);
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

                        MatusIcon {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "signal_wifi_0_bar"
                            color: Theming.surfaceVariantOn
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
                            text: "Tap \"Wi-Fi Networks\" to scan again"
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
            mode: MatusConfirmPopup.Mode.Password
            confirmColor: Theming.primary
            confirmTextColor: Theming.primaryOn
            title: "Wi-Fi Password"
            subtitle: root._pendingPasswordSsid
            inputLabel: "Password"
            confirmLabel: "Connect"
            confirmEnabled: inputText.length > 0
            onConfirmed: {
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

        // Wifi toggled off while detail open: stop scanning (no-op if already stopped)
        // and trigger the spring-leap entrance on the cookie.
        function onWifiEnabledChanged() {
            if (!MatusServices.MatusNetworkService.wifiEnabled) {
                if (MatusServices.MatusNetworkService.isScanning)
                    MatusServices.MatusNetworkService.stopScan();
                offCookie._leapRotation = offCookie._leapStartAngle;
                offCookie._springSettled = false;
                offSpringClock.restart();
            } else if (!root.showEthernet) {
                MatusServices.MatusNetworkService.scanWifi();
            }
        }

        function onIsScanningChanged() {
            if (MatusServices.MatusNetworkService.isScanning) {
                if (root._manualScan) {
                    root._manualScan = false;
                    root._progressVisible = true;
                    progressHideTimer.restart();
                } else {
                    progressShowDelay.restart();
                }
            } else {
                root._progressVisible = false;
                root._manualScan = false;
                progressShowDelay.stop();
                progressHideTimer.stop();
            }
        }

        target: MatusServices.MatusNetworkService
    }

    ConnectionStateBar {
        isError: {
            const s = MatusServices.MatusNetworkService.connectionStatus;
            return s === "invalid_password" || s === "timeout" || s === "failed";
        }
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

            return "";
        }
    }
}
