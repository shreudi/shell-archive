import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.Core
import qs.Components.Bar
import qs.Components.Visual

MatusBarWidget {
    id: root

    readonly property int iconSize: Theming.iconSizeLg
    property string iconSource: ""
    property bool _iconResolved: false

    readonly property string _resolvedIconPath: {
        var p = MatusConfig.osIconPath
        return p.startsWith("~") ? Quickshell.env("HOME") + p.substring(1) : p
    }

    function _parseOsRelease() {
        var text = osRelease.text();
        var logoMatch = text.match(/^LOGO="?(.+?)"?$/m);
        var idMatch = text.match(/^ID="?(.+?)"?$/m);
        var logoField = logoMatch ? logoMatch[1] : "";
        var distroId = idMatch ? idMatch[1] : "";

        var resolved = "";
        if (logoField !== "")
            resolved = Quickshell.iconPath(logoField, true);

        if (resolved === "" && distroId !== "")
            resolved = Quickshell.iconPath(distroId, true);

        if (resolved === "" && distroId !== "")
            resolved = Quickshell.iconPath(distroId + "-logo", true);

        if (resolved !== "") {
            root.iconSource = resolved;
            root._iconResolved = true;
        } else {
            MatusLogger.log("OSicon", "No system icon for distro: " + distroId);
        }
    }

    Component.onCompleted: root._parseOsRelease()
    onClicked: MatusOverlays.toggleLauncher()

    FileView {
        id: osRelease

        path: "/etc/os-release"
        blockLoading: true
    }

    Item {
        width: root.iconSize
        height: root.iconSize

        // Auto mode: tinted system icon via MultiEffect alpha mask
        Item {
            id: tintedIcon

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: -0.3 // move it abit up

            visible: MatusConfig.osIconMode === "auto" && root._iconResolved

            IconImage {
                id: logoMask

                anchors.fill: parent
                source: root.iconSource
                visible: false
                layer.enabled: true
            }

            // tint it
            Rectangle {
                anchors.fill: parent
                color: MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary
                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskSource: logoMask
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1
                }
            }
        }

        // Custom mode: full-color image as-is
        Image {
            id: customImage

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: -0.3 // move it abit up

            visible: MatusConfig.osIconMode === "custom" && MatusConfig.osIconPath !== ""
            source: root._resolvedIconPath
            fillMode: Image.PreserveAspectFit
            sourceSize: Qt.size(root.iconSize * 2, root.iconSize * 2)
        }

        // Fallback: Material Symbol glyph (auto + no icon, or custom + no path)
        MatusIcon {
            anchors.fill: parent
            visible: !tintedIcon.visible && !customImage.visible
            text: "dvr"
            color: MatusConfig.barWidgetColor === "container" ? Theming.primaryContainerOn : Theming.primary
            font.pixelSize: root.iconSize
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
}
