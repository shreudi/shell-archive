pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs.Core
import qs.Components.Visual

Rectangle {
    id: root

    // --- Public API ---
    property string logTag: "Aud"
    property string title: "Devices"
    property string deviceIcon: "volume_up"
    property string emptyText: "No devices found"
    property var defaultNode: null
    property var filterNodes: function (nodes) {
        return [];
    }
    property var setDefault: function (node) {}

    anchors.fill: parent
    color: "transparent"
    clip: true

    Component.onCompleted: {
        MatusLogger.log(root.logTag, "Audio device list initialized (" + root.title + ")");
    }

    // Main layout container
    ColumnLayout {
        anchors.fill: parent
        anchors.topMargin: Theming.spacingSm
        anchors.bottomMargin: Theming.spacingMd
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingSm

        // Header section
        DeviceListHeader {
            label: root.title
        }

        // Device scrollable list
        Flickable {
            id: devicesFlickable

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: devicesColumn.implicitHeight
            clip: true
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            layer.enabled: true
            layer.effect: MatusFadeEffect {
                view: devicesFlickable
                fadeTop: false
            }

            Column {
                id: devicesColumn

                width: parent.width
                spacing: Theming.spacingSm

                Repeater {
                    id: deviceRepeater

                    model: {
                        if (!Pipewire.ready)
                            return [];

                        const devices = root.filterNodes(Pipewire.nodes.values);
                        var def = root.defaultNode;
                        if (def) {
                            var idx = devices.findIndex(n => {
                                return n === def;
                            });
                            if (idx > 0) {
                                devices.splice(idx, 1);
                                devices.unshift(def);
                            }
                        }
                        return devices;
                    }

                    delegate: DeviceListRow {
                        id: deviceDelegate

                        required property var modelData
                        required property int index
                        readonly property bool isLast: index === deviceRepeater.count - 1
                        readonly property bool isDefault: root.defaultNode && root.defaultNode === modelData

                        active: deviceDelegate.isDefault
                        last: deviceDelegate.isLast
                        interactable: !deviceDelegate.isDefault
                        iconText: root.deviceIcon
                        title: deviceDelegate.modelData.description || deviceDelegate.modelData.name || "Unknown Device"
                        onClicked: {
                            MatusLogger.log(root.logTag, "Selecting device: " + (deviceDelegate.modelData.description || deviceDelegate.modelData.name));
                            root.setDefault(deviceDelegate.modelData);
                        }
                    }
                }

                // Bottom cap: closes the rounded container when the default
                // device's full-pill radius would float without a bottom closure,
                // and serves as the "no devices" placeholder when none are found.
                DeviceListCap {
                    visible: deviceRepeater.count === 0 || (deviceRepeater.count === 1 && root.defaultNode !== null)
                    text: deviceRepeater.count === 0 ? root.emptyText : "No other devices found"
                }
            }
        }
    }
}
