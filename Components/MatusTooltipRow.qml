import QtQuick
import QtQuick.Layouts
import qs.Core

RowLayout {
    id: root

    property string icon: ""
    property string label: ""
    property string value: ""
    property color iconColor: Theming.primary
    property color labelColor: Theming.surfaceOn
    property color valueColor: Theming.surfaceVariantOn
    property int valueWeight: Theming.fontWeightDemiBold

    spacing: Theming.spacingSm

    Text {
        visible: root.icon !== ""
        text: root.icon
        color: root.iconColor
        font.family: Theming.fontFamilyIcon
        font.pixelSize: Theming.fontSizeSmallie
        Layout.alignment: Qt.AlignVCenter
    }

    Text {
        visible: root.label !== ""
        text: root.label
        color: root.labelColor
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmallie
        Layout.alignment: Qt.AlignVCenter
    }

    Text {
        visible: root.value !== ""
        text: root.value
        color: root.valueColor
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmallie
        font.weight: root.valueWeight
        Layout.alignment: Qt.AlignVCenter
    }
}
