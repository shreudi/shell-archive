pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Rows
import qs.Components.Visual
import qs.Modules.Hub.Components

// Note this is temporarily disabled if wallpaper is disabled, but later in future will be enabled regardless of state
// When support for custom color scheme is added (Non Dynamic - Wallpaper independent) this will be enabled regardless of wallpaper state.
HubPageBase {
    id: root

    // Scheme values, labels, and hardcoded fallback swatch triples (primary /
    // primaryContainer / surfaceContainer) shown until MatusMatugenService
    // delivers the live matugen dry-run colors for the current wallpaper.
    readonly property var schemeTypes: [
        {
            "value": "scheme-tonal-spot",
            "label": "Tonal spot",
            "colors": ["#A8C8FF", "#0B57D0", "#1D2024"]
        },
        {
            "value": "scheme-content",
            "label": "Content",
            "colors": ["#FFB59A", "#8F4C38", "#221A17"]
        },
        {
            "value": "scheme-expressive",
            "label": "Expressive",
            "colors": ["#FFB1C0", "#8E4957", "#231920"]
        },
        {
            "value": "scheme-fidelity",
            "label": "Fidelity",
            "colors": ["#AFC9FF", "#3A6EA5", "#1A2028"]
        },
        {
            "value": "scheme-fruit-salad",
            "label": "Fruit salad",
            "colors": ["#FFC0AE", "#98402F", "#241A16"]
        },
        {
            "value": "scheme-monochrome",
            "label": "Monochrome",
            "colors": ["#E2E2E5", "#5A5B5E", "#1E2021"]
        },
        {
            "value": "scheme-neutral",
            "label": "Neutral",
            "colors": ["#BCC8DC", "#5B5E67", "#1B2025"]
        },
        {
            "value": "scheme-rainbow",
            "label": "Rainbow",
            "colors": ["#FFB4AB", "#633B48", "#211518"]
        },
        {
            "value": "scheme-vibrant",
            "label": "Vibrant",
            "colors": ["#CFBCFF", "#4F378B", "#201B2E"]
        },
        {
            "value": "scheme-smart",
            "label": "Smart",
            "colors": ["#4285F4", "#174EA6", "#1D2024"]
        }
    ]

    function typeLabel(value) {
        for (var i = 0; i < schemeTypes.length; i++) {
            if (schemeTypes[i].value === value)
                return schemeTypes[i].label;
        }
        return value;
    }

    title: "Theming Settings"
    isSubPage: true

    MatusConnectedRow {
        enabled: MatusConfig.wallpaper.enabled && !MatusConfig.wallpaper.useCustomGenerator
        active: MatusConfig.wallpaper.enabled && !MatusConfig.wallpaper.useCustomGenerator
        first: true
        last: false
        interactive: false
        iconName: "palette"
        title: "Theme mode"
        subtitle: MatusConfig.wallpaper.colorScheme === "smart" ? "Smart · " + (Theming.currentTheme === "dark" ? "Dark" : "Light") : MatusConfig.wallpaper.colorScheme === "light" ? "Light" : "Dark"
    }

    // Theme Mode Selector — clickable mode preview tiles
    MatusConnectedRect {
        implicitWidth: parent.width
        implicitHeight: Math.round(150 * Theming.paddingMultiplier)
        enabled: MatusConfig.wallpaper.enabled && !MatusConfig.wallpaper.useCustomGenerator
        first: false
        last: false

        GridLayout {
            anchors.fill: parent
            anchors.margins: 12 * Theming.paddingMultiplier
            columns: 3
            columnSpacing: 8 * Theming.spacingMultiplier

            GridTile {
                id: darkTile

                Layout.fillWidth: true
                Layout.fillHeight: true
                active: MatusConfig.wallpaper.colorScheme === "dark"
                onClicked: Theming.setThemeMode("dark")

                // State icon + label — filled glyph on the primary tile when active
                Row {
                    anchors.centerIn: parent
                    spacing: Theming.spacingSm

                    MatusIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "dark_mode"
                        fill: darkTile.active ? 1 : 0
                        renderType: Text.QtRendering
                        color: darkTile.active ? Theming.secondaryContainerOn : Theming.surfaceOn
                        font.pixelSize: Theming.iconSizeXXl

                        Behavior on color {
                            ColorAnimation {
                                duration: Theming.plainDurationShort3
                            }
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Dark"
                        color: darkTile.active ? Theming.secondaryContainerOn : Theming.surfaceOn
                        renderType: Text.QtRendering
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeHuge
                        font.variableAxes: Theming.fontAxesDemiBold

                        Behavior on color {
                            ColorAnimation {
                                duration: Theming.plainDurationShort3
                            }
                        }
                    }
                }
            }

            GridTile {
                id: lightTile

                Layout.fillWidth: true
                Layout.fillHeight: true
                active: MatusConfig.wallpaper.colorScheme === "light"
                onClicked: Theming.setThemeMode("light")

                Row {
                    anchors.centerIn: parent
                    spacing: Theming.spacingSm

                    MatusIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "light_mode"
                        fill: lightTile.active ? 1 : 0
                        renderType: Text.QtRendering
                        color: lightTile.active ? Theming.secondaryContainerOn : Theming.surfaceOn
                        font.pixelSize: Theming.iconSizeXXl

                        Behavior on color {
                            ColorAnimation {
                                duration: Theming.plainDurationShort3
                            }
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Light"
                        color: lightTile.active ? Theming.secondaryContainerOn : Theming.surfaceOn
                        renderType: Text.QtRendering
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeHuge
                        font.variableAxes: Theming.fontAxesDemiBold

                        Behavior on color {
                            ColorAnimation {
                                duration: Theming.plainDurationShort3
                            }
                        }
                    }
                }
            }

            GridTile {
                id: smartTile

                Layout.fillWidth: true
                Layout.fillHeight: true
                active: MatusConfig.wallpaper.colorScheme === "smart"
                onClicked: Theming.setThemeMode("smart")

                Row {
                    anchors.centerIn: parent
                    spacing: Theming.spacingSm

                    MatusIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "brightness_medium"
                        fill: smartTile.active ? 1 : 0
                        renderType: Text.QtRendering
                        color: smartTile.active ? Theming.secondaryContainerOn : Theming.surfaceOn
                        font.pixelSize: Theming.iconSizeXXl

                        Behavior on color {
                            ColorAnimation {
                                duration: Theming.plainDurationShort3
                            }
                        }
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Smart"
                        color: smartTile.active ? Theming.secondaryContainerOn : Theming.surfaceOn
                        renderType: Text.QtRendering
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeHuge
                        font.variableAxes: Theming.fontAxesDemiBold

                        Behavior on color {
                            ColorAnimation {
                                duration: Theming.plainDurationShort3
                            }
                        }
                    }
                }
            }
        }
    }

    MatusConnectedRow {
        enabled: MatusConfig.wallpaper.enabled && !MatusConfig.wallpaper.useCustomGenerator
        active: MatusConfig.wallpaper.enabled && !MatusConfig.wallpaper.useCustomGenerator
        first: false
        last: false
        interactive: false
        iconName: "invert_colors"
        title: "Scheme type"
        subtitle: root.typeLabel(MatusConfig.wallpaper.matugenType)
    }

    // Scheme Type Preview
    MatusConnectedRect {
        implicitWidth: parent.width
        implicitHeight: Math.round(250 * Theming.paddingMultiplier)
        enabled: MatusConfig.wallpaper.enabled && !MatusConfig.wallpaper.useCustomGenerator
        first: false
        last: false

        Component.onCompleted: MatusMatugenService.ensureSchemePreviews()

        GridLayout {
            anchors.fill: parent
            anchors.margins: 12 * Theming.paddingMultiplier
            columns: 5
            rowSpacing: 8 * Theming.spacingMultiplier
            columnSpacing: 8 * Theming.spacingMultiplier

            Repeater {
                model: root.schemeTypes

                GridTile {
                    id: typeTile

                    required property var modelData

                    // Live dry-run trio once ready, hardcoded fallback until then.
                    readonly property var swatch: {
                        var s = MatusMatugenService.schemeSwatchFor(modelData.value);
                        return s.length === 3 ? s : modelData.colors;
                    }

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    active: MatusConfig.wallpaper.matugenType === modelData.value
                    onClicked: {
                        MatusConfig.wallpaper.matugenType = modelData.value;
                        MatusLogger.log("Set", "Scheme type: " + modelData.value);
                        Theming.recolorRequested();
                    }

                    // Swatch circle + label
                    Column {
                        anchors.centerIn: parent
                        spacing: Theming.spacingSm

                        ColorSwatch {
                            anchors.horizontalCenter: parent.horizontalCenter
                            colors: typeTile.swatch
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: typeTile.modelData.label
                            color: typeTile.active ? Theming.secondaryContainerOn : Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmaller
                            font.variableAxes: Theming.fontAxesMedium

                            Behavior on color {
                                ColorAnimation {
                                    duration: Theming.plainDurationShort3
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    MatusToggleRow {
        enabled: MatusConfig.wallpaper.enabled
        first: false
        last: false
        iconName: "settings"
        title: "Use custom generator"
        subtitle: "Use a custom command instead of matugen"
        active: MatusConfig.wallpaper.useCustomGenerator
        checked: MatusConfig.wallpaper.useCustomGenerator
        onToggled: {
            MatusConfig.wallpaper.useCustomGenerator = !MatusConfig.wallpaper.useCustomGenerator;
            MatusLogger.log("Set", "Use custom generator: " + MatusConfig.wallpaper.useCustomGenerator);
            Theming.recolorRequested();
        }
    }

    MatusTextInputRow {
        enabled: MatusConfig.wallpaper.enabled && MatusConfig.wallpaper.useCustomGenerator
        first: false
        last: true
        title: "Color generator"
        subtitle: "Placeholders: $wallpaper, $mode, $output"
        iconName: "terminal"
        active: MatusConfig.wallpaper.useCustomGenerator
        inputText: MatusConfig.wallpaper.generator
        inputWidth: 240
        isModified: MatusConfig.wallpaper.generator.length > 0
        onTextSubmitted: function (text) {
            MatusConfig.wallpaper.generator = text;
            MatusLogger.log("Set", "Custom color generator: " + text);
            Theming.recolorRequested();
        }
        onResetClicked: {
            MatusConfig.wallpaper.generator = "";
            MatusLogger.log("Set", "Color generator reverted to default (matugen)");
        }
    }
}
