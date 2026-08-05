import QtQuick
import qs.Core

Rectangle {
    id: root

    property string iconName: ""
    property string iconActiveName: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool showIconCircle: true
    default property alias contentChildren: rowLayout.rightChildren

    width: parent.width
    height: Theming.rowHeightTall
    radius: Theming.radius
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)
    opacity: root.enabled ? 1.0 : Theming.opacityDisabled

    MatusRowLayout {
        id: rowLayout

        title: root.title
        subtitle: root.subtitle
        iconName: root.iconName
        iconActiveName: root.iconActiveName
        active: root.active
        showIconCircle: root.showIconCircle
    }
}
