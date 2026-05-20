import QtQuick
import qs.Core

Rectangle {
    id: root

    property var notifData: null
    property bool isCritical: false
    readonly property bool hasImage: !!(notifData && notifData.image && notifData.image !== "")

    implicitWidth: Theming.iconCircleSize
    implicitHeight: Theming.iconCircleSize
    radius: width / 2
    color: isCritical ? Theming.withAlpha(Theming.error, 0.15) : Theming.withAlpha(Theming.primary, 0.12)

    Image {
        anchors.fill: parent
        anchors.margins: 2
        visible: root.hasImage
        source: root.hasImage ? root.notifData.image : ""
        fillMode: Image.PreserveAspectCrop
        layer.enabled: true

        Rectangle {
            anchors.fill: parent
            radius: parent.width / 2
            color: "transparent"
            clip: true
        }

    }

    Text {
        anchors.centerIn: parent
        visible: !root.hasImage
        text: root.notifData ? root.notifData.displayAppName.charAt(0).toUpperCase() : "?"
        color: root.isCritical ? Theming.error : Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSm
        font.weight: Font.Medium
    }

}
