pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// Sticker widget, end4 StickerWidget port: free-floating image with an
// outline glow, set by drag-and-drop, resized from the wrapper handle.
// Interactive rotation has no wrapper equivalent here, so rotation is fixed.
// Raw geometry preserved.
Item {
    id: root

    // --- Public API ---
    property string imagePath: MatusConfig.backgroundWidgets.sticker.path || ""
    property real widgetSize: MatusConfig.backgroundWidgets.sticker.size || 200
    property int outlineWidth: MatusConfig.backgroundWidgets.sticker.outlineWidth !== undefined ? MatusConfig.backgroundWidgets.sticker.outlineWidth : 8

    // --- Local State ---
    property bool dropHover: false

    // --- Signals ---
    signal pathDropped(string cleanPath)

    // --- Layout & Geometry ---

    implicitWidth: contentItem.implicitWidth
    implicitHeight: contentItem.implicitHeight
    width: implicitWidth
    height: implicitHeight

    Item {
        id: contentItem

        implicitWidth: root.widgetSize
        implicitHeight: root.widgetSize
        width: implicitWidth
        height: implicitHeight

        Behavior on implicitWidth {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }

        Behavior on implicitHeight {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }

        Image {
            id: stickerImage

            anchors.fill: parent
            source: root.imagePath !== "" ? (root.imagePath.startsWith("/") ? "file://" + root.imagePath : root.imagePath) : ""
            fillMode: Image.PreserveAspectFit
            cache: false
            sourceSize: Qt.size(parent.width * 2, parent.height * 2)
            visible: root.imagePath !== ""

            layer.enabled: root.outlineWidth > 0

            layer.effect: MultiEffect {
                shadowEnabled: root.outlineWidth > 0
                shadowBlur: Math.min(1.0, root.outlineWidth / 24.0)
                blurMax: 32
                shadowColor: "#ffffff"
                shadowOpacity: 1.0
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 0
            }
        }

        // Placeholder container plus hover hint
        Rectangle {
            anchors.fill: parent
            radius: Math.round(16 * Theming.radiusMultiplier)
            color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.75)
            border.color: Theming.withAlpha(Theming.primary, 0.45)
            border.width: 2
            visible: root.imagePath === ""

            Column {
                anchors.centerIn: parent
                spacing: Theming.spacingSm

                MatusIcon {
                    anchors.horizontalCenter: parent.horizontalCenter
                    font.pixelSize: Math.max(32, Math.round(contentItem.implicitWidth / 4))
                    text: root.dropHover ? "download" : "auto_awesome"
                    color: root.dropHover ? Theming.primary : Theming.primary
                }

                MatusText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.dropHover ? "Drop sticker" : "Drop or click"
                    size: Theming.fontSizeSmall
                    color: Theming.surfaceVariantOn
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    MatusYadService.pick({
                        title: "Select Sticker Image",
                        fileFilter: "Images | *.png *.svg *.webp *.gif",
                        preview: true
                    }, function (path) {
                        if (path && path !== "")
                            root.pathDropped(path);
                    });
                }
            }
        }

        DropArea {
            anchors.fill: parent
            keys: ["text/uri-list"]
            onEntered: drag => {
                drag.accept(Qt.CopyAction);
                root.dropHover = true;
            }
            onExited: {
                root.dropHover = false;
            }
            onDropped: drop => {
                if (drop.hasUrls && drop.urls.length > 0) {
                    var cleanPath = decodeURIComponent(drop.urls[0].toString().replace(/^file:\/\//, ""));
                    var ext = cleanPath.split(".").pop().toLowerCase();
                    var accepted = ["png", "svg", "webp", "gif"];
                    if (accepted.indexOf(ext) !== -1)
                        root.pathDropped(cleanPath);
                }
                root.dropHover = false;
            }
        }
    }
}
