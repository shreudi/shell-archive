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
    readonly property string rawSource: {
        if (!notifData)
            return "";
        var src = notifData.resolvedImage || notifData.cachedImagePath || notifData.rawImage || notifData.image || "";
        return root.normalizeImageSource(src);
    }
    readonly property string iconSource: {
        if (!rawSource)
            return "";
        if (rawSource.startsWith("/") && !rawSource.startsWith("file://"))
            return "file://" + rawSource;
        return rawSource;
    }
    // image:// = Quickshell's icon provider scheme (theme icons from image-path hints & iconPath())
    readonly property bool hasImage: iconSource !== "" && (iconSource.startsWith("file://") || iconSource.startsWith("image://") || iconSource.startsWith("qsimage://") || iconSource.startsWith("http://") || iconSource.startsWith("https://"))
    readonly property string iconCandidate: notifData ? (notifData.resolvedAppIconName ?? notifData.appIcon ?? "") : ""
    readonly property bool isIconName: iconCandidate !== "" && !iconCandidate.startsWith("/") && !iconCandidate.startsWith("file://") && !iconCandidate.includes("/")
    readonly property string resolvedAppIcon: isIconName ? Quickshell.iconPath(iconCandidate, true) : ""
    readonly property bool hasAppIcon: !hasImage && resolvedAppIcon !== ""

    function normalizeImageSource(src) {
        if (!src)
            return "";
        var s = src.toString();
        if (s.startsWith("image://icon/")) {
            var sub = s.substring(13);
            if (sub.startsWith("/") || sub.includes("/"))
                return sub.startsWith("/") ? sub : "/" + sub;
        }
        return s;
    }

    implicitSize: Theming.iconCircleSize
    shape: MaterialShape.Shape.Circle
    color: root.isCritical ? Theming.withAlpha(Theming.error, 0.15) : Theming.withAlpha(Theming.primary, 0.12)

    // Notification image (highest priority)
    Image {
        anchors.fill: parent
        anchors.margins: 2
        visible: root.hasImage
        source: root.iconSource
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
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
        color: Theming.surfaceContainerHighest
        border.width: 1.5
        border.color: Theming.surfaceContainerHighest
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
