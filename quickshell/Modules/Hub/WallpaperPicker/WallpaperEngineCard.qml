pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

Item {
    id: root

    required property var modelData
    required property int index

    property string selectedId: ""
    property var tone: null
    readonly property var effTone: tone ?? HubChapters.cardTone(0)

    readonly property string itemPath: (modelData && modelData.path) || ""
    readonly property string itemTitle: (modelData && (modelData.title || modelData.id)) || ""
    readonly property string itemId: (modelData && modelData.id) ? String(modelData.id) : ""
    readonly property string itemType: (modelData && modelData.type) || "scene"
    readonly property bool isCurrent: MatusWallpaperService.isCurrentWallpaper(itemPath)

    signal clicked(string id, string path)

    Rectangle {
        id: weThumb

        anchors.fill: parent
        radius: Theming.radiusMd
        color: root.effTone ? root.effTone.surfaceContHigh : Theming.surfaceContainerHigh
        scale: weThumbMouse.pressed ? 0.98 : (weThumbHover.hovered ? 1.02 : 1.0)
        z: weThumbHover.hovered ? 1 : 0

        Behavior on scale {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }

        ClippingRectangle {
            id: weThumbClip

            anchors.fill: parent
            radius: weThumb.radius
            color: "transparent"

            MatusWallVisual {
                id: weThumbImg

                anchors.fill: parent
                path: root.itemPath
            }

            MaterialLoadingIndicator {
                anchors.centerIn: parent
                implicitSize: Math.min(weThumb.width, weThumb.height) - Theming.spacingMd
                loading: weThumbImg.status === Image.Loading
                visible: loading
            }

            MatusIcon {
                anchors.centerIn: parent
                text: "broken_image"
                color: Theming.surfaceVariantOn
                font.pixelSize: Theming.iconSizeLg
                visible: weThumbImg.status === Image.Error
            }

            // Type badge (bottom-right: scene vs video)
            Rectangle {
                anchors.bottom: parent.bottom
                anchors.right: parent.right
                anchors.margins: Theming.spacingSm
                width: Math.round(Theming.iconCircleSize * 0.75)
                height: width
                radius: width / 2
                color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)

                MatusIcon {
                    anchors.centerIn: parent
                    text: root.itemType === "video" ? "movie" : "animation"
                    color: Theming.surfaceOn
                    font.pixelSize: Theming.iconSizeSm
                }
            }

            Rectangle {
                anchors.fill: parent
                color: Theming.surfaceOn
                opacity: weThumbHover.hovered ? 0.10 : 0.0

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            MatusRipple {
                id: weCardRipple

                anchors.fill: parent
                cornerRadius: weThumb.radius
                rippleColor: root.effTone.accOn
            }
        }

        // Active / selected highlight ring
        Rectangle {
            anchors.fill: parent
            radius: weThumb.radius
            color: "transparent"
            border.width: root.isCurrent ? Math.round(3 * Theming.paddingMultiplier) : 2
            border.color: root.isCurrent ? root.effTone.acc : Theming.withAlpha(root.effTone.acc, 0.6)
            visible: root.isCurrent || (root.selectedId === root.itemId)
            z: 2
        }

        // Active wallpaper checkmark badge
        Rectangle {
            id: weCurrentBadge

            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: Theming.spacingSm
            width: Math.round(Theming.iconCircleSize * 0.75)
            height: width
            radius: width / 2
            color: root.effTone ? root.effTone.acc : Theming.primaryContainer
            visible: root.isCurrent
            z: 2

            MatusIcon {
                anchors.centerIn: parent
                text: "check"
                color: root.effTone ? root.effTone.accOn : Theming.primaryContainerOn
                font.pixelSize: Theming.iconSizeSm
            }
        }

        MouseArea {
            id: weThumbMouse

            anchors.fill: parent
            hoverEnabled: true
            onPressed: function (mouse) {
                weCardRipple.triggerRipple(mouse.x, mouse.y)
            }
            onClicked: {
                root.clicked(root.itemId, root.itemPath)
                MatusWallpaperService.applyWallpaper(root.itemPath, true)
            }
        }

        HoverHandler {
            id: weThumbHover

            cursorShape: Qt.PointingHandCursor
            onHoveredChanged: {
                if (weThumbHover.hovered) {
                    weNameAnim.reset()
                    weNameAnim.start()
                    if (root.isCurrent)
                        MatusMatugenService.ensureSourceColors()
                } else {
                    weNameAnim.reset()
                }
            }
        }

        // Hover title pill
        Rectangle {
            id: weNamePill

            readonly property real maxNameWidth: Math.max(0, root.width - (root.isCurrent ? Math.round(Theming.iconCircleSize * 0.75) + Theming.spacingSm : 0) - 2 * Theming.spacingSm)

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.margins: Theming.spacingSm
            width: Math.min(weNameText.implicitWidth + 2 * Theming.spacing, maxNameWidth)
            implicitHeight: weNameText.implicitHeight + 2 * Theming.spacingSm
            height: implicitHeight
            radius: height / 2
            color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)
            opacity: 0.0
            visible: opacity > 0.01

            MatusText {
                id: weNameText

                anchors.fill: parent
                anchors.leftMargin: Theming.spacing
                anchors.rightMargin: Theming.spacing
                text: root.itemTitle
                elide: Text.ElideMiddle
                size: Theming.fontSizeSmaller
            }

            FadeAnim {
                id: weNameAnim

                target: weNamePill
                delayBase: 120
            }
        }

        // Hover swatch dock
        Rectangle {
            id: weSwatchDock

            readonly property bool show: weThumbHover.hovered && root.isCurrent && MatusMatugenService.sourceColors.length > 0

            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.margins: Theming.spacingSm
            implicitWidth: weSwatchRow.implicitWidth + 2 * Theming.spacing
            implicitHeight: weSwatchRow.implicitHeight + 2 * Theming.spacing
            radius: height / 2
            color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)
            opacity: 0.0
            visible: opacity > 0.01

            onShowChanged: {
                if (weSwatchDock.show) {
                    weSwatchAnim.reset()
                    weSwatchAnim.start()
                } else {
                    weSwatchAnim.reset()
                }
            }

            Row {
                id: weSwatchRow

                anchors.centerIn: parent
                spacing: Theming.spacing

                Repeater {
                    model: MatusMatugenService.sourceColors.length

                    delegate: Item {
                        id: weSwatchSlot

                        required property int index

                        readonly property bool active: MatusMatugenService.sourceIndex === weSwatchSlot.index
                        readonly property var colors: MatusMatugenService.sourceSwatchFor(weSwatchSlot.index)

                        width: Math.round(30 * Theming.paddingMultiplier)
                        height: width

                        MatusColorSwatch {
                            anchors.fill: parent
                            colors: weSwatchSlot.colors
                            opacity: weSwatchSlot.active || weSwatchMa.containsMouse ? 1.0 : Theming.opacityHint
                            scale: weSwatchMa.containsMouse ? 1.15 : 1.0

                            Behavior on scale {
                                MatusAnim {
                                    type: MatusAnim.FastSpatial
                                }
                            }
                        }

                        MouseArea {
                            id: weSwatchMa

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: MatusMatugenService.setSourceIndex(weSwatchSlot.index)
                        }
                    }
                }
            }

            FadeAnim {
                id: weSwatchAnim

                target: weSwatchDock
                delayBase: 120
            }
        }
    }
}
