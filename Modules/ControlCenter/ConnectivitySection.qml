import QtQuick
import qs.Core
import qs.Services as MatusServices
import qs.Components.Rows
import qs.Components.Visual
import qs.Modules.ControlCenter.Widgets as CCWidgets

Rectangle {
    id: root

    // --- Public API ---
    property var detailHeightForSection: null
    property string expandedSection: ""
    property var barWindow: null

    signal expandRequested(string section)

    width: parent.width
    height: layoutCol.implicitHeight
    implicitHeight: height
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

    // Main layout container
    Column {
        id: layoutCol

        width: parent.width
        spacing: 0

        // Network control row with expandable detail
        MatusControlRow {
            width: parent.width
            color: "transparent"
            title: "Network"
            subtitle: MatusServices.MatusNetworkService.ethernetConnected === true ? "Connected (Ethernet)" : (MatusServices.MatusNetworkService.wifiConnected === true ? (MatusServices.MatusNetworkService.currentWifiSSID || "Connected") : "Disconnected")
            iconName: MatusServices.MatusNetworkService.ethernetConnected === true ? "lan" : (MatusServices.MatusNetworkService.wifiConnected === true ? "network_wifi" : "signal_wifi_off")
            active: MatusServices.MatusNetworkService.wifiEnabled === true
            expandable: true
            expanded: root.expandedSection === "network"
            innerContentHeight: root.detailHeightForSection ? root.detailHeightForSection("network") : 300
            onToggleClicked: MatusServices.MatusNetworkService.toggleWifi()
            onExpandClicked: root.expandRequested("network")
            onIconClicked: MatusServices.MatusNetworkService.toggleWifi()

            innerContent: CCWidgets.NetworkDetail {
                barWindow: root.barWindow
            }
        }

        // Section divider
        MatusDivider {
            width: parent.width - Theming.spacingLg * 2
            anchors.horizontalCenter: parent.horizontalCenter
        }

        // Bluetooth control row with expandable detail
        MatusControlRow {
            width: parent.width
            color: "transparent"
            title: "Bluetooth"
            subtitle: MatusServices.MatusBluetoothService.connected === true ? "Connected" : (MatusServices.MatusBluetoothService.btEnabled === true ? "On" : "Off")
            iconName: "bluetooth"
            active: MatusServices.MatusBluetoothService.btEnabled === true
            expandable: true
            expanded: root.expandedSection === "bluetooth"
            innerContentHeight: root.detailHeightForSection ? root.detailHeightForSection("bluetooth") : 300
            onToggleClicked: MatusServices.MatusBluetoothService.toggle()
            onExpandClicked: root.expandRequested("bluetooth")
            onIconClicked: MatusServices.MatusBluetoothService.toggle()

            innerContent: CCWidgets.BluetoothDetail {
                barWindow: root.barWindow
            }
        }
    }
}
