import QtQuick
import qs.Core

Text {
    id: root

    property bool secondary: false
    property bool bold: false

    color: secondary ? Theming.surfaceVariantOn : Theming.surfaceOn
    font.family: Theming.fontFamily
    font.pixelSize: Theming.fontSizeSmallie
    font.weight: bold ? Theming.fontWeightDemiBold : Theming.fontWeightNormal
}
