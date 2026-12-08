pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Background.BackgroundWidgets.Components

// Drag-and-drop image widget, end4 CustomImage port: image clipped to a
// configurable M3 silhouette ("Rounded" renders the natural shape with soft
// corners instead). Drop a file onto it to set the picture, resize from the
// wrapper handle. Position, size and path live on the parent's entry.
BackgroundWidgetRoot {
    id: root

    // --- Public API ---
    property string imagePath: ""
    property real widgetSize: 200
    property string shapeName: "Rounded"
    property int cornerRadius: 24

    // --- Local State ---
    property bool dropHover: false
    readonly property bool isRounded: root.shapeName === "Rounded"
    // Edit mode = canvas lock off (resolved up the parent chain, same
    // isWidgetCanvas convention the wrapper uses)
    readonly property bool _editMode: {
        var p = root.parent
        while (p) {
            if (p.isWidgetCanvas === true)
                return !p.locked
            p = p.parent
        }
        return false
    }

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

        MatusSupersampled {
            anchors.fill: parent
            renderScale: root.renderScale

            Item {
                anchors.fill: parent

                // Natural shape with soft corners
                ClippingRectangle {
                    anchors.fill: parent
                    radius: Math.round(root.cornerRadius * root.renderScale)
                    color: root.imagePath === "" ? Theming.withAlpha(Theming.surfaceContainerHigh, 0.75) : "transparent"
                    border.color: root.imagePath === "" ? Theming.withAlpha(Theming.primary, 0.45) : "transparent"
                    border.width: root.imagePath === "" ? Math.round(2 * root.renderScale) : 0
                    visible: root.isRounded

                    Image {
                        anchors.fill: parent
                        source: root.imagePath !== "" ? (root.imagePath.startsWith("/") ? "file://" + root.imagePath : root.imagePath) : ""
                        fillMode: Image.PreserveAspectCrop
                        cache: false
                        smooth: true
                        mipmap: true
                        sourceSize: Qt.size(Math.ceil(Math.max(1, parent.width) * 2), Math.ceil(Math.max(1, parent.height) * 2))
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
                    layer.textureSize: Qt.size(Math.round(width), Math.round(height))
                }

                MaterialShape {
                    id: imageShape

                    anchors.fill: parent
                    color: root.imagePath === "" ? Theming.withAlpha(Theming.surfaceContainerHigh, 0.75) : Theming.primaryContainer
                    shapeString: root.shapeName
                    visible: !root.isRounded

                    layer.enabled: !root.isRounded
                    layer.smooth: true
                    layer.textureSize: Qt.size(Math.round(width), Math.round(height))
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
                        smooth: true
                        mipmap: true
                        sourceSize: Qt.size(Math.ceil(Math.max(1, parent.width) * 2), Math.ceil(Math.max(1, parent.height) * 2))
                        visible: root.imagePath !== ""
                    }
                }
            }
        }

        // Placeholder plus hover hint
        Column {
            anchors.centerIn: parent
            spacing: Theming.spacingSm
            visible: root.imagePath === ""

            MatusIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                font.pixelSize: Math.max(32, Math.round(contentItem.implicitWidth / 4))
                text: root.dropHover ? "download" : "add_photo_alternate"
                color: root.dropHover ? Theming.primary : Theming.primary
            }

            MatusText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.dropHover ? "Drop to pin" : "Drop or click"
                size: Theming.fontSizeSmall
                color: Theming.surfaceVariantOn
            }
        }

        // Empty-state pick: passive grab keeps the wrapper's drag area live
        // underneath (drag cursor + drag to move); edit mode only so locked
        // widgets stay inert
        TapHandler {
            enabled: root.imagePath === "" && root._editMode
            cursorShape: Qt.OpenHandCursor
            onTapped: {
                MatusYadService.pick({
                    title: "Select Widget Image",
                    fileFilter: "Images | *.png *.jpg *.jpeg *.webp *.avif *.bmp *.gif *.tiff *.tif",
                    preview: true
                }, function (path) {
                    if (path && path !== "")
                        root.pathDropped(path)
                })
            }
        }

        DropArea {
            anchors.fill: parent
            keys: ["text/uri-list"]
            onEntered: drag => {
                drag.accept(Qt.CopyAction)
                root.dropHover = true
            }
            onExited: {
                root.dropHover = false
            }
            onDropped: drop => {
                if (drop.hasUrls && drop.urls.length > 0) {
                    var cleanPath = decodeURIComponent(drop.urls[0].toString().replace(/^file:\/\//, ""))
                    var ext = cleanPath.split(".").pop().toLowerCase()
                    var accepted = ["png", "jpg", "jpeg", "webp", "avif", "bmp", "gif", "tiff", "tif"]
                    if (accepted.indexOf(ext) !== -1)
                        root.pathDropped(cleanPath)
                }
                root.dropHover = false
            }
        }
    }
}
