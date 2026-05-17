import "../../Services" as MatusServices
import QtQuick
import qs.Components
import qs.Core

Column {
    id: root

    property real detailHeight: 300
    property string expandedSection: ""
    property var barWindow: null

    signal expandRequested(string section)

    width: parent.width
    spacing: Theming.spacingSm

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
    }

    Item {
        width: parent.width
        height: root.expandedSection === "network" ? root.detailHeight : 0
        clip: true
        visible: height > 0

        Loader {
            width: parent.width
            height: parent.height
            active: parent.height > 0.5
            source: "Widgets/MatusNetworkDetail.qml"
            onLoaded: {
                if (item)
                    item.barWindow = root.barWindow;

            }
        }

        Behavior on height {
            NumberAnimation {
                duration: 200
                easing.bezierCurve: [0.2, 0, 0, 1]
            }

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
        onToggleClicked: MatusServices.MatusBluetoothService.toggle()
        onExpandClicked: root.expandRequested("bluetooth")
    }

    Item {
        width: parent.width
        height: root.expandedSection === "bluetooth" ? root.detailHeight : 0
        clip: true
        visible: height > 0

        Loader {
            width: parent.width
            height: parent.height
            active: parent.height > 0.5
            source: "Widgets/MatusBluetoothDetail.qml"
        }

        Behavior on height {
            NumberAnimation {
                duration: 200
                easing.bezierCurve: [0.2, 0, 0, 1]
            }

        }

    }

}
