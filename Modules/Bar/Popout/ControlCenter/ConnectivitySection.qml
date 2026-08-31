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

    // --- Icon State ---
    // Wifi uses signal-strength bars when connected, mirroring the bar's
    // ControlCenterToggle status pill so both surfaces read the same status.
    readonly property string wifiIcon: {
        if (MatusNetworkService.wifiConnected) {
            const pct = MatusNetworkService.wifiSignalStrength;
            if (pct > 75)
                return "network_wifi";

            if (pct > 50)
                return "network_wifi_3_bar";

            if (pct > 25)
                return "network_wifi_2_bar";

            return "network_wifi_1_bar";
        }

        if (MatusNetworkService.ethernetConnected)
            return "lan";

        return "signal_wifi_off";
    }
    readonly property string bluetoothIcon: MatusBluetoothService.connected ? "bluetooth_connected" : MatusBluetoothService.btEnabled ? "bluetooth" : "bluetooth_disabled"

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
            iconName: root.wifiIcon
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
            color: Theming.withAlpha(Theming.primaryContainer, Theming.opacityDisabled)
        }

        // Bluetooth control row with expandable detail
        ControlRow {
            width: parent.width
            color: "transparent"
            title: "Bluetooth"
            subtitle: MatusBluetoothService.connected === true ? "Connected" : (MatusBluetoothService.btEnabled === true ? "On" : "Off")
            iconName: root.bluetoothIcon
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
