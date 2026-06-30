import QtQuick
import qs.Core
import qs.Services as MatusServices
import qs.Components.Overlays
import qs.Components.Rows

Column {
    id: root

    property var detailHeightForSection: null
    property string expandedSection: ""
    property var barWindow: null

    signal expandRequested(string section)

    width: parent.width
    spacing: Theming.spacingSm

    // Single outer bubble: the Rectangle is the background for both the
    // ControlRow and the DetailHost. Its height tracks the Column's
    // implicitHeight, so it stretches smoothly as the detail animates open —
    // one seamless rounded card with no internal seams or masking tricks.
    Rectangle {
        width: parent.width
        height: networkPairCol.implicitHeight
        radius: Theming.radius
        color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

        Column {
            id: networkPairCol

            width: parent.width
            spacing: 0

            MatusControlRow {
                width: parent.width
                // Transparent — background comes from the outer Rectangle
                color: "transparent"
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
    }

    Rectangle {
        width: parent.width
        height: bluetoothPairCol.implicitHeight
        radius: Theming.radius
        color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

        Column {
            id: bluetoothPairCol

            width: parent.width
            spacing: 0

            MatusControlRow {
                width: parent.width
                // Transparent — background comes from the outer Rectangle
                color: "transparent"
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
}
