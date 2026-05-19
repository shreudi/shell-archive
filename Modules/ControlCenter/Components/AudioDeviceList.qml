import "../../Services" as MatusServices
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
    property var filterNodes: function(nodes) {
        return [];
    }
    property var setDefault: function(node) {
    }

    anchors.fill: parent
    radius: Theming.radius
    color: Theming.surfaceContainerHigh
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

            Text {
                text: root.title
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
                font.bold: true
                Layout.fillWidth: true
            }

        }

        Flickable {
            id: deviceFlickable

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: deviceColumn.implicitHeight
            clip: true
            interactive: contentHeight > height

            Column {
                id: deviceColumn

                width: parent.width
                spacing: Theming.spacingSm

                Repeater {
                    id: deviceRepeater

                    model: {
                        if (!Pipewire.ready)
                            return [];

                        var devices = root.filterNodes(Pipewire.nodes.values);
                        var def = root.defaultNode;
                        if (def) {
                            var idx = devices.findIndex((n) => {
                                return n === def;
                            });
                            if (idx > 0) {
                                devices.splice(idx, 1);
                                devices.unshift(def);
                            }
                        }
                        return devices;
                    }

                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool isDefault: root.defaultNode && root.defaultNode === modelData

                        width: deviceColumn.width
                        height: Theming.rowHeight
                        radius: Theming.radius
                        color: isDefault ? Theming.primaryContainer : (deviceMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.surface)

                        Rectangle {
                            anchors.fill: parent
                            radius: parent.radius
                            visible: isDefault && deviceMouseArea.containsMouse
                            color: Qt.rgba(Theming.primary.r, Theming.primary.g, Theming.primary.b, Theming.opacityHover)
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theming.spacingMd
                            anchors.rightMargin: Theming.spacingMd
                            spacing: Theming.spacingSm

                            Text {
                                text: root.deviceIcon
                                color: isDefault ? Theming.primary : Theming.surfaceOn
                                font.family: Theming.fontFamilyIcon
                                font.pixelSize: Theming.iconSize
                                Layout.alignment: Qt.AlignVCenter
                            }

                            Text {
                                text: modelData.description || modelData.name || "Unknown Device"
                                color: Theming.surfaceOn
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSm
                                font.bold: isDefault
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }

                            Text {
                                visible: isDefault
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
                                if (!isDefault) {
                                    MatusLogger.log(root.logTag, "Selecting device: " + (modelData.description || modelData.name));
                                    root.setDefault(modelData);
                                }
                            }
                        }

                    }

                }

            }

        }

        Column {
            visible: deviceRepeater.model.length === 0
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
                font.pixelSize: Theming.iconSizeXl
                opacity: Theming.opacityHint
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.emptyText
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                opacity: 0.9
            }

        }

    }

}
