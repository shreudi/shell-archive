pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import qs.Core
import qs.Services
import qs.Components.Overlays
import qs.Components.Visual

MatusCenteredOverlay {
    id: root

    windowNamespace: "matushell:wallpaperpicker"
    modalWidth: 720
    modalHeight: 520

    onCloseRequested: root.close()

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingLg
        spacing: Theming.spacingMd

        Text {
            Layout.fillWidth: true

            text: "Wallpapers"
            color: Theming.primary
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeHuge
            font.variableAxes: Theming.fontAxesDemiBold
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theming.spacingSm

            Text {
                text: "Folder:"
                color: Theming.primary
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                font.variableAxes: Theming.fontAxesMedium
            }

            Text {
                Layout.fillWidth: true

                text: MatusWallpaperService.effectiveDirectory
                color: Theming.surfaceVariantOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                font.variableAxes: Theming.fontAxesRegular
                elide: Text.ElideMiddle
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            GridView {
                id: grid

                anchors.fill: parent
                clip: true
                cellWidth: Math.floor(width / 3)
                cellHeight: Math.floor(cellWidth * 0.6)

                model: FolderListModel {
                    folder: MatusWallpaperService.effectiveDirectory
                    nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.avif"]
                    showDirs: false
                    showDotAndDotDot: false
                    sortCaseSensitive: false
                }

                delegate: Item {
                    required property url fileUrl

                    width: GridView.view.cellWidth - Theming.spacing
                    height: GridView.view.cellHeight - Theming.spacing

                    Rectangle {
                        id: thumb

                        anchors.fill: parent
                        radius: Theming.radiusMd
                        clip: true
                        color: Theming.surfaceContainerHigh

                        // ponytail: Rectangle.clip ignores rounded corners — mask
                        // the image to the rounded shape via MultiEffect (perf §2).
                        Rectangle {
                            id: thumbMask

                            anchors.fill: parent
                            radius: thumb.radius
                            visible: false
                            layer.enabled: true
                        }

                        Item {
                            id: thumbImageLayer

                            anchors.fill: parent
                            layer.enabled: true
                            layer.effect: MultiEffect {
                                maskEnabled: true
                                maskSource: thumbMask
                                maskThresholdMin: 0.5
                                maskSpreadAtMin: 1.0
                            }

                            Image {
                                anchors.fill: parent
                                source: fileUrl
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize.width: 256
                                sourceSize.height: 256
                            }
                        }

                        Rectangle {
                            anchors.top: parent.top
                            anchors.right: parent.right
                            anchors.margins: Theming.spacingSm
                            width: Math.round(Theming.iconCircleSize * 0.75)
                            height: width
                            radius: width / 2
                            color: Theming.primaryContainer
                            visible: MatusWallpaperService.isCurrentWallpaper(fileUrl)

                            MatusIcon {
                                anchors.centerIn: parent

                                text: "check"
                                color: Theming.primaryContainerOn
                                font.pixelSize: Theming.iconSizeSm
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: MatusWallpaperService.applyWallpaper(fileUrl)
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: grid.count === 0

                text: "No images found in\n" + MatusWallpaperService.effectiveDirectory
                color: Theming.surfaceVariantOn
                horizontalAlignment: Text.AlignHCenter
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
            }
        }
    }
}
