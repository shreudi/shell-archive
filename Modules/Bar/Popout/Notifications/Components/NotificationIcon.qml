pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import qs.Core
import qs.Components.Visual

// Notification icon supporting squircle/circular presentation, image previews, smart symbols, and fallbacks
Rectangle {
    id: root

    // --- Public API ---
    property var notifData: null
    property bool isCritical: false
    property bool squircle: false

    // --- Icon Resolution ---
    readonly property string symbol: resolveSymbol(root.notifData ? root.notifData.appIcon : "", root.notifData ? root.notifData.appName : "")
    readonly property bool usesSymbol: symbol !== ""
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
    readonly property bool hasImage: iconSource !== "" && (iconSource.startsWith("file://") || iconSource.startsWith("image://") || iconSource.startsWith("qsimage://") || iconSource.startsWith("http://") || iconSource.startsWith("https://"))
    readonly property string iconCandidate: notifData ? (notifData.resolvedAppIconName ?? notifData.appIcon ?? "") : ""
    readonly property bool isIconName: iconCandidate !== "" && !iconCandidate.startsWith("/") && !iconCandidate.startsWith("file://") && !iconCandidate.includes("/")
    readonly property string resolvedAppIcon: isIconName ? Quickshell.iconPath(iconCandidate, true) : ""
    readonly property bool hasAppIcon: !hasImage && resolvedAppIcon !== ""

    function resolveSymbol(appIcon, appName) {
        const ic = (appIcon || "").toString().toLowerCase();
        const ap = (appName || "").toString().toLowerCase();
        if (ic.includes("camera-photo") || ap.includes("screenshot") || ap.includes("snip"))
            return "photo_camera";
        if (ic.includes("camera-video") || ap.includes("record"))
            return "screen_record";
        if (ap.includes("alarm"))
            return "alarm";
        if (ap.includes("timer") || ap.includes("pomodoro"))
            return "timer";
        if (ic.includes("dialog-error") || ic.includes("error"))
            return "error_outline";
        if (ic.includes("bluetooth"))
            return "bluetooth";
        if (ic.includes("network") || ic.includes("wifi"))
            return "wifi";
        if (ic.includes("battery"))
            return "battery_std";
        if (ic.includes("volume") || ic.includes("audio"))
            return "volume_up";
        return "";
    }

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

    implicitWidth: Theming.iconCircleSize
    implicitHeight: Theming.iconCircleSize
    radius: root.squircle ? Theming.radiusMd : Math.round(width / 2)
    clip: true
    color: root.isCritical ? Theming.withAlpha(Theming.error, 0.18) : (usesSymbol ? Theming.withAlpha(Theming.primary, 0.18) : Theming.withAlpha(Theming.primary, 0.12))

    // Notification image preview (highest priority)
    MatusMaskedImage {
        anchors.fill: parent
        anchors.margins: 2
        visible: root.hasImage
        source: root.iconSource
        sourceSize: Qt.size(Math.round(64 * Theming.paddingMultiplier), Math.round(64 * Theming.paddingMultiplier))
        radius: root.radius
        cache: false
    }

    // Smart symbol icon
    MatusIcon {
        anchors.centerIn: parent
        text: root.symbol
        font.pixelSize: Theming.iconSize
        color: root.isCritical ? Theming.error : Theming.primary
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
    }

    // Fallback: Material symbols icon for squircle cards, initial-letter for circular panel items
    MatusIcon {
        anchors.centerIn: parent
        text: "notifications"
        font.pixelSize: Theming.iconSize
        color: root.isCritical ? Theming.error : Theming.primary
        visible: root.squircle && !root.usesSymbol && !root.hasImage && appIconImage.status !== Image.Ready
    }

    Text {
        anchors.centerIn: parent
        anchors.verticalCenterOffset: Math.round(Theming.fontSizeSmall * 0.10)
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        visible: !root.squircle && !root.usesSymbol && !root.hasImage && appIconImage.status !== Image.Ready
        text: root.notifData ? root.notifData.displayAppName.charAt(0).toUpperCase() : "?"
        color: root.isCritical ? Theming.error : Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmall
        font.variableAxes: Theming.fontAxesMedium
    }

    // App icon badge overlay (shown when image preview exists alongside app icon in circular mode)
    Rectangle {
        visible: !root.squircle && root.hasImage && root.resolvedAppIcon !== ""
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
            sourceSize: Qt.size(Math.round(root.width), Math.round(root.height))
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }
    }
}
