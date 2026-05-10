import QtQuick
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property string title: ""
    property string iconName: ""
    property int value: 0
    property bool sliderEnabled: true
    property bool active: true
    property string unit: ""

    signal sliderValueChanged(int newValue)
    signal iconClicked()

    function updateValue(mouseX) {
        const ratio = Math.max(0, Math.min(1, (mouseX - handle.width / 2) / (track.width - handle.width)));
        const newValue = Math.round(ratio * 100);
        if (newValue !== root.value) {
            root.value = newValue;
            MatusLogger.log("Sld", root.title + " value changed to " + newValue + "%");
            root.sliderValueChanged(newValue);
        }
    }

    height: 56
    implicitHeight: height
    radius: Theming.radius
    color: Theming.surfaceContainerHigh
    border.color: Theming.outlineVariant
    border.width: 1
    opacity: root.sliderEnabled ? 1 : 0.5

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingMd

        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            width: 32
            height: 32
            radius: 16
            color: root.active ? Theming.primaryContainer : Theming.surfaceContainerHighest

            Text {
                anchors.centerIn: parent
                text: root.iconName
                color: root.active ? Theming.primaryContainerOn : Theming.surfaceVariantOn
                font.family: Theming.fontFamilyIcon
                font.pixelSize: 16
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    MatusLogger.log("Sld", root.title + " icon clicked");
                    root.iconClicked();
                }
            }

        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            Text {
                text: root.title
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
                font.bold: true
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Item {
                Layout.fillWidth: true
                height: 20

                Rectangle {
                    id: track

                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 4
                    radius: 2
                    color: Theming.surfaceContainerHighest

                    Rectangle {
                        width: {
                            const travel = track.width - handle.width;
                            const handleLeft = travel * (root.value / 100);
                            return Math.max(0, Math.min(track.width, handleLeft));
                        }
                        height: parent.height
                        radius: parent.radius
                        color: root.sliderEnabled ? Theming.primary : Theming.outlineVariant
                    }

                    Rectangle {
                        id: handle

                        x: {
                            const travel = track.width - width;
                            return Math.max(0, Math.min(travel, travel * (root.value / 100)));
                        }
                        anchors.verticalCenter: parent.verticalCenter
                        width: 10
                        height: 10
                        radius: 5
                        color: root.sliderEnabled ? Theming.primary : Theming.outlineVariant
                        border.color: Theming.primary
                        border.width: 1
                    }

                }

                MouseArea {
                    anchors.fill: parent
                    anchors.topMargin: -4
                    anchors.bottomMargin: -4
                    enabled: root.sliderEnabled
                    preventStealing: true
                    onPressed: function(mouse) {
                        root.updateValue(mouse.x);
                    }
                    onPositionChanged: function(mouse) {
                        if (pressed)
                            root.updateValue(mouse.x);

                    }
                    onClicked: function(mouse) {
                        root.updateValue(mouse.x);
                    }
                }

            }

        }

        Text {
            Layout.alignment: Qt.AlignVCenter
            text: root.value + root.unit
            color: Theming.surfaceVariantOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSm
            font.bold: true
            horizontalAlignment: Text.AlignRight
            Layout.minimumWidth: 36
        }

    }

}
