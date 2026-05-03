import QtQuick
import qs.Common
import qs.Services

Item {
    id: root

    property string section: ""
    property var parentScreen: null

    readonly property string windowTitle: HyprlandService.activeToplevel?.title ?? ""
    readonly property string windowClass: {
        const tl = HyprlandService.activeToplevel
        if (!tl) return ""
        if (tl.classByIdentifier && tl.classByIdentifier.length > 0)
            return tl.classByIdentifier[tl.classByIdentifier.length - 1]
        return tl.className ?? ""
    }
    readonly property string displayText: windowTitle.length > 0 ? windowTitle : windowClass

    implicitWidth: Math.min(250, titleText.implicitWidth + Theme.spacingM)
    implicitHeight: Theme.widgetHeight
    clip: true

    Text {
        id: titleText
        text: root.displayText
        font.family: Theme.defaultFontFamily
        font.pixelSize: Theme.fontSizeBody
        font.weight: Font.Medium
        color: Theme.textSecondary
        elide: Text.ElideRight
        maximumLineCount: 1
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.right: parent.right
    }
}
