pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs.Core

Rectangle {
    id: root

    property string logTag: "Aud"
    property string title: "Devices"
    property string deviceIcon: "volume_up"
    property string emptyIcon: "volume_off"
    property string emptyText: "No devices found"
    property var defaultNode: null
    property var filterNodes: function (nodes) {
        return [];
    }
    property var setDefault: function (node) {}

    anchors.fill: parent
    // No background — the outer bubble Rectangle in MediaSection
    // provides the single rounded background that stretches as we expand.
    color: "transparent"
    clip: true
    Component.onCompleted: {
        MatusLogger.log(root.logTag, "Audio device list initialized (" + root.title + ")");
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingSm

        RowLayout {
            Layout.fillWidth: true
            Layout.minimumHeight: 20

            Text {
                text: root.title
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: Theming.fontAxesDemiBold
                Layout.fillWidth: true
            }
        }

        ListView {
            id: deviceFlickable

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.topMargin: Theming.spacingSm
            model: {
                if (!Pipewire.ready)
                    return [];

                var devices = root.filterNodes(Pipewire.nodes.values);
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
            spacing: Theming.spacingSm
            clip: true
            interactive: contentHeight > height

            delegate: Rectangle {
                id: deviceDelegate

                required property var modelData
                readonly property bool isDefault: root.defaultNode && root.defaultNode === modelData

                width: deviceFlickable.width
                height: Theming.rowHeight
                radius: Theming.radius
                color: isDefault ? Theming.primaryContainer : (deviceMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.surface)

                Rectangle {
                    anchors.fill: parent
                    radius: parent.radius
                    visible: deviceDelegate.isDefault && deviceMouseArea.containsMouse
                    color: Qt.rgba(Theming.primary.r, Theming.primary.g, Theming.primary.b, Theming.opacityHover)
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theming.spacingMd
                    anchors.rightMargin: Theming.spacingMd
                    spacing: Theming.spacingSm

                    Text {
                        text: root.deviceIcon
                        color: deviceDelegate.isDefault ? Theming.primary : Theming.surfaceOn
                        font.family: Theming.fontFamilyIcon
                        font.pixelSize: Theming.iconSize
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Text {
                        text: deviceDelegate.modelData.description || deviceDelegate.modelData.name || "Unknown Device"
                        color: Theming.surfaceOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: deviceDelegate.isDefault ? Theming.fontAxesMedium : Theming.fontAxesRegular
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Text {
                        visible: deviceDelegate.isDefault
                        text: "check_circle"
                        color: Theming.primary
                        font.family: Theming.fontFamilyIcon
                        font.pixelSize: Theming.iconSizeSm
                        Layout.alignment: Qt.AlignVCenter
                    }
                }

                MouseArea {
                    id: deviceMouseArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (!deviceDelegate.isDefault) {
                            MatusLogger.log(root.logTag, "Selecting device: " + (deviceDelegate.modelData.description || deviceDelegate.modelData.name));
                            root.setDefault(deviceDelegate.modelData);
                        }
                    }
                }
            }
        }

        Column {
            visible: deviceFlickable.count === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theming.spacingMd

            Item {
                width: parent.width
                height: Theming.spacingMd * 2
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.emptyIcon
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamilyIcon
                font.pixelSize: Theming.iconSizeXXl
                opacity: Theming.opacityHint
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.emptyText
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                opacity: Theming.opacityNearFull
            }
        }
    }
}
