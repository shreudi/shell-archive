pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

ColumnLayout {
    id: root

    property int activeTab: 0

    implicitWidth: 260
    Layout.fillHeight: true
    spacing: Theming.spacingLg

    // Search bar (visual placeholder — not wired up yet)
    Rectangle {
        id: searchBox

        Layout.fillWidth: true
        implicitHeight: 44 * Theming.paddingMultiplier
        radius: height / 2
        color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)
        border.width: 1
        border.color: Theming.outlineVariant

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Theming.spacingMd
            anchors.rightMargin: Theming.spacingMd
            spacing: Theming.spacingSm

            MatusIcon {
                text: "search"
                color: Theming.surfaceVariantOn
                font.pixelSize: Theming.iconSize
            }

            Text {
                text: "Search settings"
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                opacity: Theming.opacityHint
                Layout.fillWidth: true
            }
        }
    }

    // Scrollable tab button list
    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: buttonCol.implicitHeight
        clip: true
        maximumFlickVelocity: 5000
        flickDeceleration: 1000

        ColumnLayout {
            id: buttonCol

            anchors.fill: parent
            spacing: Theming.spacingLg

            HubTabButton {
                iconName: "wallpaper"
                title: "Wallpaper & Theme"
                subtitle: "Wallpaper, fonts, colours"
                active: root.activeTab === 0
                onClicked: root.activeTab = 0
            }

            HubTabButton {
                iconName: "dashboard"
                title: "Background elements"
                subtitle: "Clock, lyrics, visualiser"
                active: root.activeTab === 1
                onClicked: root.activeTab = 1
            }

            HubTabButton {
                iconName: "wifi"
                title: "Network"
                subtitle: "Wi-Fi, ethernet, VPN"
                active: root.activeTab === 2
                onClicked: root.activeTab = 2
            }

            HubTabButton {
                iconName: "devices"
                title: "Connected devices"
                subtitle: "Bluetooth, pairing"
                active: root.activeTab === 3
                onClicked: root.activeTab = 3
            }

            HubTabButton {
                iconName: "volume_up"
                title: "Audio"
                subtitle: "App volumes, devices"
                active: root.activeTab === 4
                onClicked: root.activeTab = 4
            }

            HubTabButton {
                iconName: "update"
                title: "Updates"
                subtitle: "System updates"
                active: root.activeTab === 5
                onClicked: root.activeTab = 5
            }

            HubTabButton {
                iconName: "extension"
                title: "Plugins"
                subtitle: "Manage plugins"
                active: root.activeTab === 6
                onClicked: root.activeTab = 6
            }

            HubTabButton {
                iconName: "splitscreen"
                title: "Panels"
                subtitle: "Layouts, sizes, toggles"
                active: root.activeTab === 7
                onClicked: root.activeTab = 7
            }
        }
    }
}
