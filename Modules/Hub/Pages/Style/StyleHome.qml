pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    title: "Style & Theming"
    titleIconName: "wallpaper"

    // Wallpaper and Colour Layout
    RowLayout {
        width: parent ? parent.width : 0
        spacing: 12 * Theming.spacingMultiplier

        // Left spacer to push content to the center
        Item {
            Layout.fillWidth: true
        }

        // Wallpaper preview
        Rectangle {
            id: previewContainer

            Layout.preferredWidth: 520 * Theming.spacingMultiplier
            Layout.maximumWidth: 520 * Theming.spacingMultiplier
            Layout.fillWidth: true // Allows shrinking on smaller screens
            Layout.preferredHeight: 292 * Theming.spacingMultiplier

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
                    visible: MatusConfig.wallpaperEnabled
                    opacity: MatusConfig.wallpaperEnabled ? 1.0 : 0.0
                    source: "file://" + MatusWallpaperService.resolvedPath()
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theming.motionDurationDefaultEffects
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveDefaultEffects
                        }
                    }
                }
            }

            // Disabled placeholder centered inside the preview card
            ColumnLayout {
                anchors.centerIn: parent
                visible: !MatusConfig.wallpaperEnabled
                opacity: !MatusConfig.wallpaperEnabled ? 1.0 : 0.0
                spacing: Theming.spacingMd

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theming.motionDurationDefaultEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveDefaultEffects
                    }
                }

                // Default "nothing" watermark cluster — M3 empty-state composition
                MaterialWatermark {
                    Layout.alignment: Qt.AlignHCenter
                }

                Text {
                    text: "Wallpaper manager is disabled"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    font.variableAxes: Theming.fontAxesMedium
                    Layout.alignment: Qt.AlignHCenter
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

        // Colour Container — source color index picker for matugen theming
        Rectangle {
            id: colourContainer

            // Matches the ThemeSettings gating — custom generators bypass matugen.
            readonly property bool pickerEnabled: MatusConfig.wallpaperEnabled && !MatusConfig.useCustomGenerator

            Layout.preferredWidth: 250 * Theming.spacingMultiplier
            Layout.maximumWidth: 250 * Theming.spacingMultiplier
            Layout.fillWidth: true // Allows shrinking on smaller screens
            Layout.preferredHeight: 292 * Theming.spacingMultiplier

            radius: 24 * Theming.radiusMultiplier
            color: Theming.surfaceContainerHigh
            clip: true
            opacity: pickerEnabled ? 1.0 : Theming.opacityDisabled

            Component.onCompleted: MatusSourceColorService.ensure()

            // Source color picker — header + index tiles (3-segment circle:
            // source / primaryContainer / surfaceContainer for that index)
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "Source color"
                    color: Theming.surfaceVariantOn
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                    font.variableAxes: Theming.fontAxesDemiBold
                }

                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: MatusSourceColorService.sourceColors.length > 0
                    columns: 2
                    rowSpacing: 8
                    columnSpacing: 8

                    Repeater {
                        model: MatusSourceColorService.sourceColors.length

                        SourceColorTile {
                            required property int index

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            colors: MatusSourceColorService.swatchFor(index)
                            label: String(index)
                            active: MatusSourceColorService.activeIndex === index
                            onClicked: MatusSourceColorService.setIndex(index)
                        }
                    }
                }
            }

            MatusSpinner {
                anchors.centerIn: parent
                running: colourContainer.pickerEnabled && !MatusSourceColorService.colorsSettled && MatusSourceColorService.sourceColors.length === 0
                visible: running
            }

            // Empty state — failed run, disabled manager, or custom generator
            MaterialWatermark {
                anchors.centerIn: parent
                visible: MatusSourceColorService.sourceColors.length === 0 && (MatusSourceColorService.colorsSettled || !colourContainer.pickerEnabled)
            }
        }

        // Right spacer to push content to the center
        Item {
            Layout.fillWidth: true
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
    MatusToggleRow {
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

    MatusToggleRow {
        enabled: MatusConfig.wallpaperEnabled
        active: MatusConfig.wallpaperEnabled
        checked: MatusConfig.wallpaperParallaxEnabled
        first: false
        last: false
        iconName: "panorama"
        title: "Wallpaper parallax"
        subtitle: "Shift the wallpaper on workspace and panel changes"
        onToggled: {
            MatusConfig.wallpaperParallaxEnabled = !MatusConfig.wallpaperParallaxEnabled;
            MatusLogger.log("Set", "Wallpaper parallax: " + MatusConfig.wallpaperParallaxEnabled);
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
