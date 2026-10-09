pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.Core
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Drag-and-drop image widget, end4 CustomImage port: image clipped to a
// configurable M3 silhouette ("Rounded" renders the natural shape with soft
// corners instead). Drop a file onto it to set the picture, resize from the
// wrapper handle. Position, size and path live on the parent's entry.
Item {
    id: root

    // --- Public API ---
    property string imagePath: ""
    property real widgetSize: 200
    property string shapeName: "Rounded"
    property int cornerRadius: 24

    // --- Local State ---
    property bool dropHover: false
    readonly property bool isRounded: root.shapeName === "Rounded"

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

        // Natural shape with soft corners
        ClippingRectangle {
            anchors.fill: parent
            radius: Math.round(root.cornerRadius * Theming.radiusMultiplier)
            color: "transparent"
            visible: root.isRounded

            Image {
                anchors.fill: parent
                source: root.imagePath !== "" ? (root.imagePath.startsWith("/") ? "file://" + root.imagePath : root.imagePath) : ""
                fillMode: Image.PreserveAspectCrop
                cache: false
                sourceSize: Qt.size(parent.width, parent.height)
                visible: root.imagePath !== ""
            }
        }

        MaterialShape {
            id: shapeMask

            width: imageShape.width
            height: imageShape.height
            shapeString: root.shapeName
            visible: false
            layer.enabled: !root.isRounded
            layer.smooth: true
        }

        MaterialShape {
            id: imageShape

            anchors.fill: parent
            color: Theming.primaryContainer
            shapeString: root.shapeName
            visible: !root.isRounded

            layer.enabled: !root.isRounded
            layer.effect: MultiEffect {
                maskEnabled: true
                maskSource: shapeMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }

            Image {
                anchors.fill: parent
                source: root.imagePath !== "" ? (root.imagePath.startsWith("/") ? "file://" + root.imagePath : root.imagePath) : ""
                fillMode: Image.PreserveAspectCrop
                cache: false
                sourceSize: Qt.size(parent.width, parent.height)
                visible: root.imagePath !== ""
            }
        }

        // Placeholder plus hover hint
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
                    var cleanPath = decodeURIComponent(drop.urls[0].toString().replace(/^file:\/\//, ""));
                    var ext = cleanPath.split(".").pop().toLowerCase();
                    var accepted = ["png", "jpg", "jpeg", "webp", "avif", "bmp", "gif", "tiff", "tif"];
                    if (accepted.indexOf(ext) !== -1)
                        root.pathDropped(cleanPath);
                }
                root.dropHover = false;
            }
        }
    }
}
