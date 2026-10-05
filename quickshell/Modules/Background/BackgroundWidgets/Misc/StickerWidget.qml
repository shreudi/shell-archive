pragma ComponentBehavior: Bound

import QtQuick
import Qt5Compat.GraphicalEffects
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Sticker widget, end4 StickerWidget port: free-floating image with an
// outline glow, set by drag-and-drop, resized from the wrapper handle.
// Interactive rotation has no wrapper equivalent here, so rotation is fixed.
// Raw geometry preserved.
Item {
    id: root

    // --- Local State ---
    readonly property var cfg: MatusConfig.backgroundWidgets.sticker
    readonly property string imagePath: root.cfg.path
    property bool dropHover: false
    property real widgetSize: root.cfg.size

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
                type: MatusAnim.StandardSmall
            }
        }

        Behavior on implicitHeight {
            MatusAnim {
                type: MatusAnim.StandardSmall
            }
        }

        Image {
            id: stickerImage

            anchors.fill: parent
            source: root.imagePath !== "" ? root.imagePath : ""
            fillMode: Image.PreserveAspectFit
            cache: false
            sourceSize: Qt.size(parent.width * 2, parent.height * 2)
            visible: root.imagePath !== ""

            layer.enabled: true

            layer.effect: DropShadow {
                horizontalOffset: 0
                verticalOffset: 0
                radius: 4
                spread: root.cfg.outlineWidth / 24
                samples: 24
                color: "#ffffff"
                transparentBorder: true
            }
        }

        MatusIcon {
            anchors.centerIn: parent
            font.pixelSize: contentItem.implicitWidth / 3
            text: root.dropHover ? "download" : "image"
            fill: root.dropHover ? 1 : 0
            color: root.dropHover ? Theming.primary : Theming.primaryContainerOn
            visible: root.imagePath === ""

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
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
                    var cleanPath = drop.urls[0].toString().replace(/^file:\/\//, "");
                    var ext = cleanPath.split(".").pop().toLowerCase();
                    var accepted = ["png", "svg", "webp", "gif"];
                    if (accepted.indexOf(ext) !== -1)
                        MatusConfig.backgroundWidgets.sticker.path = cleanPath;
                }
                root.dropHover = false;
            }
        }
    }
}
