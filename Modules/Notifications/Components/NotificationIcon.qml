import QtQuick
import Quickshell
import qs.Core
import qs.Components.Shapes

// Notification icon with image → app-icon → initial-letter fallback chain and optional app badge
MaterialShape {
    id: root

    // --- Public API ---
    property var notifData: null
    property bool isCritical: false

    // --- Icon Resolution ---
    readonly property string iconSource: notifData ? notifData.image : ""
    readonly property string resolvedAppIcon: (notifData && notifData.appIcon) ? Quickshell.iconPath(notifData.appIcon, true) : ""
    readonly property bool hasImage: iconSource !== ""
    readonly property bool hasAppIcon: !hasImage && resolvedAppIcon !== ""

    implicitSize: Theming.iconCircleSize
    shape: root.hasImage || root.hasAppIcon ? MaterialShape.Shape.Square : MaterialShape.Shape.Cookie9Sided
    color: root.isCritical ? Theming.withAlpha(Theming.error, 0.15) : Theming.withAlpha(Theming.primary, 0.12)

    // Notification image (highest priority)
    Image {
        anchors.fill: parent
        anchors.margins: 3
        visible: root.hasImage
        source: root.iconSource
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    // App icon fallback (when no notification image)
    Image {
        anchors.fill: parent
        anchors.margins: 5
        visible: root.hasAppIcon
        source: root.resolvedAppIcon
        fillMode: Image.PreserveAspectFit
        asynchronous: true
    }

    // Initial-letter fallback (when neither image nor app icon available)
    Text {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: Math.round(Theming.fontSizeSmall * 0.10) // move it slightly up to make it centered
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        visible: !root.hasImage && !root.hasAppIcon
        text: root.notifData ? root.notifData.displayAppName.charAt(0).toUpperCase() : "?"
        color: root.isCritical ? Theming.error : Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmall
        font.variableAxes: Theming.fontAxesMedium
    }

    // App icon badge overlay (bottom-right, shown when both image and app icon exist)
    Rectangle {
        visible: root.hasImage && root.resolvedAppIcon !== ""
        width: root.width * 0.5
        height: root.height * 0.5
        radius: width / 2
        color: Theming.surfaceContainerHigh
        border.width: 1.5
        border.color: Theming.surfaceContainerHigh
        anchors.bottom: parent.bottom
        anchors.right: parent.right
        anchors.bottomMargin: -2
        anchors.rightMargin: -2

        Image {
            anchors.fill: parent
            anchors.margins: 2
            source: root.resolvedAppIcon
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }
    }
}
