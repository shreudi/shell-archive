pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

DeviceListRow {
    id: root

    // --- Model Data ---
    required property string ssid
    required property int signal
    required property bool secured
    required property bool enterprise
    required property bool saved
    required property bool connected
    required property int index

    // --- State Properties ---
    property bool isLast: false
    property bool isConnected: false
    property bool isConnectingNetwork: false
    property bool canConnect: false

    // --- Signals ---
    signal connectRequested
    signal disconnectRequested
    signal forgetRequested

    // --- Bindings ---
    active: root.isConnected
    last: root.isLast
    busy: root.isConnectingNetwork
    interactable: root.canConnect
    iconText: {
        const sig = root.signal;
        if (sig >= 66)
            return "network_wifi";

        if (sig >= 33)
            return "network_wifi_2_bar";

        return "network_wifi_1_bar";
    }
    title: root.ssid || "Hidden Network"
    subtitle: {
        if (root.isConnectingNetwork)
            return "Connecting...";

        if (root.isConnected)
            return "Connected";

        if (root.enterprise)
            return "Enterprise";

        return root.secured ? "Secured" : "Open";
    }
    onClicked: root.connectRequested()

    // Metadata spans after the status subtitle
    subtitleSpans: [
        Text {
            visible: root.saved
            text: "\u2022"
            color: root.isConnected ? Theming.primaryContainerOn : Theming.surfaceVariantOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSmall
        },

        Text {
            visible: root.saved
            text: "Saved"
            color: root.isConnected ? Theming.primaryContainerOn : Theming.primary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSmall
        },

        Text {
            text: "\u2022"
            color: root.isConnected ? Theming.primaryContainerOn : Theming.surfaceVariantOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSmall
        },

        Text {
            text: root.signal + "%"
            color: root.isConnected ? Theming.primaryContainerOn : Theming.surfaceVariantOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSmall
        }
    ]

    trailingChildren: [
        MatusIcon {
            visible: !root.isConnected && root.saved && !root.isConnectingNetwork
            text: "bookmark"
            color: Theming.primary
            font.pixelSize: Theming.iconSizeSm
            Layout.alignment: Qt.AlignVCenter
        },

        MatusIcon {
            visible: root.secured && !root.isConnected && !root.isConnectingNetwork
            text: "lock"
            color: Theming.surfaceVariantOn
            font.pixelSize: Theming.iconSizeSm
            Layout.alignment: Qt.AlignVCenter
        },

        DeviceListActionIcon {
            visible: root.isConnected && !root.isConnectingNetwork
            text: "link_off"
            restColor: Theming.primaryContainerOn
            onClicked: root.disconnectRequested()
        },

        DeviceListActionIcon {
            visible: !root.isConnected && root.saved && !root.isConnectingNetwork
            text: "delete"
            onClicked: root.forgetRequested()
        }
    ]
}
