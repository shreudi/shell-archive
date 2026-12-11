pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Components.Visual
import qs.Modules.Background.BackgroundWidgets.Components

// Sticker widget
BackgroundWidgetRoot {
    id: root

    property string imagePath: ""
    property real widgetSize: 200
    property int outlineWidth: 8
    property string glowColor: "white"
    property bool editMode: false

    property bool dropHover: false
    readonly property bool hasImage: root.imagePath !== ""
    readonly property url resolvedSource: {
        if (!hasImage)
            return ""
        return root.imagePath.startsWith("/") ? "file://" + root.imagePath : root.imagePath
    }
    readonly property color resolvedGlowColor: {
        switch (root.glowColor) {
        case "black":
            return "#000000"
        case "primary":
            return Theming.primary
        default:
            return "#ffffff"
        }
    }
    readonly property var acceptedExtensions: ["png", "svg", "webp", "gif"]

    signal pathDropped(string cleanPath)

    implicitWidth: root.widgetSize
    implicitHeight: root.widgetSize
    width: implicitWidth
    height: implicitHeight

    MatusSupersampled {
        anchors.fill: parent
        renderScale: root.renderScale

        Image {
            id: stickerImage

            anchors.fill: parent
            source: root.resolvedSource
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            smooth: true
            mipmap: true
            // MatusSupersampled already scales width/height by renderScale
            sourceSize: Qt.size(Math.ceil(Math.max(1, width)), Math.ceil(Math.max(1, height)))
            visible: root.hasImage

            // Only allocate FBO + run shadow shader when an image is actually present
            layer.enabled: root.hasImage && root.outlineWidth > 0
            layer.smooth: true
            layer.textureSize: Qt.size(Math.round(width), Math.round(height))

            layer.effect: MultiEffect {
                shadowEnabled: true
                // Tighter blurMax proportional to outlineWidth avoids oversized shader kernels
                blurMax: Math.max(8, Math.min(64, Math.ceil(root.outlineWidth * root.renderScale * 1.5)))
                shadowBlur: Math.min(1.0, (root.outlineWidth * root.renderScale) / blurMax)
                shadowColor: root.resolvedGlowColor
                shadowOpacity: 1.0
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 0
            }
        }
    }

    // Placeholder container plus hover hint
    Rectangle {
        anchors.fill: parent
        radius: 16
        color: Theming.primaryContainer
        visible: !root.hasImage

        Column {
            anchors.centerIn: parent
            spacing: Theming.spacingSm

            MatusIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                font.pixelSize: Math.max(32, Math.round(root.width / 4))
                text: root.dropHover ? "download" : "add_photo_alternate"
                color: Theming.primaryContainerOn
            }

            MatusText {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.dropHover ? "Drop to pin" : "Drop image to pin"
                size: Theming.fontSizeSmall
                color: Theming.withAlpha(Theming.primaryContainerOn, 0.8)
            }
        }
    }

    DropArea {
        anchors.fill: parent
        // Empty placeholders always accept a drop; replacing a pinned sticker stays an edit-mode action
        enabled: !root.hasImage || root.editMode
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
