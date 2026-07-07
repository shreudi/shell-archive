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

    // --- Layout State ---
    readonly property int iconSize: Theming.iconSizeLg
    property string iconSource: ""
    property bool iconResolved: false

    readonly property string resolvedIconPath: {
        var p = MatusConfig.osIconPath;
        return p.startsWith("~") ? Quickshell.env("HOME") + p.substring(1) : p;
    }

    // --- Functions ---
    function parseOsRelease() {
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
            root.iconResolved = true;
        } else {
            MatusLogger.log("OSicon", "No system icon for distro: " + distroId);
        }
    }

    Component.onCompleted: root.parseOsRelease()
    onClicked: MatusOverlays.toggleLauncher()

    FileView {
        id: osRelease

        path: "/etc/os-release"
        blockLoading: true
    }

    Item {
        width: root.iconSize
        height: root.iconSize

        // Auto mode: tinted system icon via MultiEffect alpha mask.
        Item {
            id: tintedIcon

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: -0.3

            visible: MatusConfig.osIconMode === "auto" && root.iconResolved

            IconImage {
                id: logoMask

                anchors.fill: parent
                source: root.iconSource
                visible: false
                layer.enabled: true
            }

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

        // Custom mode: full-color image as-is.
        Image {
            id: customImage

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.topMargin: -0.3

            visible: MatusConfig.osIconMode === "custom" && MatusConfig.osIconPath !== ""
            source: root.resolvedIconPath
            fillMode: Image.PreserveAspectFit
            sourceSize: Qt.size(root.iconSize * 2, root.iconSize * 2)
        }

        // Fallback: Material Symbol glyph when auto has no icon or custom has no path.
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
