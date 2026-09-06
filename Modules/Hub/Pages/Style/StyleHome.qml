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
                    scale: previewHover.hovered && visible ? 1.04 : 1.0

                    Behavior on scale {
                        NumberAnimation {
                            duration: Theming.motionDurationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastSpatial
                        }
                    }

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
                opacity: (previewHover.hovered && MatusConfig.wallpaperEnabled) ? 0.35 : 0.0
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
                opacity: (previewHover.hovered && enabled) ? 1.0 : 0.0
                visible: opacity > 0.01
                // Pop-in settle paired with the fade (PopAnim-style fade + scale)
                scale: visible ? 1.0 : 0.9
                onClicked: root.hubState.openSubPage(1)

                Behavior on opacity {
                    NumberAnimation {
                        duration: Theming.motionDurationFastEffects
                    }
                }

                Behavior on scale {
                    NumberAnimation {
                        duration: Theming.motionDurationFastSpatial
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theming.motionCurveFastSpatial
                    }
                }
            }

            // Card-level hover tracking — HoverHandler (not a MouseArea) so it
            // never steals presses from the FAB (ripple/radius morph) on top.
            HoverHandler {
                id: previewHover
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
            color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)
            clip: true
            opacity: pickerEnabled ? 1.0 : Theming.opacityDisabled

            Component.onCompleted: MatusSourceColorService.ensure()

            // Source color picker — header + index tiles (3-segment circle:
            // source / primaryContainer / surfaceContainer for that index)
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8

                Row {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: Theming.spacingSm

                    Text {
                        text: "palette"
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamilyIcon
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesDemiBold
                    }

                    Text {
                        text: "Source Color"
                        color: Theming.surfaceVariantOn
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeNormal
                        font.variableAxes: Theming.fontAxesDemiBold
                    }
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
        iconName: "transition_slide"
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

    // Source-color index tile — same chrome as ThemeSettings' inline tiles
    // (press radius morph, hover lift, state scrim, ripple) around the shared
    // ColorSwatch circle. Empty colors (loading/failed run) disable the tile.
    component SourceColorTile: Rectangle {
        id: tile

        // --- Public API ---
        property var colors: []
        property bool active: false

        // --- Local State ---
        readonly property real pressedRadius: Math.round(8 * Theming.radiusMultiplier)
        readonly property real stateOpacity: !enabled ? 0 : ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0

        signal clicked

        radius: ma.containsPress ? tile.pressedRadius : Theming.radiusLg
        color: tile.active ? Theming.primary : Theming.secondaryContainer
        scale: enabled && ma.containsMouse ? 1.02 : 1.0
        z: enabled && ma.containsMouse ? 1 : 0

        // Hover/press state scrim over the tile color
        Rectangle {
            anchors.fill: parent
            radius: tile.radius
            color: Theming.withAlpha(tile.active ? Theming.primaryOn : Theming.primary, tile.stateOpacity)

            Behavior on color {
                ColorAnimation {
                    duration: Theming.plainDurationShort3
                }
            }
        }

        MatusRipple {
            id: ripple

            anchors.fill: parent
            cornerRadius: tile.radius
            rippleColor: tile.active ? Theming.primaryOn : Theming.primary
        }

        ColorSwatch {
            anchors.centerIn: parent
            colors: tile.colors
        }

        MouseArea {
            id: ma

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            // No swatch yet (loading/failed run) → not clickable.
            enabled: tile.colors.length > 0
            onPressed: function (mouse) {
                ripple.triggerRipple(mouse.x, mouse.y);
            }
            onClicked: tile.clicked()
        }

        Behavior on radius {
            NumberAnimation {
                duration: Theming.motionDurationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
            }
        }

        Behavior on color {
            ColorAnimation {
                duration: Theming.plainDurationShort3
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: Theming.motionDurationFastEffects
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastEffects
            }
        }
    }
}
