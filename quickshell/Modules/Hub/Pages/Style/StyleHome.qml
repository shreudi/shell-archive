pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Shapes
import qs.Components.Sliders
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
            color: Theming.withAlpha(Theming.surface, MatusConfig.appearance.layerTransparency)
            clip: true

            Item {
                id: previewFrame

                anchors.fill: parent
                anchors.margins: 12 * Theming.paddingMultiplier

                Rectangle {
                    id: previewMask

                    anchors.fill: parent
                    radius: Theming.radiusLg
                    visible: false
                    layer.enabled: previewContainer.visible && MatusConfig.wallpaper.enabled
                }

                Item {
                    anchors.fill: parent
                    layer.enabled: previewContainer.visible && MatusConfig.wallpaper.enabled
                    layer.effect: MultiEffect {
                        maskEnabled: true
                        maskSource: previewMask
                        maskThresholdMin: 0.5
                        maskSpreadAtMin: 1.0
                    }

                    Image {
                        anchors.fill: parent
                        visible: MatusConfig.wallpaper.enabled
                        opacity: MatusConfig.wallpaper.enabled ? 1.0 : 0.0
                        source: "file://" + MatusWallpaperService.resolvedPath()
                        sourceSize: Qt.size(1040, 584)
                        cache: false
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        scale: previewHover.hovered && visible ? 1.04 : 1.0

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
                }

                // Disabled placeholder centered inside the preview card
                ColumnLayout {
                    anchors.centerIn: parent
                    visible: !MatusConfig.wallpaper.enabled
                    opacity: !MatusConfig.wallpaper.enabled ? 1.0 : 0.0
                    spacing: Theming.spacingMd

                    Behavior on opacity {
                        MatusAnim {
                            type: MatusAnim.DefaultEffects
                        }
                    }

                    // Default "nothing" watermark cluster — M3 empty-state composition
                    MaterialWatermark {
                        Layout.alignment: Qt.AlignHCenter
                    }

                    MatusText {
                        text: "Wallpaper manager is disabled"
                        color: Theming.surfaceVariantOn
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.Medium
                        Layout.alignment: Qt.AlignHCenter
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    color: "black"
                    opacity: (previewHover.hovered && MatusConfig.wallpaper.enabled) ? 0.35 : 0.0
                    radius: previewMask.radius

                    Behavior on opacity {
                        MatusAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }

                MatusButton {
                    id: changeWpFAB

                    anchors.centerIn: parent
                    text: "Change wallpaper"
                    iconName: "wallpaper"
                    active: true
                    enabled: MatusConfig.wallpaper.enabled && !MatusGamemodeService.isLocked("wallpaper")
                    opacity: (previewHover.hovered && enabled) ? 1.0 : 0.0
                    visible: opacity > 0.01
                    // Pop-in settle paired with the fade (PopAnim-style fade + scale)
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
            }

            // Card-level hover tracking
            HoverHandler {
                id: previewHover
            }
        }

        // Colour Container — source color index picker for matugen theming
        Rectangle {
            id: colourContainer

            // Matches the ThemeSettings gating — custom generators bypass matugen.
            readonly property bool pickerEnabled: MatusConfig.wallpaper.enabled && !MatusConfig.wallpaper.useCustomGenerator

            Layout.preferredWidth: 250 * Theming.spacingMultiplier
            Layout.maximumWidth: 250 * Theming.spacingMultiplier
            Layout.fillWidth: true // Allows shrinking on smaller screens
            Layout.preferredHeight: 292 * Theming.spacingMultiplier

            radius: 24 * Theming.radiusMultiplier
            color: Theming.withAlpha(Theming.surface, MatusConfig.appearance.layerTransparency)
            clip: true
            opacity: pickerEnabled ? 1.0 : Theming.opacityDisabled

            Component.onCompleted: MatusMatugenService.ensureSourceColors()

            // Source color picker
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12 * Theming.paddingMultiplier
                spacing: 8 * Theming.spacingMultiplier

                Row {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Theming.spacingSm

                    MatusIcon {
                        text: "palette"
                        color: Theming.surfaceVariantOn
                        font.pixelSize: Theming.fontSizeNormal
                    }

                    MatusText {
                        text: "Source Color"
                        color: Theming.surfaceVariantOn
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.DemiBold
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: MatusMatugenService.sourceColors.length > 0
                    columns: 2
                    rowSpacing: 8 * Theming.spacingMultiplier
                    columnSpacing: 8 * Theming.spacingMultiplier

                    Repeater {
                        model: MatusMatugenService.sourceColors.length

                        GridTile {
                            id: srcTile

                            required property int index

                            readonly property var swatch: MatusMatugenService.sourceSwatchFor(index)

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            active: MatusMatugenService.sourceIndex === index
                            // No swatch yet (loading/failed run) → not clickable.
                            clickEnabled: swatch.length > 0
                            onClicked: MatusMatugenService.setSourceIndex(index)

                            MatusColorSwatch {
                                anchors.centerIn: parent
                                colors: srcTile.swatch
                            }
                        }
                    }
                }
            }

            MatusSpinner {
                anchors.centerIn: parent
                running: colourContainer.pickerEnabled && !MatusMatugenService.sourceColorsSettled && MatusMatugenService.sourceColors.length === 0
                visible: running
            }

            // Empty state
            MaterialWatermark {
                anchors.centerIn: parent
                visible: MatusMatugenService.sourceColors.length === 0 && (MatusMatugenService.sourceColorsSettled || !colourContainer.pickerEnabled)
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
        subtitle: !enabled ? "Unavailable while Game Mode disables wallpaper" : "Manage wallpapers from Matushell"
        enabled: !MatusGamemodeService.isLocked("wallpaper")
        active: MatusConfig.wallpaper.enabled
        checked: MatusConfig.wallpaper.enabled
        onToggled: {
            MatusConfig.wallpaper.enabled = !MatusConfig.wallpaper.enabled;
            MatusLogger.log("Set", "Wallpaper manager: " + MatusConfig.wallpaper.enabled);
        }
    }

    MatusToggleRow {
        enabled: MatusConfig.wallpaper.enabled
        active: MatusConfig.wallpaper.enabled
        checked: MatusConfig.wallpaper.parallaxEnabled
        first: false
        last: false
        iconName: "transition_slide"
        title: "Wallpaper parallax"
        subtitle: "Shift the wallpaper on workspace and panel changes"
        onToggled: {
            MatusConfig.wallpaper.parallaxEnabled = !MatusConfig.wallpaper.parallaxEnabled;
            MatusLogger.log("Set", "Wallpaper parallax: " + MatusConfig.wallpaper.parallaxEnabled);
        }
    }

    MatusToggleRow {
        enabled: MatusConfig.wallpaper.enabled
        active: MatusConfig.wallpaper.enabled
        checked: MatusConfig.wallpaper.parallaxPanel
        first: false
        last: false
        iconName: "web_asset"
        title: "Panel parallax"
        subtitle: "Shift the wallpaper toward open panels and the expanded island"
        onToggled: {
            MatusConfig.wallpaper.parallaxPanel = !MatusConfig.wallpaper.parallaxPanel;
            MatusLogger.log("Set", "Wallpaper panel parallax: " + MatusConfig.wallpaper.parallaxPanel);
        }
    }

    MatusToggleRow {
        enabled: MatusConfig.wallpaper.enabled
        visible: MatusConfig.wallpaper.parallaxEnabled
        active: MatusConfig.wallpaper.enabled
        checked: MatusConfig.wallpaper.launcherZoom
        first: false
        last: false
        iconName: "zoom_in_map"
        title: "Launcher zoom"
        subtitle: "Zoom the wallpaper further in when the launcher opens"
        onToggled: {
            MatusConfig.wallpaper.launcherZoom = !MatusConfig.wallpaper.launcherZoom;
            MatusLogger.log("Set", "Wallpaper launcher zoom: " + MatusConfig.wallpaper.launcherZoom);
        }
    }

    MatusSliderRow {
        enabled: MatusConfig.wallpaper.enabled
        visible: MatusConfig.wallpaper.parallaxEnabled && MatusConfig.wallpaper.launcherZoom
        first: false
        last: false
        connected: true
        width: parent.width
        iconName: "zoom_in_map"
        title: "Launcher zoom amount"
        subtitle: "How far the wallpaper zooms in for the launcher"
        sliderVariant: MatusSlider.Variant.XXS
        value: Math.round((MatusConfig.wallpaper.launcherZoomAmount - 1.0) * 100)
        minValue: 1
        maxValue: 10
        unit: "%"
        defaultValue: 5

        onSliderValueChanged: newValue => {
            let calculatedZoom = 1.0 + (newValue / 100.0);
            if (Math.abs(MatusConfig.wallpaper.launcherZoomAmount - calculatedZoom) > 0.001) {
                MatusConfig.wallpaper.launcherZoomAmount = calculatedZoom;
                MatusLogger.log("Set", "Wallpaper launcher zoom amount: " + newValue + "%");
            }
        }

        onResetClicked: () => {
            MatusConfig.wallpaper.launcherZoomAmount = 1.05;
            MatusLogger.log("Set", "Wallpaper launcher zoom amount reset to 5%");
        }
    }

    MatusSliderRow {
        enabled: MatusConfig.wallpaper.enabled
        visible: MatusConfig.wallpaper.parallaxEnabled
        first: false
        last: false
        connected: true
        width: parent.width
        iconName: "zoom_in"
        title: "Parallax zoom"
        subtitle: "Overall wallpaper overscan and zoom depth"
        sliderVariant: MatusSlider.Variant.XXS
        value: Math.round((MatusConfig.wallpaper.parallaxZoom - 1.0) * 100)
        minValue: 0
        maxValue: 10
        unit: "%"
        defaultValue: 7

        onSliderValueChanged: newValue => {
            let calculatedZoom = 1.0 + (newValue / 100.0);
            if (Math.abs(MatusConfig.wallpaper.parallaxZoom - calculatedZoom) > 0.001) {
                MatusConfig.wallpaper.parallaxZoom = calculatedZoom;
                MatusLogger.log("Set", "Wallpaper parallax zoom: " + newValue + "%");
            }
        }

        onResetClicked: () => {
            MatusConfig.wallpaper.parallaxZoom = 1.07;
            MatusLogger.log("Set", "Wallpaper parallax zoom reset to 7%");
        }
    }

    MatusConnectedRow {
        enabled: MatusConfig.wallpaper.enabled
        active: MatusConfig.wallpaper.enabled
        first: false
        last: false
        interactive: false
        iconName: "animation"
        title: "Transition"
        subtitle: {
            switch (MatusConfig.wallpaper.transition) {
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
                currentIndex: ["random", "fade", "zoomIn", "zoomOut"].indexOf(MatusConfig.wallpaper.transition)
                onSelected: function (index) {
                    MatusConfig.wallpaper.transition = model[index].value;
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
