import QtQuick
import Quickshell
import qs.Core

Rectangle {
    id: root

    property var notifData: null
    property bool isCritical: false
    readonly property string iconSource: notifData ? notifData.image : ""
    readonly property string resolvedAppIcon: (notifData && notifData.appIcon) ? Quickshell.iconPath(notifData.appIcon, true) : ""
    readonly property bool hasImage: iconSource !== ""
    readonly property bool hasAppIcon: !hasImage && resolvedAppIcon !== ""

    implicitWidth: Theming.iconCircleSize
    implicitHeight: Theming.iconCircleSize
    radius: width / 2
    color: isCritical ? Theming.withAlpha(Theming.error, 0.15) : Theming.withAlpha(Theming.primary, 0.12)
    clip: true

    Image {
        anchors.fill: parent
        anchors.margins: 2
        visible: root.hasImage
        source: root.iconSource
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Image {
        anchors.fill: parent
        anchors.margins: 4
        visible: root.hasAppIcon
        source: root.resolvedAppIcon
        fillMode: Image.PreserveAspectFit
        asynchronous: true
    }

    Text {
        anchors.centerIn: parent
        visible: !root.hasImage && !root.hasAppIcon
        text: root.notifData ? root.notifData.displayAppName.charAt(0).toUpperCase() : "?"
        color: root.isCritical ? Theming.error : Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmall
        font.variableAxes: Theming.fontAxesMedium
    }
}
