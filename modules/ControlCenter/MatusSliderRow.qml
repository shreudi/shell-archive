import QtQuick
import QtQuick.Layouts
import qs.Core

Rectangle {
    id: root

    property string title: ""
    property string iconName: ""
    property int value: 0
    property bool sliderEnabled: true
    property string unit: ""

    signal sliderValueChanged(int value)

    height: 44
    implicitHeight: height
    radius: Theming.radius
    color: Theming.surfaceContainerHigh
    border.color: Theming.outlineVariant
    border.width: 1
    opacity: root.sliderEnabled ? 1 : 0.6

    RowLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingMd

        Rectangle {
            width: 32
            height: 32
            radius: 16
            color: Theming.surfaceContainerHighest

            Text {
                anchors.centerIn: parent
                text: root.iconName
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamilyIcon
                font.pixelSize: Theming.fontSizeSm
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            Text {
                text: root.title
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSize
                font.bold: true
            }

            Rectangle {
                id: track
                Layout.fillWidth: true
                height: 6
                radius: 3
                color: Theming.surfaceContainerHighest

                Rectangle {
                    width: Math.max(0, Math.min(parent.width, parent.width * root.value / 100))
                    height: parent.height
                    radius: parent.radius
                    color: Theming.primary
                }

                MouseArea {
                    anchors.fill: parent
                    propagateComposedEvents: true
                    enabled: root.sliderEnabled
                    onClicked: {
                        const ratio = mouse.x / width
                        const newValue = Math.round(Math.max(0, Math.min(1, ratio)) * 100)
                        root.value = newValue
                        root.sliderValueChanged(newValue)
                    }
                    onPositionChanged: {
                        if (!pressed)
                            return;
                        const ratio = mouse.x / width
                        const newValue = Math.round(Math.max(0, Math.min(1, ratio)) * 100)
                        root.value = newValue
                        root.sliderValueChanged(newValue)
                    }
                }
            }
        }

        Text {
            text: root.value + root.unit
            color: Theming.surfaceVariantOn
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeSm
            horizontalAlignment: Text.AlignRight
        }
    }
}
