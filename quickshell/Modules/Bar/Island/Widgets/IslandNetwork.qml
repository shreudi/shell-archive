pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Services
import qs.Components.Visual
import qs.Modules.Bar.Components

// Dynamic Island Network glance:
// Simple Android cell bars glyph reflecting current connectivity.
Item {
    id: root

    // --- Public API ---
    property int maxBars: MatusConfig.bar.island.network.bars
    readonly property bool isConnected: MatusNetworkService.networkStatus !== "disconnected"
    readonly property bool isEthernet: MatusNetworkService.ethernetConnected
    readonly property bool isWifi: MatusNetworkService.wifiConnected
    readonly property int wifiSignalStrength: MatusNetworkService.wifiSignalStrength

    readonly property string networkIcon: {
        if (!root.isConnected)
            return root.maxBars === 4 ? "android_cell_4_bar_off" : "android_cell_5_bar_off";

        if (root.isWifi && root.wifiSignalStrength < 50)
            return "android_cell_4_bar";

        return root.maxBars === 4 ? "android_cell_4_bar" : "android_cell_5_bar";
    }

    readonly property color networkColor: root.isConnected ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)

    // --- Layout & Geometry ---
    implicitWidth: icon.implicitWidth
    implicitHeight: icon.implicitHeight
    width: implicitWidth
    height: implicitHeight

    MatusIcon {
        id: icon

        anchors.centerIn: parent
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        font.pixelSize: Theming.iconSize
        text: root.networkIcon
        color: root.networkColor

        Behavior on color {
            MatusBarColorAnimation {}
        }
    }
}
