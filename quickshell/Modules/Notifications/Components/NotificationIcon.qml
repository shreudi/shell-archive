pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual

// Notification icon: calm circle at rest, SoftBurst shape signals critical; image preview, smart symbol, app icon, and letter fallbacks
Item {
    id: root

    property var notifData: null
    property bool isCritical: false
    property bool squircle: false

    readonly property string symbol: _resolveSymbol(root.notifData ? root.notifData.appIcon : "", root.notifData ? root.notifData.appName : "")
    readonly property bool usesSymbol: symbol !== ""
    readonly property string rawSource: {
        if (!notifData)
            return ""
        var src = notifData.resolvedImage || notifData.cachedImagePath || notifData.rawImage || notifData.image || ""
        return root._normalizeImageSource(src)
    }
    readonly property string iconSource: {
        if (!rawSource)
            return ""
        if (rawSource.startsWith("/") && !rawSource.startsWith("file://"))
            return "file://" + rawSource
        return rawSource
    }
    readonly property bool hasImage: iconSource !== "" && (iconSource.startsWith("file://") || iconSource.startsWith("image://") || iconSource.startsWith("qsimage://") || iconSource.startsWith("http://") || iconSource.startsWith("https://"))
    readonly property string iconCandidate: notifData ? (notifData.resolvedAppIconName ?? notifData.appIcon ?? "") : ""
    readonly property bool isIconName: iconCandidate !== "" && !iconCandidate.startsWith("/") && !iconCandidate.startsWith("file://") && !iconCandidate.includes("/")
    readonly property string resolvedAppIcon: isIconName ? Quickshell.iconPath(iconCandidate, true) : ""
    readonly property bool hasAppIcon: !hasImage && resolvedAppIcon !== ""

    function _resolveSymbol(appIcon, appName) {
        const ic = (appIcon || "").toString().toLowerCase()
        const ap = (appName || "").toString().toLowerCase()
        if (ic.includes("camera-photo") || ap.includes("screenshot") || ap.includes("snip"))
            return "photo_camera"
        if (ic.includes("camera-video") || ap.includes("record"))
            return "screen_record"
        if (ap.includes("alarm"))
            return "alarm"
        if (ap.includes("timer") || ap.includes("pomodoro"))
            return "timer"
        if (ic.includes("dialog-error") || ic.includes("error"))
            return "error_outline"
        if (ic.includes("bluetooth"))
            return "bluetooth"
        if (ic.includes("network") || ic.includes("wifi"))
            return "wifi"
        if (ic.includes("battery"))
            return "battery_std"
        if (ic.includes("volume") || ic.includes("audio"))
            return "volume_up"
        return ""
    }

    function _normalizeImageSource(src) {
        if (!src)
            return ""
        var s = src.toString()
        if (s.startsWith("image://icon/")) {
            var sub = s.substring(13)
            if (sub.startsWith("/") || sub.includes("/"))
                return sub.startsWith("/") ? sub : "/" + sub
        }
        return s
    }

    implicitWidth: Theming.iconCircleSize
    implicitHeight: Theming.iconCircleSize

    // Shape carries urgency: SoftBurst for critical, calm circle otherwise
    ClippingMaterialShape {
        anchors.fill: parent
        shape: root.isCritical ? MaterialShape.Shape.SoftBurst : MaterialShape.Shape.Circle
        color: root.usesSymbol ? Theming.withAlpha(Theming.primary, 0.18) : Theming.withAlpha(Theming.primary, 0.12)

        // Notification image preview (highest priority)
        MatusMaskedImage {
            anchors.fill: parent
            anchors.margins: 2
            visible: root.hasImage
            source: root.iconSource
            sourceSize: Qt.size(Math.round(64 * Theming.paddingMultiplier), Math.round(64 * Theming.paddingMultiplier))
            radius: Math.round(width / 2)
            cache: false
        }

        // Smart symbol icon
        MatusIcon {
            anchors.centerIn: parent
            text: root.symbol
            font.pixelSize: Theming.iconSize
            color: Theming.primary
            visible: root.usesSymbol && !root.hasImage
        }

        // App icon fallback
        Image {
            id: appIconImage

            anchors.fill: parent
            anchors.margins: 5
            visible: !root.usesSymbol && !root.hasImage && status === Image.Ready
            source: root.resolvedAppIcon || (root.notifData ? root.notifData.appIcon : "")
            sourceSize: Qt.size(Math.round(26 * Theming.paddingMultiplier), Math.round(26 * Theming.paddingMultiplier))
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            cache: false
        }

        // Fallback: Material symbols icon for squircle cards, initial-letter for circular panel items
        MatusIcon {
            anchors.centerIn: parent
            text: "notifications"
            font.pixelSize: Theming.iconSize
            color: Theming.primary
            visible: root.squircle && !root.usesSymbol && !root.hasImage && appIconImage.status !== Image.Ready
        }

        MatusText {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: Math.round(Theming.fontSizeSmall * 0.10)
            horizontalAlignment: Text.AlignHCenter
            visible: !root.squircle && !root.usesSymbol && !root.hasImage && appIconImage.status !== Image.Ready
            text: root.notifData ? root.notifData.displayAppName.charAt(0).toUpperCase() : "?"
            color: Theming.primary
            size: Theming.fontSizeSmall
            weight: MatusText.Weight.Medium
        }
    }

    // App icon badge overlay (outside the shape clip so it can hug the icon edge)
    Rectangle {
        visible: !root.squircle && root.hasImage && root.resolvedAppIcon !== ""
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
            sourceSize: Qt.size(Math.round(root.width), Math.round(root.height))
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            cache: false
        }
    }
}
