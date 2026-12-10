pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Background.BackgroundWidgets.Components

BackgroundWidgetRoot {
    id: root

    // --- Public API ---
    property string imagePath: ""
    property real widgetSize: 200
    property string shapeName: "Rounded"
    property int cornerRadius: 24
    property bool editMode: false

    // --- Local State ---
    property bool dropHover: false
    readonly property bool isRounded: root.shapeName === "Rounded"
    readonly property bool hasImage: root.imagePath !== ""
    readonly property url resolvedSource: {
        if (!hasImage)
            return ""
        return root.imagePath.startsWith("/") ? "file://" + root.imagePath : root.imagePath
    }
    readonly property var acceptedExtensions: ["png", "jpg", "jpeg", "webp", "avif", "bmp", "gif", "tiff", "tif"]

    signal pathDropped(string cleanPath)

    // --- Layout & Geometry ---
    implicitWidth: root.widgetSize
    implicitHeight: root.widgetSize
    width: implicitWidth
    height: implicitHeight

    MatusSupersampled {
        anchors.fill: parent
        renderScale: root.renderScale

        Item {
            anchors.fill: parent

            // Rounded Mode
            ClippingRectangle {
                anchors.fill: parent
                radius: Math.round(root.cornerRadius * root.renderScale)
                color: !root.hasImage ? Theming.withAlpha(Theming.surfaceContainerHigh, 0.75) : "transparent"
                border.color: !root.hasImage ? Theming.withAlpha(Theming.primary, 0.45) : "transparent"
                border.width: !root.hasImage ? Math.round(2 * root.renderScale) : 0
                visible: root.isRounded

                Image {
                    anchors.fill: parent
                    source: root.isRounded ? root.resolvedSource : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    smooth: true
                    mipmap: true
                    sourceSize: Qt.size(Math.ceil(Math.max(1, width * root.renderScale)), Math.ceil(Math.max(1, height * root.renderScale)))
                    visible: root.hasImage
                }
            }

            // Custom M3 Shape (Empty State)
            MaterialShape {
                anchors.fill: parent
                shapeString: root.shapeName
                color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.75)
                visible: !root.isRounded && !root.hasImage
            }

            // Custom M3 Shape (With image)
            Loader {
                anchors.fill: parent
                active: !root.isRounded && root.hasImage

                sourceComponent: Component {
                    ClippingMaterialShape {
                        shape: root.shapeName
                        color: Theming.primaryContainer

                        Image {
                            anchors.fill: parent
                            source: root.resolvedSource
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: false
                            smooth: true
                            mipmap: true
                            sourceSize: Qt.size(Math.ceil(Math.max(1, width * root.renderScale)), Math.ceil(Math.max(1, height * root.renderScale)))
                        }
                    }
                }
            }
        }
    }

    // Placeholder plus hover hint
    Column {
        anchors.centerIn: parent
        spacing: Theming.spacingSm
        visible: !root.hasImage

        MatusIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            font.pixelSize: Math.max(32, Math.round(root.width / 4))
            text: root.dropHover ? "download" : "add_photo_alternate"
            color: Theming.primary
        }

        MatusText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.dropHover ? "Drop to pin" : "Drop or click"
            size: Theming.fontSizeSmall
            color: Theming.surfaceVariantOn
        }
    }

    TapHandler {
        enabled: !root.hasImage && root.editMode
        cursorShape: Qt.PointingHandCursor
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
        enabled: root.editMode
        keys: ["text/uri-list"]
        onEntered: drag => {
            drag.accept(Qt.CopyAction)
            root.dropHover = true
        }
        onExited: root.dropHover = false
        onDropped: drop => {
            if (drop.hasUrls && drop.urls.length > 0) {
                const cleanPath = decodeURIComponent(drop.urls[0].toString().replace(/^file:\/\//, ""))
                const ext = cleanPath.split(".").pop().toLowerCase()
                if (root.acceptedExtensions.includes(ext))
                    root.pathDropped(cleanPath)
            }
            root.dropHover = false
        }
    }
}
