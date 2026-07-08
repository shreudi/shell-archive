import QtQuick
import qs.Core
import qs.Services as MatusServices
import qs.Components.Rows
import qs.Modules.ControlCenter.Widgets as CCWidgets

Column {
    id: root

    property var detailHeightForSection: null
    property string expandedSection: ""
    property var barWindow: null

    signal expandRequested(string section)

    width: parent.width
    spacing: Theming.spacingSm

    // Expandable rows own their background + detail viewport, so no outer
    // Rectangle/Column/DetailHost bubble is needed. The card stretches
    // seamlessly as the detail animates open.
    MatusControlRow {
        width: parent.width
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

    MatusControlRow {
        width: parent.width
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
