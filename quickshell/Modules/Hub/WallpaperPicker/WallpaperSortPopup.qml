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

    property int activeProvider: 0
    property int weMode: 0
    property int activeSort: 0
    property int activeCategory: 0
    property var tone: null

    readonly property var effTone: tone ?? HubChapters.cardTone(0)
    readonly property bool isWeInstalled: root.activeProvider === 1 && root.weMode === 0
    readonly property bool isWeWorkshop: root.activeProvider === 1 && root.weMode === 1

    readonly property var sortSectionTitle: root.isWeWorkshop ? "Workshop category" : "Sort wallpapers"

    readonly property var sortOptions: {
        if (root.isWeWorkshop) {
            return [
                {
                    text: "Trending",
                    icon: "local_fire_department"
                },
                {
                    text: "Top Rated",
                    icon: "thumb_up"
                },
                {
                    text: "Newest",
                    icon: "fiber_new"
                },
                {
                    text: "Most Subscribed",
                    icon: "groups"
                },
                {
                    text: "Recently Updated",
                    icon: "update"
                }
            ]
        }
        if (root.isWeInstalled) {
            return [
                {
                    text: "Name (A to Z)",
                    icon: "sort_by_alpha"
                },
                {
                    text: "Name (Z to A)",
                    icon: "sort_by_alpha"
                }
            ]
        }
        return [
            {
                text: "Date added (newest first)",
                icon: "schedule"
            },
            {
                text: "Date added (oldest first)",
                icon: "history"
            },
            {
                text: "Name (A to Z)",
                icon: "sort_by_alpha"
            },
            {
                text: "Name (Z to A)",
                icon: "sort_by_alpha"
            },
            {
                text: "Size (largest first)",
                icon: "swap_vert"
            },
            {
                text: "Size (smallest first)",
                icon: "swap_vert"
            }
        ]
    }

    readonly property var categoryOptions: {
        if (root.activeProvider === 1) {
            return [
                {
                    text: "All",
                    icon: "grid_view"
                },
                {
                    text: "Scenes",
                    icon: "animation"
                },
                {
                    text: "Videos",
                    icon: "movie"
                }
            ]
        }
        if (MatusConfig.wallpaper.parallaxEnabled) {
            return [
                {
                    text: "All",
                    icon: "grid_view"
                },
                {
                    text: "Static",
                    icon: "image"
                }
            ]
        }
        return [
            {
                text: "All",
                icon: "grid_view"
            },
            {
                text: "Static",
                icon: "image"
            },
            {
                text: "GIF",
                icon: "animation"
            },
            {
                text: "Video",
                icon: "movie"
            }
        ]
    }

    signal sortSelected(int index)
    signal categorySelected(int index)
    signal closeRequested

    implicitWidth: Math.max(Math.round(330 * Theming.paddingMultiplier), mainCol.implicitWidth + (Theming.spacingMd * 2))
    implicitHeight: mainCol.implicitHeight + (Theming.spacingMd * 2)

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
        id: mainCol

        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingSm

        // Category filter chips
        MatusText {
            text: root.isWeWorkshop ? "Workshop type" : "Category"
            size: Theming.fontSizeSmaller
            color: Theming.surfaceVariantOn
            weight: MatusText.Weight.Medium
            Layout.leftMargin: Theming.spacingSm
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theming.spacingSm

            Repeater {
                model: root.categoryOptions

                Item {
                    id: catSlot

                    required property var modelData
                    required property int index

                    Layout.fillWidth: true
                    implicitWidth: catChip.implicitWidth
                    implicitHeight: catChip.implicitHeight

                    MatusChip {
                        id: catChip

                        anchors.fill: parent
                        size: MatusChip.Size.S
                        textAlignment: Text.AlignHCenter
                        iconName: catSlot.modelData.icon
                        text: catSlot.modelData.text
                        active: root.activeCategory === catSlot.index
                        tone: root.effTone
                        onClicked: {
                            root.categorySelected(catSlot.index)
                            if (root.isWeWorkshop)
                                root.closeRequested()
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

        // Section title
        MatusText {
            text: root.sortSectionTitle
            size: Theming.fontSizeSmaller
            color: Theming.surfaceVariantOn
            weight: MatusText.Weight.Medium
            Layout.leftMargin: Theming.spacingSm
        }

        // Sort options list
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Math.round(2 * Theming.spacingMultiplier)

            Repeater {
                model: root.sortOptions

                Item {
                    id: sortRow

                    required property var modelData
                    required property int index

                    readonly property bool active: root.activeSort === sortRow.index

                    Layout.fillWidth: true
                    implicitWidth: sortRowContent.implicitWidth + (Theming.spacingSm * 2)
                    implicitHeight: Math.round(36 * Theming.paddingMultiplier)

                    Rectangle {
                        anchors.fill: parent
                        radius: Math.round(12 * Theming.radiusMultiplier)
                        color: sortRow.active ? Theming.withAlpha(root.effTone.acc, 0.16) : (rowMa.containsMouse ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover) : "transparent")

                        Behavior on color {
                            MatusColorAnim {
                                type: MatusAnim.FastEffects
                            }
                        }

                        MatusRipple {
                            id: sortRipple

                            anchors.fill: parent
                            cornerRadius: parent.radius
                            rippleColor: sortRow.active ? root.effTone.acc : Theming.surfaceOn
                        }

                        RowLayout {
                            id: sortRowContent

                            anchors.fill: parent
                            anchors.leftMargin: Theming.spacingSm
                            anchors.rightMargin: Theming.spacingSm
                            spacing: Theming.spacingSm

                            MatusIcon {
                                text: sortRow.modelData.icon
                                font.pixelSize: Theming.iconSize
                                color: sortRow.active ? root.effTone.acc : Theming.surfaceVariantOn
                            }

                            MatusText {
                                Layout.fillWidth: true
                                text: sortRow.modelData.text
                                size: Theming.fontSizeSmall
                                weight: sortRow.active ? MatusText.Weight.DemiBold : MatusText.Weight.Regular
                                color: sortRow.active ? root.effTone.acc : Theming.surfaceOn
                                elide: Text.ElideRight
                            }

                            MatusIcon {
                                text: "check"
                                font.pixelSize: Theming.iconSize
                                color: root.effTone.acc
                                visible: sortRow.active
                            }
                        }

                        MouseArea {
                            id: rowMa

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPressed: function (mouse) {
                                sortRipple.triggerRipple(mouse.x, mouse.y)
                            }
                            onClicked: {
                                root.sortSelected(sortRow.index)
                                root.closeRequested()
                            }
                        }
                    }
                }
            }
        }
    }
}
