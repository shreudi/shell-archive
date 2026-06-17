import QtQuick
import QtQuick.Layouts
import qs.Core

Text {
    id: root

    property string icon: ""
    property color color: Theming.primary

    visible: icon !== ""
    text: icon
    color: root.color
    font.family: Theming.fontFamilyIcon
    font.pixelSize: Theming.fontSizeSmallie
    Layout.alignment: Qt.AlignVCenter
}
