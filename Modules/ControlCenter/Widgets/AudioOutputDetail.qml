import "../../../Services" as MatusServices
import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pipewire
import qs.Core

Rectangle {
    id: root

    anchors.fill: parent
    radius: Theming.radius
    color: Theming.surfaceContainerHigh
    border.color: Theming.outlineVariant
    border.width: 1
    clip: true
    Component.onCompleted: {
        MatusLogger.log("AudOut", "Audio output detail widget initialized");
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingSm

        RowLayout {
            Layout.fillWidth: true

            Text {
                text: "Output Devices"
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
                font.bold: true
                Layout.fillWidth: true
            }

        }

        Flickable {
            id: sinkFlickable

            Layout.fillWidth: true
            Layout.fillHeight: true
            contentWidth: width
            contentHeight: sinkColumn.implicitHeight
            clip: true
            interactive: contentHeight > height

            Column {
                id: sinkColumn

                width: parent.width
                spacing: Theming.spacingSm

                Repeater {
                    id: sinkRepeater

                    model: {
                        if (!Pipewire.ready)
                            return [];

                        var allSinks = Pipewire.nodes.values.filter((n) => {
                            return n.audio !== null && n.isSink === true && !n.isStream;
                        });
                        var def = Pipewire.defaultAudioSink;
                        if (def) {
                            var idx = allSinks.findIndex((n) => n === def);
                            if (idx > 0) {
                                allSinks.splice(idx, 1);
                                allSinks.unshift(def);
                            }
                        }
                        return allSinks;
                    }

                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool isDefault: Pipewire.defaultAudioSink && Pipewire.defaultAudioSink === modelData

                        width: sinkColumn.width
                        height: 48
                        radius: Theming.radius
                        color: deviceMouseArea.containsMouse ? Theming.surfaceContainerHighest : Theming.surface
                        border.color: isDefault ? Theming.primary : Theming.outlineVariant
                        border.width: isDefault ? 2 : 1

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theming.spacingMd
                            anchors.rightMargin: Theming.spacingMd
                            spacing: Theming.spacingSm

                            Text {
                                text: "volume_up"
                                color: isDefault ? Theming.primary : Theming.surfaceOn
                                font.family: Theming.fontFamilyIcon
                                font.pixelSize: 18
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
                                font.pixelSize: 16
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
                                    MatusLogger.log("AudOut", "Selecting output device: " + (modelData.description || modelData.name));
                                    MatusServices.MatusAudioService.setDefaultSink(modelData);
                                }
                            }
                        }

                    }

                }

            }

        }

        Column {
            visible: sinkRepeater.model.length === 0
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: Theming.spacingMd

            Item {
                width: parent.width
                height: Theming.spacingMd * 2
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "volume_off"
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamilyIcon
                font.pixelSize: 36
                opacity: 0.6
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "No output devices found"
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSm
                opacity: 0.9
            }

        }

    }

}
