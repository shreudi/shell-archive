pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Visual

Rectangle {
    id: root

    property int activeTab: 0

    property var tabModel: [
        {
            icon: "wallpaper",
            title: "Wallpaper & Theming",
            subtitle: "Wallpaper, fonts, colours",
            wip: false
        },
        {
            icon: "wifi",
            title: "Network",
            subtitle: "Wi-Fi, ethernet, VPN",
            wip: true
        },
        {
            icon: "devices",
            title: "Connected devices",
            subtitle: "Bluetooth, pairing",
            wip: true
        },
        {
            icon: "volume_up",
            title: "Audio",
            subtitle: "App volumes, devices",
            wip: true
        },
        {
            icon: "splitscreen",
            title: "Panels",
            subtitle: "Layouts, sizes, toggles",
            wip: false
        },
        {
            icon: "settings",
            title: "Services",
            subtitle: "System services",
            wip: false
        },
        {
            icon: "extension",
            title: "Plugins",
            subtitle: "Manage plugins",
            wip: true
        },
        {
            icon: "update",
            title: "Updates",
            subtitle: "System updates",
            wip: true
        }
    ]

    implicitWidth: 260
    Layout.fillHeight: true
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingMd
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

            ColumnLayout {
                id: buttonCol

                anchors.fill: parent
                spacing: Theming.spacingLg

                Repeater {
                    model: root.tabModel

                    HubTabButton {
                        active: root.activeTab === index
                        enabled: !modelData.wip
                        opacity: enabled ? 1.0 : Theming.opacityDisabled

                        onClicked: root.activeTab = index
                    }
                }
            }
        }
    }
}
