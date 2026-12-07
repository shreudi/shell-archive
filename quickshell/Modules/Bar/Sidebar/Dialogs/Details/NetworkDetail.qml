pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Bar.Sidebar.Dialogs.Details.Components

Rectangle {
    id: root

    // --- Public API ---
    property var bar: null

    // --- Local State ---
    property string pendingPasswordSsid: ""
    property string pendingPasswordBssid: ""
    property string pendingEnterpriseSsid: ""
    property bool progressVisible: false
    property bool manualScan: false
    property bool scanStarted: false
    property var savedNets: []
    property var availNets: []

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

    // Warm-detail expansion hook (called by MatusDetailHost on every expand).
    function detailExpanded() {
        root.openLifecycle()
    }

    // Open-time lifecycle — run on cold load (Component.onCompleted) AND on
    // every expand. A quick popout reopen cancels MatusDetailHost's flush, so
    // warm content survives holder closes and Component.onCompleted never
    // re-runs; without this hook the detail would keep the previous session's
    // stale scan results and terminal status feedback ("Connected", errors).
    function openLifecycle() {
        root._rebuildSections()
        if (MatusNetworkService.hasTerminalStatus)
            MatusNetworkService.connectionStatus = ""
        if (root.showEthernet)
            return
        if (!MatusNetworkService.wifiEnabled) {
            offCookie.triggerLeap()
            return
        }
        root.scanStarted = true
        if (MatusNetworkService.isScanning)
            // scan kept running while warm — revive visuals only
            progressShowDelay.restart()
        else
            MatusNetworkService.scanWifi()
    }

    // Split the synced wifi model into saved (connected first) / nearby
    // sections. ListModel data changes don't notify bindings, so this runs
    // from the service's networksUpdated signal instead of a binding.
    function _rebuildSections() {
        const m = MatusNetworkService.wifiNetworks
        const all = []
        for (let i = 0; i < m.count; i++)
            all.push(m.get(i))
        root.savedNets = all.filter(n => n.connected || n.saved)
        root.availNets = all.filter(n => !n.saved && !n.connected)
    }

    function showPasswordPopup(targetSsid, targetBssid) {
        pendingPasswordSsid = targetSsid
        pendingPasswordBssid = targetBssid
        wifiPasswordPopup.show()
    }

    function showEnterprisePopup(targetSsid) {
        pendingEnterpriseSsid = targetSsid
        wifiEnterprisePopup.show()
    }

    anchors.fill: parent
    color: "transparent"

    // Scan lifecycle: start scan on first open; it keeps running while the
    // detail stays warm and is stopped when the holder flushes the content.
    Component.onCompleted: {
        MatusLogger.log("NetDetail", "Network detail opened, triggering scan")
        root.openLifecycle()
    }

    Component.onDestruction: {
        if (MatusNetworkService.isScanning)
            MatusNetworkService.stopScan()
    }

    // Progress bar delayed reveal on scan
    Timer {
        id: progressShowDelay

        interval: 700
        repeat: false
        onTriggered: {
            if (MatusNetworkService.isScanning) {
                root.progressVisible = true
                progressHideTimer.restart()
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
        anchors.topMargin: Theming.spacingMd
        anchors.bottomMargin: Theming.spacingMd
        anchors.leftMargin: Theming.spacingSm
        anchors.rightMargin: Theming.spacingSm
        spacing: Theming.spacingSm

        // Scrollable section list
        MatusFadeFlickable {
            visible: !root.showEthernet && MatusNetworkService.wifiEnabled
            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: sectionsColumn.implicitHeight
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            fadeTop: false

            // Inset so hover-scaled rows stay inside the clip bounds
            Column {
                id: sectionsColumn

                x: Theming.spacing
                width: parent.width - 2 * Theming.spacing
                spacing: Theming.spacingMd

                // Saved networks section — connected network listed first
                Column {
                    visible: root.savedNets.length > 0
                    width: parent.width
                    spacing: 2 * Theming.spacingXs

                    DeviceListSectionHeader {
                        label: "Saved networks"
                    }

                    Repeater {
                        id: savedRepeater

                        model: root.savedNets

                        delegate: NetworkDeviceRow {
                            ssid: modelData.ssid ?? ""
                            signal: modelData.signal ?? 0
                            secured: modelData.secured ?? false
                            enterprise: modelData.enterprise ?? false
                            saved: modelData.saved ?? false
                            first: index === 0
                            last: index === savedRepeater.count - 1
                            isConnected: modelData.connected ?? false
                            isConnectingNetwork: MatusNetworkService.isConnecting && ssid === MatusNetworkService.connectingSSID
                            interactive: !(modelData.connected ?? false) && !MatusNetworkService.isConnecting

                            onConnectRequested: {
                                MatusLogger.log("NetDetail", "Connect: " + ssid)
                                if (enterprise)
                                    root.showEnterprisePopup(ssid)
                                else if (secured && !saved)
                                    root.showPasswordPopup(ssid, "")
                                else
                                    MatusNetworkService.connectToWifi(ssid)
                            }
                            onDisconnectRequested: {
                                MatusLogger.log("NetDetail", "Disconnect: " + ssid)
                                MatusNetworkService.disconnectWifi()
                            }
                            onForgetRequested: {
                                confirmPopup.show("Forget Network?", ssid, "This device will not connect to this network automatically.", "Forget")
                            }
                        }
                    }
                }

                // Available networks section
                Column {
                    width: parent.width
                    spacing: 2 * Theming.spacingXs

                    DeviceListSectionHeader {
                        label: "Available networks"
                        interactive: !MatusNetworkService.isScanning
                        onClicked: {
                            MatusLogger.log("NetDetail", "Rescan via header tap")
                            root.manualScan = true
                            MatusNetworkService.scanWifi()
                        }
                    }

                    Repeater {
                        id: availRepeater

                        model: root.availNets

                        delegate: NetworkDeviceRow {
                            ssid: modelData.ssid ?? ""
                            signal: modelData.signal ?? 0
                            secured: modelData.secured ?? false
                            enterprise: modelData.enterprise ?? false
                            saved: false
                            first: index === 0
                            last: index === availRepeater.count - 1
                            isConnectingNetwork: MatusNetworkService.isConnecting && ssid === MatusNetworkService.connectingSSID
                            interactive: !MatusNetworkService.isConnecting

                            onConnectRequested: {
                                MatusLogger.log("NetDetail", "Connect: " + ssid)
                                if (enterprise)
                                    root.showEnterprisePopup(ssid)
                                else if (secured)
                                    root.showPasswordPopup(ssid, "")
                                else
                                    MatusNetworkService.connectToWifi(ssid)
                            }
                            onDisconnectRequested: {
                                MatusLogger.log("NetDetail", "Disconnect: " + ssid)
                                MatusNetworkService.disconnectWifi()
                            }
                        }
                    }

                    // Empty hint after a finished scan with no results
                    MatusText {
                        visible: root.availNets.length === 0 && root.scanStarted && !MatusNetworkService.isScanning
                        width: parent.width
                        topPadding: Theming.spacingSm
                        bottomPadding: Theming.spacing
                        leftPadding: Theming.spacing
                        text: "No networks found"
                        color: Theming.surfaceVariantOn
                        size: Theming.fontSizeSmaller
                        opacity: Theming.opacityHint
                    }

                    // Rescan action when a finished scan found nothing
                    Item {
                        visible: root.availNets.length === 0 && root.scanStarted && !MatusNetworkService.isScanning
                        width: parent.width
                        height: visible ? rescanButton.height : 0

                        MatusButton {
                            id: rescanButton

                            anchors.centerIn: parent
                            size: MatusButton.Size.S
                            iconName: "refresh"
                            text: "Rescan"
                            textAlignment: Text.AlignHCenter
                            onClicked: {
                                MatusLogger.log("NetDetail", "Rescan via button")
                                root.manualScan = true
                                MatusNetworkService.scanWifi()
                            }
                        }
                    }
                }
            }
        }

        // Wi-Fi off placeholder with cookie animation
        Item {
            visible: !root.showEthernet && !MatusNetworkService.wifiEnabled
            Layout.fillWidth: true
            Layout.fillHeight: true

            MaterialStateCookie {
                id: offCookie

                opacity: MatusNetworkService.wifiEnabled ? 0 : 1
                shape: MaterialShape.Shape.Cookie6Sided
                size: 190 * Theming.paddingMultiplier
                contentMode: MaterialStateCookie.ContentMode.IconAndText
                iconName: "signal_wifi_off"
                labelText: "Wi-Fi off"
                verticalCenterOffset: -Theming.spacingSm // move slightly up

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.SlowEffects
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

                MatusText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: MatusNetworkService.ethernetConnected ? "Ethernet Connected" : "Ethernet Disconnected"
                    color: Theming.surfaceVariantOn
                    size: Theming.fontSizeNormal
                }

                MatusText {
                    visible: MatusNetworkService.ethernetConnected && MatusNetworkService.ethernetName
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: MatusNetworkService.ethernetName || ""
                    color: Theming.surfaceVariantOn
                    size: Theming.fontSizeSmall
                    opacity: Theming.opacitySecondary
                }

                MatusText {
                    visible: MatusNetworkService.ethernetConnected && MatusNetworkService.ethernetIP
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: MatusNetworkService.ethernetIP || ""
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamilyMono
                    size: Theming.fontSizeSmall
                    opacity: Theming.opacitySecondary
                }

                MatusText {
                    visible: !MatusNetworkService.ethernetConnected
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Connect an Ethernet cable"
                    color: Theming.surfaceVariantOn
                    size: Theming.fontSizeSmall
                    opacity: Theming.opacitySecondary
                }
            }
        }
    }

    // Wi-Fi password popup
    MatusConfirmPopup {
        id: wifiPasswordPopup

        bar: root.bar
        mode: MatusConfirmPopup.Mode.Password
        confirmColor: Theming.primary
        confirmTextColor: Theming.primaryOn
        title: "Wi-Fi Password"
        subtitle: root.pendingPasswordSsid
        inputLabel: "Password"
        confirmLabel: "Connect"
        confirmEnabled: inputText.length > 0
        onConfirmed: {
            MatusNetworkService.connectToWifi(root.pendingPasswordSsid, inputText, root.pendingPasswordBssid)
        }
        onCancelled: {
            MatusNetworkService.connectionStatus = ""
        }
    }

    // Enterprise (WPA-EAP / 802.1X) credentials popup
    MatusConfirmPopup {
        id: wifiEnterprisePopup

        bar: root.bar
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
            MatusNetworkService.connectToEnterpriseWifi(root.pendingEnterpriseSsid, identityText, inputText)
        }
        onCancelled: {
            MatusNetworkService.cancelPendingConnect()
        }
    }

    // Confirm popup for forgetting network
    MatusConfirmPopup {
        id: confirmPopup

        bar: root.bar
        confirmColor: Theming.error
        confirmTextColor: Theming.errorOn
        onConfirmed: {
            MatusLogger.log("NetDetail", "Confirmed forget network")
            MatusNetworkService.forgetWifiNetwork(subtitle)
        }
    }

    // React to network state and connection signals
    Connections {
        function onNetworksUpdated() {
            MatusLogger.log("NetDetail", "Networks updated, count: " + MatusNetworkService.wifiNetworks.count)
            root._rebuildSections()
        }

        function onConnectionChanged() {
            MatusLogger.log("NetDetail", "Connection changed")
            root._rebuildSections()
        }

        function onPasswordRequired(ssid) {
            MatusLogger.log("NetDetail", "Password required for: " + ssid)
            root.showPasswordPopup(ssid, "")
        }

        function onEnterpriseCredentialsRequired(ssid) {
            MatusLogger.log("NetDetail", "Enterprise credentials required for: " + ssid)
            root.showEnterprisePopup(ssid)
        }

        function onWifiEnabledChanged() {
            if (!MatusNetworkService.wifiEnabled) {
                if (MatusNetworkService.isScanning)
                    MatusNetworkService.stopScan()
                offCookie.triggerLeap()
            } else if (!root.showEthernet) {
                MatusNetworkService.scanWifi()
            }
        }

        function onIsScanningChanged() {
            if (MatusNetworkService.isScanning) {
                if (root.manualScan) {
                    root.manualScan = false
                    root.progressVisible = true
                    progressHideTimer.restart()
                } else {
                    progressShowDelay.restart()
                }
            } else {
                root.progressVisible = false
                root.manualScan = false
                progressShowDelay.stop()
                progressHideTimer.stop()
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
