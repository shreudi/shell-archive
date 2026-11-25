pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

Item {
    id: root

    required property var modelData
    required property int index

    property var tone: null
    readonly property var effTone: tone ?? HubChapters.cardTone(0)

    readonly property string itemId: modelData && modelData.id ? String(modelData.id) : ""
    readonly property string itemTitle: modelData && modelData.title ? modelData.title : itemId
    readonly property string itemPreview: modelData && modelData.preview_url ? modelData.preview_url : ""
    readonly property string metaLine: {
        if (!modelData)
            return ""
        var parts = []
        var size = MatusWallpaperService.formatFileSize(modelData.file_size)
        if (size.length > 0)
            parts.push(size)
        var subs = MatusWallpaperService.formatSubCount(modelData.subscriptions)
        if (subs.length > 0)
            parts.push(subs + " subscribed")
        return parts.join(" \u00b7 ")
    }
    readonly property bool isSubscribed: Boolean(MatusWallpaperService.weSubscribed[itemId])
    readonly property bool isInstalled: Boolean(MatusWallpaperService.weItemMap[itemId])
    readonly property var download: MatusWallpaperService.weDownloads[itemId] || null
    readonly property bool isBusy: download && (download.status === "downloading" || download.status === "unsubscribing")
    readonly property bool isFailed: download && download.status === "error"

    Rectangle {
        id: wsThumb

        anchors.fill: parent
        radius: Theming.radiusMd
        color: root.effTone ? root.effTone.surfaceContHigh : Theming.surfaceContainerHigh
        opacity: root.isFailed ? Theming.opacityDisabled : 1.0
        scale: wsCardClickArea.pressed ? 0.98 : (wsThumbHover.hovered ? 1.02 : 1.0)
        z: wsThumbHover.hovered ? 1 : 0

        Behavior on scale {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }

        ClippingRectangle {
            anchors.fill: parent
            radius: wsThumb.radius
            color: "transparent"

            Image {
                id: wsThumbImg

                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: status === Image.Ready
                source: root.itemPreview
                sourceSize.width: MatusWallpaperService.thumbDecodeSize
                sourceSize.height: MatusWallpaperService.thumbDecodeSize
            }

            MatusIcon {
                anchors.centerIn: parent
                text: wsThumbImg.status === Image.Error ? "broken_image" : "image"
                color: Theming.surfaceVariantOn
                font.pixelSize: Theming.iconSizeLg
                visible: wsThumbImg.status === Image.Error || root.itemPreview.length === 0
            }

            MaterialLoadingIndicator {
                anchors.centerIn: parent
                implicitSize: Math.min(wsThumb.width, wsThumb.height) - Theming.spacingMd
                loading: root.itemPreview.length > 0 && wsThumbImg.status === Image.Loading
                visible: loading
            }

            // Bottom info bar: title + meta
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                implicitHeight: wsInfoCol.implicitHeight + 2 * Theming.spacingSm
                color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)

                ColumnLayout {
                    id: wsInfoCol

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theming.spacingSm
                    spacing: 0

                    MatusText {
                        Layout.fillWidth: true
                        text: root.itemTitle
                        elide: Text.ElideRight
                        size: Theming.fontSizeSmaller
                        weight: MatusText.Weight.Medium
                        color: Theming.surfaceOn
                    }

                    MatusText {
                        Layout.fillWidth: true
                        visible: root.metaLine.length > 0
                        text: root.metaLine
                        elide: Text.ElideRight
                        size: Theming.fontSizeSmaller
                        color: Theming.surfaceVariantOn
                    }
                }
            }

            // Hover highlight overlay
            Rectangle {
                anchors.fill: parent
                color: Theming.surfaceOn
                opacity: wsThumbHover.hovered && !root.isBusy ? 0.10 : 0.0
                visible: opacity > 0

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }
        }

        // Full-card hover sink
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            z: 0
        }

        // Click to apply (only for installed wallpapers when not downloading)
        MouseArea {
            id: wsCardClickArea

            anchors.fill: parent
            hoverEnabled: true
            enabled: root.isInstalled && !root.isBusy
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: {
                var installed = MatusWallpaperService.weItemMap[root.itemId]
                if (installed && installed.path) {
                    MatusLogger.log("Wp", "Applying installed workshop wallpaper: " + installed.path)
                    MatusWallpaperService.applyWallpaper(installed.path, true)
                }
            }
        }

        // Installed badge (top-right)
        Rectangle {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Theming.spacingSm
            width: Math.round(Theming.iconCircleSize * 0.75)
            height: width
            radius: width / 2
            color: root.effTone ? root.effTone.acc : Theming.primaryContainer
            visible: root.isInstalled
            z: 2

            MatusIcon {
                anchors.centerIn: parent
                text: "check"
                color: root.effTone ? root.effTone.accOn : Theming.primaryContainerOn
                font.pixelSize: Theming.iconSizeSm
            }
        }

        // Subscribed badge (top-left)
        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: Theming.spacingSm
            width: Math.round(Theming.iconCircleSize * 0.6)
            height: width
            radius: width / 2
            color: Theming.withAlpha(root.effTone ? root.effTone.acc : Theming.secondaryContainer, 0.9)
            visible: root.isSubscribed && !root.isInstalled
            z: 2

            MatusIcon {
                anchors.centerIn: parent
                text: "cloud_done"
                color: root.effTone ? root.effTone.accOn : Theming.secondaryContainerOn
                font.pixelSize: Theming.iconSizeSm
            }
        }

        // Downloading / busy overlay
        Rectangle {
            id: wsBusyOverlay

            anchors.fill: parent
            radius: wsThumb.radius
            color: Theming.withAlpha(Theming.surface, 0.72)
            visible: root.isBusy
            z: 3

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Theming.spacingSm

                MatusCircularProgress {
                    Layout.alignment: Qt.AlignHCenter
                    type: MatusCircularProgress.Type.Wavy
                    size: Theming.progressSize
                    thickness: Theming.progressThickness
                    value: root.download ? root.download.progress : 0
                    indicatorColor: root.effTone ? root.effTone.acc : Theming.primary
                    trackColor: Theming.withAlpha(root.effTone ? root.effTone.acc : Theming.primaryContainer, 0.40)
                    showStopIndicator: false
                    animated: true

                    contentItem: Component {
                        MatusText {
                            text: {
                                if (!root.download)
                                    return ""
                                if (root.download.status === "unsubscribing")
                                    return "..."
                                return Math.round((root.download.progress || 0) * 100)
                            }
                            color: Theming.surfaceOn
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.DemiBold
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignVCenter
                        }
                    }
                }

                MatusText {
                    Layout.alignment: Qt.AlignHCenter
                    text: {
                        if (!root.download)
                            return ""
                        if (root.download.status === "unsubscribing")
                            return "Unsubscribing..."
                        return root.download.message || "Downloading..."
                    }
                    color: Theming.surfaceOn
                    size: Theming.fontSizeSmaller
                    weight: MatusText.Weight.Medium
                    horizontalAlignment: Text.AlignHCenter
                }
            }
        }

        // Action buttons row on hover
        RowLayout {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theming.rowHeightSlim + Theming.spacingSm
            spacing: Theming.spacingSm
            opacity: wsThumbHover.hovered && !root.isBusy ? 1.0 : 0.0
            visible: opacity > 0
            z: 2

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            MatusButton {
                visible: !root.isBusy && !root.isFailed && MatusWallpaperService.steamConnected
                iconName: root.isSubscribed ? "cloud_off" : "cloud_download"
                text: root.isSubscribed ? "Unsubscribe" : "Subscribe"
                customColor: root.isSubscribed ? (root.effTone ? root.effTone.surfaceContHighest : Theming.surfaceContainerHighest) : (root.effTone ? root.effTone.acc : Theming.primary)
                customTextColor: root.isSubscribed ? (root.effTone ? root.effTone.on : Theming.surfaceOn) : (root.effTone ? root.effTone.accOn : Theming.primaryOn)
                onClicked: {
                    if (root.isSubscribed) {
                        MatusLogger.log("Wp", "Unsubscribe clicked for workshop item " + root.itemId)
                        MatusWallpaperService.unsubscribeWorkshop(root.itemId)
                    } else {
                        MatusLogger.log("Wp", "Subscribe clicked for workshop item " + root.itemId)
                        MatusWallpaperService.subscribeWorkshop(root.itemId)
                    }
                }
            }

            MatusButton {
                visible: root.isInstalled && !root.isBusy
                iconName: "wallpaper"
                text: "Apply"
                customColor: root.effTone ? root.effTone.acc : Theming.primary
                customTextColor: root.effTone ? root.effTone.accOn : Theming.primaryOn
                onClicked: {
                    var installed = MatusWallpaperService.weItemMap[root.itemId]
                    if (installed && installed.path) {
                        MatusLogger.log("Wp", "Apply clicked for workshop item " + root.itemId + " (" + installed.path + ")")
                        MatusWallpaperService.applyWallpaper(installed.path, true)
                    }
                }
            }

            MatusButton {
                visible: root.isFailed && !root.isBusy
                iconName: "error"
                text: root.download && root.download.message ? root.download.message : "Failed"
                customColor: Theming.errorContainer
                customTextColor: Theming.errorContainerOn
                onClicked: {
                    MatusLogger.log("Wp", "Retry download clicked: " + root.itemId)
                    MatusWallpaperService.subscribeWorkshop(root.itemId)
                }
            }
        }

        HoverHandler {
            id: wsThumbHover

            cursorShape: root.isInstalled && !root.isBusy ? Qt.PointingHandCursor : Qt.ArrowCursor
        }
    }
}
