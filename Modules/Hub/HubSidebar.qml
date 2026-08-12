pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core

Rectangle {
    id: root

    property int activeTab: 0

    property bool showUserView: false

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

    MouseArea {
        anchors.fill: parent
        onPressed: {
            if (root.QsWindow.window)
                root.QsWindow.window.startSystemMove();
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingLg

        HubUserButton {
            active: root.showUserView
            onClicked: root.showUserView = true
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
                        active: !root.showUserView && root.activeTab === index
                        enabled: !modelData.wip
                        opacity: enabled ? 1.0 : Theming.opacityDisabled

                        onClicked: {
                            root.showUserView = false;
                            root.activeTab = index;
                        }
                    }
                }
            }
        }
    }
}
