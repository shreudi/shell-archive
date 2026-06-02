import "../../Services" as MatusServices
import QtQuick
import qs.Components
import qs.Core

Column {
    id: root

    property var detailHeightForSection: null
    property string expandedSection: ""
    property var barWindow: null

    signal expandRequested(string section)

    width: parent.width
    spacing: Theming.spacingSm

    // Wrap ControlRow + DetailHost in Column { spacing: 0 } to prevent
    // a layout jump during collapse when DetailHost becomes visible: false.
    // The outer Column's spacingSm is permanently applied to this wrapper,
    // so no spacing suddenly disappears when DetailHost visibility toggles.
    Column {
        width: parent.width
        spacing: 0

        MatusControlRow {
            width: parent.width
            title: "Network"
            subtitle: MatusServices.MatusNetworkService.ethernetConnected === true ? "Connected (Ethernet)" : (MatusServices.MatusNetworkService.wifiConnected === true ? (MatusServices.MatusNetworkService.currentWifiSSID || "Connected") : "Disconnected")
            iconName: MatusServices.MatusNetworkService.ethernetConnected === true ? "lan" : (MatusServices.MatusNetworkService.wifiConnected === true ? "network_wifi" : "signal_wifi_off")
            active: MatusServices.MatusNetworkService.wifiEnabled === true
            expandable: true
            expanded: root.expandedSection === "network"
            onToggleClicked: MatusServices.MatusNetworkService.toggleWifi()
            onExpandClicked: root.expandRequested("network")
            onIconClicked: MatusServices.MatusNetworkService.toggleWifi()
        }

        MatusDetailHost {
            section: "network"
            expandedSection: root.expandedSection
            detailHeight: root.detailHeightForSection ? root.detailHeightForSection("network") : 300
            source: Qt.resolvedUrl("Widgets/NetworkDetail.qml")
            onItemChanged: {
                if (item)
                    item.barWindow = root.barWindow;

            }
        }

    }

    Column {
        width: parent.width
        spacing: 0

        MatusControlRow {
            width: parent.width
            title: "Bluetooth"
            subtitle: MatusServices.MatusBluetoothService.connected === true ? "Connected" : (MatusServices.MatusBluetoothService.btEnabled === true ? "On" : "Off")
            iconName: "bluetooth"
            active: MatusServices.MatusBluetoothService.btEnabled === true
            expandable: true
            expanded: root.expandedSection === "bluetooth"
            onToggleClicked: MatusServices.MatusBluetoothService.toggle()
            onExpandClicked: root.expandRequested("bluetooth")
            onIconClicked: MatusServices.MatusBluetoothService.toggle()
        }

        MatusDetailHost {
            section: "bluetooth"
            expandedSection: root.expandedSection
            detailHeight: root.detailHeightForSection ? root.detailHeightForSection("bluetooth") : 300
            source: Qt.resolvedUrl("Widgets/BluetoothDetail.qml")
            onItemChanged: {
                if (item)
                    item.barWindow = root.barWindow;

            }
        }

    }

}
