pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

DeviceListRow {
    id: root

    // --- Model Data ---
    required property var modelData
    required property int index

    // --- Resolved Display Data ---
    property string deviceName: ""
    property string deviceIcon: "bluetooth"

    // --- State Properties ---
    property bool isConnected: false
    property bool isBusy: false
    property bool isPaired: true
    property string busyStatus: ""

    readonly property string subtitleText: {
        if (root.isBusy) {
            if (root.busyStatus === "pairing")
                return "Pairing..."

            return "Connecting..."
        }
        if (root.isConnected)
            return "Connected"

        return root.isPaired ? "Saved" : "Available"
    }

    // --- Signals ---
    signal connectRequested
    signal disconnectRequested
    signal forgetRequested
    signal pairRequested

    // --- Bindings ---
    active: root.isConnected
    busy: root.isBusy
    // Connected/busy rows lock; their disconnect affordance stays active
    interactive: !root.isConnected && !root.isBusy
    iconText: root.deviceIcon
    title: root.deviceName
    subtitle: root.subtitleText
    onClicked: {
        if (root.isPaired)
            root.connectRequested()
        else
            root.pairRequested()
    }

    trailingChildren: [
        DeviceListActionIcon {
            visible: root.isConnected && !root.isBusy
            text: "link_off"
            restColor: Theming.primaryContainerOn
            onClicked: root.disconnectRequested()
        },
        DeviceListActionIcon {
            visible: root.isPaired && !root.isConnected && !root.isBusy
            text: "delete"
            onClicked: root.forgetRequested()
        },
        MatusIcon {
            visible: !root.isPaired && !root.isBusy
            text: "add_circle_outline"
            color: Theming.primary
            font.pixelSize: Theming.iconSizeSm
            Layout.alignment: Qt.AlignVCenter
        }
    ]
}
