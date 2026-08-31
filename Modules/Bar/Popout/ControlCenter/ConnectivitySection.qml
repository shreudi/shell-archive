import QtQuick
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Popout.ControlCenter.Components
import qs.Modules.Bar.Popout.ControlCenter.Details as CCDetails

Rectangle {
    id: root

    // --- Public API ---
    property var detailHeightForSection: null
    property string expandedSection: ""
    // Open state of the control center popout, forwarded to the warm detail hosts.
    property bool holderOpen: true
    property var bar: null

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
        ControlRow {
            width: parent.width
            color: "transparent"
            title: "Network"
            subtitle: MatusNetworkService.ethernetConnected === true ? "Connected (Ethernet)" : (MatusNetworkService.wifiConnected === true ? (MatusNetworkService.currentWifiSSID || "Connected") : "Disconnected")
            iconName: MatusNetworkService.ethernetConnected === true ? "lan" : (MatusNetworkService.wifiConnected === true ? "network_wifi" : "signal_wifi_off")
            active: MatusNetworkService.wifiEnabled === true
            expandable: true
            expanded: root.expandedSection === "network"
            innerContentHeight: root.detailHeightForSection ? root.detailHeightForSection("network") : 300
            holderOpen: root.holderOpen
            onToggleClicked: MatusNetworkService.toggleWifi()
            onExpandClicked: root.expandRequested("network")
            onIconClicked: MatusNetworkService.toggleWifi()

            innerContent: CCDetails.NetworkDetail {
                bar: root.bar
            }
        }

        // Section divider
        MatusDivider {
            width: parent.width - Theming.spacingLg * 2
            anchors.horizontalCenter: parent.horizontalCenter
        }

        // Bluetooth control row with expandable detail
        ControlRow {
            width: parent.width
            color: "transparent"
            title: "Bluetooth"
            subtitle: MatusBluetoothService.connected === true ? "Connected" : (MatusBluetoothService.btEnabled === true ? "On" : "Off")
            iconName: "bluetooth"
            active: MatusBluetoothService.btEnabled === true
            expandable: true
            expanded: root.expandedSection === "bluetooth"
            innerContentHeight: root.detailHeightForSection ? root.detailHeightForSection("bluetooth") : 300
            holderOpen: root.holderOpen
            onToggleClicked: MatusBluetoothService.toggle()
            onExpandClicked: root.expandRequested("bluetooth")
            onIconClicked: MatusBluetoothService.toggle()

            innerContent: CCDetails.BluetoothDetail {
                bar: root.bar
            }
        }
    }
}
