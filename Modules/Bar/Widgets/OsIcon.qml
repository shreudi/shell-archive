import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.Core
import qs.Components.Bar

MatusBarWidget {
    id: root

    readonly property int _iconSize: Theming.iconSizeSm
    property string _iconSource: ""
    property bool _iconResolved: false

    function _parseOsRelease() {
        var text = osRelease.text();
        MatusLogger.log("OSicon", "os-release raw: " + text.substring(0, 200));

        var logoMatch = text.match(/^LOGO="?(.+?)"?$/m);
        var idMatch = text.match(/^ID="?(.+?)"?$/m);
        var logoField = logoMatch ? logoMatch[1] : "";
        var distroId = idMatch ? idMatch[1] : "";

        MatusLogger.log("OSicon", "LOGO field: '" + logoField + "' | ID field: '" + distroId + "'");

        var resolved = "";
        if (logoField !== "") {
            resolved = Quickshell.iconPath(logoField, true);
            MatusLogger.log("OSicon", "iconPath('" + logoField + "', check): " + (resolved !== "" ? "FOUND" : "miss"));
        }

        if (resolved === "" && distroId !== "") {
            resolved = Quickshell.iconPath(distroId, true);
            MatusLogger.log("OSicon", "iconPath('" + distroId + "', check): " + (resolved !== "" ? "FOUND" : "miss"));
        }

        if (resolved === "" && distroId !== "") {
            resolved = Quickshell.iconPath(distroId + "-logo", true);
            MatusLogger.log("OSicon", "iconPath('" + distroId + "-logo', check): " + (resolved !== "" ? "FOUND" : "miss"));
        }

        if (resolved !== "") {
            root._iconSource = resolved;
            root._iconResolved = true;
            MatusLogger.log("OSicon", "Resolved: " + resolved);
        } else {
            MatusLogger.warn("OSicon", "No system icon found — falling back to dvr glyph");
        }
    }

    Component.onCompleted: root._parseOsRelease()
    onClicked: MatusOverlays.toggleLauncher()

    FileView {
        id: osRelease

        path: "/etc/os-release"
        blockLoading: true // make sure the loading is done first
    }

    // Auto mode: tinted system icon via MultiEffect alpha mask
    Item {
        id: tintedIcon

        visible: MatusConfig.osIconMode === "auto" && root._iconResolved
        width: root._iconSize
        height: root._iconSize

        IconImage {
            id: logoMask

            anchors.fill: parent
            source: root._iconSource
            visible: false
            layer.enabled: true
        }

        Rectangle {
            anchors.fill: parent
            color: Theming.primary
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

        visible: MatusConfig.osIconMode === "custom" && MatusConfig.osIconPath !== ""
        source: MatusConfig.osIconPath
        width: root._iconSize
        height: root._iconSize
        fillMode: Image.PreserveAspectFit
        sourceSize: Qt.size(root._iconSize * 2, root._iconSize * 2)
    }

    // Fallback: Material Symbol glyph (auto + no icon, or custom + no path)
    Text {
        visible: !tintedIcon.visible && !customImage.visible
        text: "dvr"
        color: Theming.primary
        font.family: Theming.fontFamilyIcon
        font.pixelSize: root._iconSize
    }
}
