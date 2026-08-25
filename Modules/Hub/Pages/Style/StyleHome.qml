pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    title: "Style & Theming"
    titleIconName: "wallpaper"

    // Wallpaper preview
    Item {
        implicitWidth: parent ? parent.width : 0
        implicitHeight: 292 * Theming.spacingMultiplier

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
                onClicked: root.hubState.openSubPage(1)

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theming.motionDurationFastEffects
                    }
                }
            }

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

    // Spacer between the wallpaper preview and the section list.
    Item {
        implicitHeight: 16 * Theming.spacingMultiplier
    }

    // Wallpaper & Theming Section
    HubSectionHeader {
        first: true
        text: "Wallpaper & Theming"
    }

    // Wallpaper Settings Card
    MatusConnectedToggleRow {
        first: true
        last: false
        iconName: "wallpaper"
        title: "Wallpaper manager"
        subtitle: "Manage wallpapers from Matushell"
        active: MatusConfig.wallpaperEnabled
        checked: MatusConfig.wallpaperEnabled
        onToggled: {
            MatusConfig.wallpaperEnabled = !MatusConfig.wallpaperEnabled;
            MatusLogger.log("Set", "Wallpaper manager: " + MatusConfig.wallpaperEnabled);
        }
    }

    MatusConnectedRow {
        enabled: MatusConfig.wallpaperEnabled
        active: MatusConfig.wallpaperEnabled
        first: false
        last: false
        interactive: false
        iconName: "animation"
        title: "Transition"
        subtitle: {
            switch (MatusConfig.wallpaperTransition) {
            case "fade":
                return "Cross-fade";
            case "zoomIn":
                return "Zoom in";
            case "zoomOut":
                return "Zoom out";
            default:
                return "Random mix of all effects";
            }
        }

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: [
                    {
                        text: "Random",
                        value: "random"
                    },
                    {
                        text: "Fade",
                        value: "fade"
                    },
                    {
                        text: "Zoom in",
                        value: "zoomIn"
                    },
                    {
                        text: "Zoom out",
                        value: "zoomOut"
                    }
                ]
                currentIndex: ["random", "fade", "zoomIn", "zoomOut"].indexOf(MatusConfig.wallpaperTransition)
                onSelected: function (index) {
                    MatusConfig.wallpaperTransition = model[index].value;
                    MatusLogger.log("Set", "Wallpaper transition: " + model[index].value);
                }
            }
        ]
    }

    HubNavRow {
        id: themeSettingsRow

        first: false
        last: true
        iconName: "wallpaper"
        title: "Theme Settings"
        subtitle: "Configure theme mode, color scheme and color generator"
        onClicked: root.hubState.openSubPage(2)
    }

    // Style & Appearance Section
    HubSectionHeader {
        first: false
        text: "Style & Appearance"
    }

    // Style & Appearance Card
    HubNavRow {
        first: true
        last: false
        iconName: "palette"
        title: "Appearance Settings"
        subtitle: "Customise appearance, scaling and animations "
        onClicked: root.hubState.openSubPage(3)
    }

    HubNavRow {
        first: false
        last: true
        iconName: "graphic_eq"
        title: "Background Widget Settings"
        subtitle: "Configure background widgets"
        onClicked: root.hubState.openSubPage(4)
    }
}
