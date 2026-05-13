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

    Loader {
        id: networkLoader

        property bool _shouldShow: root.expandedSection === "network"
        property real _netFadeOpacity: _shouldShow ? 1 : 0

        width: parent.width
        active: true
        source: "Widgets/MatusNetworkDetail.qml"
        clip: true
        visible: _shouldShow || _netFadeOpacity > 0.01
        height: _shouldShow ? root.detailHeight : 0
        opacity: _netFadeOpacity

        Binding {
            target: networkLoader.item
            property: "barWindow"
            value: root.barWindow
            when: networkLoader.item !== null
        }

        Behavior on height {
            SmoothedAnimation {
                duration: 150
            }

        }

        Behavior on _netFadeOpacity {
            NumberAnimation {
                duration: 150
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

    Loader {
        id: bluetoothLoader

        property bool _shouldShow: root.expandedSection === "bluetooth"
        property real _btFadeOpacity: _shouldShow ? 1 : 0

        width: parent.width
        active: true
        source: "Widgets/MatusBluetoothDetail.qml"
        clip: true
        visible: _shouldShow || _btFadeOpacity > 0.01
        height: _shouldShow ? root.detailHeight : 0
        opacity: _btFadeOpacity

        Behavior on height {
            SmoothedAnimation {
                duration: 150
            }

        }

        Behavior on _btFadeOpacity {
            NumberAnimation {
                duration: 150
            }

        }

    }

}
