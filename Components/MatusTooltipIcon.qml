import QtQuick
import QtQuick.Layouts
import qs.Core

Text {
    id: root

    property string icon: ""

    visible: icon !== ""
    text: icon
    color: Theming.primary
    font.family: Theming.fontFamilyIcon
    font.pixelSize: Theming.fontSizeSmallie
    Layout.alignment: Qt.AlignVCenter
}
