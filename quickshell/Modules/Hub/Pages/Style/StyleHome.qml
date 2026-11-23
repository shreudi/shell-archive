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
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    title: "Style & Theming"
    titleIconName: "wallpaper"

    // Viewport dimensions for responsive hero sizing
    readonly property real _availableH: root.flickable ? root.flickable.height : 540
    readonly property real _availableW: root.flickable ? root.flickable.width : 800

    // Adaptive hero stack:
    // Wallpaper visual (compact widescreen) + Horizontally oriented source color picker + Palette barcode
    ColumnLayout {
        id: heroCol

        width: parent ? parent.width : 0
        spacing: Math.round(10 * Theming.spacingMultiplier)

        // 1. Wallpaper Visual (compact, borderless, widescreen preview)
        ClippingRectangle {
            id: wallVisualCard

            Layout.fillWidth: true
            Layout.preferredHeight: {
                var baseH = Math.round(190 * Theming.paddingMultiplier)
                var scaledH = Math.round(root._availableH * 0.28)
                return Math.max(baseH, Math.min(scaledH, Math.round(270 * Theming.paddingMultiplier)))
            }
            Layout.minimumHeight: Math.round(160 * Theming.paddingMultiplier)

            radius: Math.round(20 * Theming.radiusMultiplier)
            color: root.tone ? root.tone.well : Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

            MatusWallVisual {
                id: wallVisual

                anchors.fill: parent
                visible: MatusConfig.wallpaper.enabled
                opacity: MatusConfig.wallpaper.enabled ? 1.0 : 0.0
                poster: true
                decodeSize: Qt.size(1920, 1080)
                path: MatusConfig.wallpaper.enabled ? (MatusWallpaperService.currentPath || MatusWallpaperService.defaultPath()) : ""
                scale: previewHover.hovered && visible ? 1.02 : 1.0

                Behavior on scale {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.DefaultEffects
                    }
                }
            }

            // Disabled placeholder centered inside the card
            Column {
                anchors.centerIn: parent
                visible: !MatusConfig.wallpaper.enabled
                opacity: !MatusConfig.wallpaper.enabled ? 1.0 : 0.0
                spacing: Theming.spacingMd

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.DefaultEffects
                    }
                }

                MaterialWatermark {
                    anchors.horizontalCenter: parent.horizontalCenter
                }

                MatusText {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Wallpaper manager is disabled"
                    color: root.tone ? root.tone.on : Theming.surfaceVariantOn
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Medium
                }
            }

            // Hover dimming overlay
            Rectangle {
                anchors.fill: parent
                color: "black"
                opacity: (previewHover.hovered && MatusConfig.wallpaper.enabled) ? 0.35 : 0.0
                radius: wallVisualCard.radius

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            // Change Wallpaper button on hover
            MatusButton {
                id: changeWpFAB

                anchors.centerIn: parent
                text: "Change wallpaper"
                iconName: "wallpaper"
                active: true
                customColor: root.tone ? root.tone.acc : Theming.primary
                customTextColor: root.tone ? root.tone.accOn : Theming.primaryOn
                enabled: MatusConfig.wallpaper.enabled && !MatusGamemodeService.isLocked("wallpaper")
                opacity: (previewHover.hovered && enabled) ? 1.0 : 0.0
                visible: opacity > 0.01
                scale: visible ? 1.0 : 0.9
                onClicked: root.hubState.openSubPage(1)

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                Behavior on scale {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }
            }

            HoverHandler {
                id: previewHover
            }

            TapHandler {
                enabled: MatusConfig.wallpaper.enabled && !MatusGamemodeService.isLocked("wallpaper")
                onTapped: root.hubState.openSubPage(1)
            }
        }

        // 2. Horizontally Oriented Source Color Rectangle Picker
        Item {
            id: sourceColorHost

            readonly property bool pickerEnabled: MatusConfig.wallpaper.enabled && !MatusConfig.wallpaper.useCustomGenerator
            readonly property real _spacing: Math.round(8 * Theming.spacingMultiplier)
            readonly property int _count: Math.max(1, MatusMatugenService.sourceColors.length)
            readonly property real _totalGaps: Math.max(0, _count - 1) * _spacing
            readonly property real _availW: width - _totalGaps
            readonly property real _inactiveW: Math.round(_availW * 0.18)
            readonly property real _activeW: _count > 1 ? (_availW - (_count - 1) * _inactiveW) : _availW

            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(54 * Theming.paddingMultiplier)
            opacity: pickerEnabled ? 1.0 : Theming.opacityDisabled

            Component.onCompleted: MatusMatugenService.ensureSourceColors()

            Row {
                id: sourceRow

                anchors.fill: parent
                visible: MatusMatugenService.sourceColors.length > 0
                spacing: sourceColorHost._spacing

                Repeater {
                    model: MatusMatugenService.sourceColors.length

                    Rectangle {
                        id: srcCard

                        required property int index

                        readonly property bool active: MatusMatugenService.sourceIndex === index
                        readonly property color sourceColor: MatusMatugenService.sourceColors[index] || "transparent"

                        width: active ? sourceColorHost._activeW : sourceColorHost._inactiveW
                        height: sourceRow.height
                        radius: Math.round((active ? 20 : 14) * Theming.radiusMultiplier)
                        color: srcCard.sourceColor
                        border.width: active ? 2 : 1
                        border.color: active ? (root.tone ? root.tone.acc : Theming.primary) : Theming.withAlpha(Theming.outlineVariant, 0.20)

                        Behavior on width {
                            MatusAnim {
                                type: MatusAnim.FastSpatial
                            }
                        }

                        Behavior on radius {
                            MatusAnim {
                                type: MatusAnim.FastSpatial
                            }
                        }

                        Behavior on color {
                            MatusColorAnim {
                                type: MatusAnim.FastEffects
                            }
                        }

                        Behavior on border.color {
                            MatusColorAnim {
                                type: MatusAnim.FastEffects
                            }
                        }

                        // Subtle hover overlay when inactive
                        Rectangle {
                            anchors.fill: parent
                            color: "black"
                            radius: srcCard.radius
                            opacity: (cardHover.hovered && !srcCard.active) ? 0.12 : 0.0

                            Behavior on opacity {
                                MatusAnim {
                                    type: MatusAnim.FastEffects
                                }
                            }
                        }

                        // Active checkmark badge
                        Rectangle {
                            anchors.centerIn: parent
                            width: Math.round(32 * Theming.paddingMultiplier)
                            height: width
                            radius: width / 2
                            color: Theming.withAlpha(Theming.surfaceContainerLowest, 0.90 * MatusConfig.appearance.layerTransparency)
                            border.width: 1
                            border.color: Theming.withAlpha(Theming.outlineVariant, 0.3)
                            opacity: srcCard.active ? 1.0 : 0.0
                            scale: srcCard.active ? 1.0 : 0.6
                            visible: opacity > 0.01

                            Behavior on opacity {
                                MatusAnim {
                                    type: MatusAnim.FastEffects
                                }
                            }

                            Behavior on scale {
                                MatusAnim {
                                    type: MatusAnim.FastSpatial
                                }
                            }

                            MatusIcon {
                                anchors.centerIn: parent
                                text: "check"
                                font.pixelSize: Math.round(18 * Theming.paddingMultiplier)
                                color: root.tone ? root.tone.acc : Theming.primary
                            }
                        }

                        HoverHandler {
                            id: cardHover
                            cursorShape: Qt.PointingHandCursor
                        }

                        TapHandler {
                            enabled: sourceColorHost.pickerEnabled && MatusMatugenService.sourceColors[srcCard.index] !== undefined
                            onTapped: MatusMatugenService.setSourceIndex(srcCard.index)
                        }
                    }
                }
            }

            MatusSpinner {
                anchors.centerIn: parent
                running: sourceColorHost.pickerEnabled && !MatusMatugenService.sourceColorsSettled && MatusMatugenService.sourceColors.length === 0
                visible: running
            }

            MaterialWatermark {
                anchors.centerIn: parent
                visible: MatusMatugenService.sourceColors.length === 0 && (MatusMatugenService.sourceColorsSettled || !sourceColorHost.pickerEnabled)
            }
        }

        // 3. Material 3 Palette Barcode Illustrator
        HubPaletteBarcode {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(52 * Theming.paddingMultiplier)
            tone: root.tone
        }
    }

    // Spacer between hero section and the section list
    Item {
        implicitHeight: Math.round(12 * Theming.spacingMultiplier)
    }

    // Wallpaper & Theming Section
    HubSectionHeader {
        first: true
        text: "Wallpaper & Theming"
    }

    // Wallpaper Settings Card
    HubNavRow {
        first: true
        last: false
        iconName: "wallpaper"
        title: "Wallpaper Settings"
        subtitle: "Manage wallpapers, parallax and transitions"
        onClicked: root.hubState.openSubPage(2)
    }

    HubNavRow {
        id: themeSettingsRow

        first: false
        last: true
        iconName: "palette"
        title: "Theme Settings"
        subtitle: "Configure theme mode, color scheme and color generator"
        onClicked: root.hubState.openSubPage(3)
    }

    // Style & Appearance Section
    HubSectionHeader {
        first: false
        text: "Style & Appearance"
    }

    // Style & Appearance Card
    HubNavRow {
        first: true
        last: true
        iconName: "palette"
        title: "Appearance Settings"
        subtitle: "Customise appearance, scaling and animations"
        onClicked: root.hubState.openSubPage(4)
    }
}
