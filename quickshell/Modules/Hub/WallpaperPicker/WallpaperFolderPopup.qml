pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Visual
import qs.Modules.Hub

Item {
    id: root

    property var tone: null
    readonly property var effTone: tone ?? HubChapters.cardTone(0)

    signal folderSelected(int index)
    signal addFolderRequested
    signal removeFolderRequested
    signal closeRequested

    implicitWidth: Math.round(290 * Theming.paddingMultiplier)
    implicitHeight: contentCol.implicitHeight + (Theming.spacingMd * 2)

    // Decoupled background & shadow (gotchas §23)
    Rectangle {
        anchors.fill: parent
        radius: Math.round(22 * Theming.radiusMultiplier)
        color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.96)
        layer.enabled: MatusConfig.appearance.shadowsEnabled
        layer.smooth: true

        layer.effect: MultiEffect {
            shadowEnabled: true
            shadowColor: Theming.modalShadowColor
            shadowOpacity: Theming.modalShadowOpacity
            shadowBlur: 0.75
            shadowVerticalOffset: Math.round(4 * Theming.paddingMultiplier)
        }
    }

    ColumnLayout {
        id: contentCol

        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingSm

        MatusText {
            text: "Wallpaper folders"
            size: Theming.fontSizeSmaller
            color: Theming.surfaceVariantOn
            weight: MatusText.Weight.Medium
            Layout.leftMargin: Theming.spacingSm
        }

        // Folder list
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Math.round(2 * Theming.spacingMultiplier)

            Repeater {
                model: MatusWallpaperService.directoryModel.length > 0 ? MatusWallpaperService.directoryModel : [
                    {
                        text: "Default (~/Pictures/Wallpapers)",
                        value: ""
                    }
                ]

                Item {
                    id: folderRow

                    required property var modelData
                    required property int index

                    readonly property bool active: MatusWallpaperService.selectedDirectoryIndex === folderRow.index

                    Layout.fillWidth: true
                    implicitHeight: Math.round(38 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: Math.round(12 * Theming.radiusMultiplier)
                        color: folderRow.active ? Theming.withAlpha(root.effTone.acc, 0.16) : (folderMa.containsMouse ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover) : "transparent")

                        Behavior on color {
                            MatusColorAnim {
                                type: MatusAnim.FastEffects
                            }
                        }

                        MatusRipple {
                            id: folderRipple

                            anchors.fill: parent
                            cornerRadius: parent.radius
                            rippleColor: folderRow.active ? root.effTone.acc : Theming.surfaceOn
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theming.spacingSm
                            anchors.rightMargin: Theming.spacingSm
                            spacing: Theming.spacingSm

                            MatusIcon {
                                text: folderRow.active ? "folder_open" : "folder"
                                fill: folderRow.active ? 1.0 : 0.0
                                font.pixelSize: Theming.iconSize
                                color: folderRow.active ? root.effTone.acc : Theming.surfaceVariantOn
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: folderRow.modelData.text
                                size: Theming.fontSizeSmall
                                weight: folderRow.active ? MatusText.Weight.DemiBold : MatusText.Weight.Regular
                                color: folderRow.active ? root.effTone.acc : Theming.surfaceOn
                                elide: Text.ElideMiddle
                            }

                            MatusIcon {
                                text: "check"
                                font.pixelSize: Theming.iconSize
                                color: root.effTone.acc
                                visible: folderRow.active
                            }
                        }

                        MouseArea {
                            id: folderMa

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: function (mouse) {
                                folderRipple.triggerRipple(mouse.x, mouse.y)
                            }
                            onClicked: {
                                MatusWallpaperService.selectDirectory(folderRow.index)
                                root.folderSelected(folderRow.index)
                                root.closeRequested()
                            }
                        }
                    }
                }
            }
        }

        MatusDivider {
            Layout.fillWidth: true
            Layout.topMargin: Theming.spacingXs
            Layout.bottomMargin: Theming.spacingXs
        }

        // Folder actions: Add & Remove
        RowLayout {
            Layout.fillWidth: true
            spacing: Theming.spacingSm

            MatusButton {
                Layout.fillWidth: true
                size: MatusButton.Size.S
                iconName: "create_new_folder"
                text: "Add folder"
                customColor: root.effTone.acc
                customTextColor: root.effTone.accOn
                onClicked: {
                    root.addFolderRequested()
                    root.closeRequested()
                }
            }

            MatusButton {
                Layout.fillWidth: true
                size: MatusButton.Size.S
                iconName: "folder_delete"
                text: "Remove"
                customColor: Theming.secondaryContainer
                customTextColor: Theming.secondaryContainerOn
                enabled: MatusWallpaperService.directoryModel.length > 0
                onClicked: {
                    root.removeFolderRequested()
                    root.closeRequested()
                }
            }
        }
    }
}
