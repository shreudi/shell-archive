pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Visual
import qs.Modules.Hub
import qs.Modules.Hub.Shared

HubView {
    id: root

    property var barWindow: null

    signal changeWallpaperRequested
    signal wallpaperSettingsRequested
    signal appearanceSettingsRequested
    signal backgroundWidgetsRequested

    title: "Wallpaper & Theming"

            // Landscape Preview Container
            Item {
                width: parent.width
                height: 292 * Theming.spacingMultiplier

                Rectangle {
                    id: previewContainer

                    width: Math.min(parent.width, 520 * Theming.spacingMultiplier)
                    height: 292 * Theming.spacingMultiplier
                    anchors.horizontalCenter: parent.horizontalCenter
                    radius: 24 * Theming.radiusMultiplier
                    color: Theming.surfaceContainerHigh
                    clip: true

                    Rectangle {
                        id: previewMask

                        anchors.fill: parent
                        radius: previewContainer.radius
                        visible: false
                        layer.enabled: true
                    }

                    Item {
                        anchors.fill: parent
                        layer.enabled: true
                        layer.effect: MultiEffect {
                            maskEnabled: true
                            maskSource: previewMask
                            maskThresholdMin: 0.5
                            maskSpreadAtMin: 1.0
                        }

                        Image {
                            anchors.fill: parent
                            source: "file://" + MatusWallpaperService.resolvedPath()
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        color: "black"
                        opacity: (previewMA.containsMouse && MatusConfig.wallpaperEnabled) ? 0.35 : 0.0
                        radius: previewContainer.radius

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Theming.motionDurationFastEffects
                            }
                        }
                    }

                    MatusButton {
                        id: changeWpFAB

                        anchors.centerIn: parent
                        text: "Change wallpaper"
                        iconName: "wallpaper"
                        active: true
                        enabled: MatusConfig.wallpaperEnabled
                        opacity: (previewMA.containsMouse && enabled) ? 1.0 : 0.0
                        visible: opacity > 0.01
                        onClicked: root.changeWallpaperRequested()

                        Behavior on opacity {
                            NumberAnimation {
                                duration: Theming.motionDurationFastEffects
                            }
                        }
                    }

                    // Sits ABOVE the FAB on purpose so hover tracking spans the whole
                    // preview (incl. the FAB — the FAB opacity binds to containsMouse).
                    // Clicks pass through via propagateComposedEvents. Do NOT reorder:
                    // putting the FAB on top makes containsMouse false over its bounds
                    // (MatusButton has its own hover-enabled MouseArea) and the FAB fades
                    // out while hovered.
                    MouseArea {
                        id: previewMA

                        anchors.fill: parent
                        hoverEnabled: true
                        propagateComposedEvents: true
                        onClicked: function (mouse) {
                            mouse.accepted = false;
                        }
                    }
                }
            }

            // Settings list
            Column {
                width: parent.width
                spacing: Theming.spacingMd

                MatusSettingsRow {
                    iconName: "wallpaper"
                    title: "Wallpaper manager"
                    subtitle: "Manage wallpapers from Matushell"
                    active: MatusConfig.wallpaperEnabled

                    MatusToggleSwitch {
                        checked: MatusConfig.wallpaperEnabled
                        onToggled: {
                            MatusConfig.wallpaperEnabled = !MatusConfig.wallpaperEnabled;
                            MatusLogger.log("Set", "Wallpaper manager: " + MatusConfig.wallpaperEnabled);
                        }
                    }
                }

                HubNavRow {
                    id: wpSettingsRow

                    enabled: MatusConfig.wallpaperEnabled
                    iconName: "wallpaper"
                    title: "Wallpaper Settings"
                    subtitle: "Configure wallpaper transition effects, colors and color generator"
                    onClicked: root.wallpaperSettingsRequested()
                }
            }

            MatusDivider {}

            HubNavRow {
                iconName: "palette"
                title: "Appearance Settings"
                subtitle: "Customize transparency, blur, animations, and scaling"
                onClicked: root.appearanceSettingsRequested()
            }

            MatusDivider {}

            HubNavRow {
                iconName: "graphic_eq"
                title: "Background Widget Settings"
                subtitle: "Configure audio visualizer mountain-wave settings"
                onClicked: root.backgroundWidgetsRequested()
            }
}
