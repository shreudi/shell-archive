pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import qs.Core
import qs.Components.Visual

Rectangle {
    id: root

    // --- Public API ---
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
        ClippingRectangle {
            Layout.fillWidth: true
            implicitHeight: Theming.rowHeight
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency)
            topLeftRadius: height / 2
            topRightRadius: height / 2
            bottomLeftRadius: Theming.radiusSm
            bottomRightRadius: Theming.radiusSm

            Text {
                anchors.left: parent.left
                anchors.leftMargin: Theming.spacingLg
                anchors.verticalCenter: parent.verticalCenter
                text: root.title
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: Theming.fontAxesDemiBold
            }
        }

        // Device scrollable list
        ListView {
            id: deviceFlickable

            Layout.fillWidth: true
            Layout.fillHeight: true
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
            boundsBehavior: Flickable.StopAtBounds

            delegate: ClippingRectangle {
                id: deviceDelegate

                required property var modelData
                required property int index
                readonly property bool isLast: index === deviceFlickable.count - 1
                readonly property bool isDefault: root.defaultNode && root.defaultNode === modelData

                width: deviceFlickable.width
                height: Theming.rowHeight
                radius: deviceDelegate.isDefault ? height / 2 : Theming.radiusSm
                bottomLeftRadius: deviceDelegate.isLast ? height / 2 : radius
                bottomRightRadius: deviceDelegate.isLast ? height / 2 : radius
                color: isDefault ? Theming.primaryContainer : (deviceMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.withAlpha((Theming.surfaceContainer), MatusConfig.layerTransparency))

                Rectangle {
                    anchors.fill: parent
                    radius: deviceDelegate.radius
                    visible: deviceDelegate.isDefault && deviceMouseArea.containsMouse
                    color: Theming.withAlpha(Theming.primaryContainerOn, Theming.opacityHover)
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theming.spacingMd
                    anchors.rightMargin: Theming.spacingMd
                    spacing: Theming.spacingSm

                    MatusIcon {
                        text: root.deviceIcon
                        color: deviceDelegate.isDefault ? Theming.primaryContainerOn : Theming.surfaceOn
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

                    MatusIcon {
                        visible: deviceDelegate.isDefault
                        text: "check_circle"
                        color: Theming.primaryContainerOn
                        font.pixelSize: Theming.iconSizeSm
                        Layout.alignment: Qt.AlignVCenter
                    }
                }

                MouseArea {
                    id: deviceMouseArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: !deviceDelegate.isDefault ? Qt.PointingHandCursor : Qt.ArrowCursor
                    enabled: !deviceDelegate.isDefault
                    onClicked: {
                        if (!deviceDelegate.isDefault) {
                            MatusLogger.log(root.logTag, "Selecting device: " + (deviceDelegate.modelData.description || deviceDelegate.modelData.name));
                            root.setDefault(deviceDelegate.modelData);
                        }
                    }
                }
            }
        }

        // Bottom cap when only the default device is present — the default's
        // full-pill radius otherwise floats without a rounded bottom closure.
        ClippingRectangle {
            Layout.fillWidth: true
            visible: deviceFlickable.count === 1 && root.defaultNode !== null
            implicitHeight: Theming.rowHeight
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.layerTransparency)
            topLeftRadius: Theming.radiusSm
            topRightRadius: Theming.radiusSm
            bottomLeftRadius: height / 2
            bottomRightRadius: height / 2

            Text {
                anchors.centerIn: parent
                text: "No other devices found"
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmaller
                opacity: Theming.opacityHint
            }
        }

        // Empty state indicator
        Column {
            visible: deviceFlickable.count === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theming.spacingMd

            Item {
                width: parent.width
                height: Theming.spacingMd * 2
            }

            MatusIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.emptyIcon
                color: Theming.surfaceVariantOn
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
