pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Rows
import qs.Components.Shapes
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
            "text": "Tonal spot",
            "colors": ["#A8C8FF", "#0B57D0", "#1D2024"]
        },
        {
            "value": "scheme-content",
            "text": "Content",
            "colors": ["#FFB59A", "#8F4C38", "#221A17"]
        },
        {
            "value": "scheme-expressive",
            "text": "Expressive",
            "colors": ["#FFB1C0", "#8E4957", "#231920"]
        },
        {
            "value": "scheme-fidelity",
            "text": "Fidelity",
            "colors": ["#AFC9FF", "#3A6EA5", "#1A2028"]
        },
        {
            "value": "scheme-fruit-salad",
            "text": "Fruit salad",
            "colors": ["#FFC0AE", "#98402F", "#241A16"]
        },
        {
            "value": "scheme-monochrome",
            "text": "Monochrome",
            "colors": ["#E2E2E5", "#5A5B5E", "#1E2021"]
        },
        {
            "value": "scheme-neutral",
            "text": "Neutral",
            "colors": ["#BCC8DC", "#5B5E67", "#1B2025"]
        },
        {
            "value": "scheme-rainbow",
            "text": "Rainbow",
            "colors": ["#FFB4AB", "#633B48", "#211518"]
        },
        {
            "value": "scheme-vibrant",
            "text": "Vibrant",
            "colors": ["#CFBCFF", "#4F378B", "#201B2E"]
        },
        {
            "value": "scheme-smart",
            "text": "Smart",
            "colors": ["#4285F4", "#174EA6", "#1D2024"]
        }
    ]

    // ColorPaletteGrid model, live dry-run trio once the matugen shcme batch
    readonly property var schemeModel: schemeTypes.map(function (t) {
        var s = MatusMatugenService.schemeSwatchFor(t.value)
        return {
            "text": t.text,
            "value": t.value,
            "colors": s.length === 3 ? s : t.colors
        }
    })

    function typeLabel(value) {
        for (var i = 0; i < schemeTypes.length; i++) {
            if (schemeTypes[i].value === value)
                return schemeTypes[i].text
        }
        return value
    }

    title: "Colors and Theme"
    isSubPage: true

    pinnedHeader: HubPaletteBarcode {
        tone: root.tone
        transparentBg: false
    }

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

    // Theme Mode Selector — expressive visual preview tiles
    MatusConnectedRect {
        tone: root.tone
        implicitWidth: parent.width
        implicitHeight: Math.round(165 * Theming.paddingMultiplier)
        enabled: MatusConfig.wallpaper.enabled && !MatusConfig.wallpaper.useCustomGenerator
        first: false
        last: false

        GridLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            columns: 3
            columnSpacing: Math.round(8 * Theming.spacingMultiplier)

            // --- Dark Mode Tile ---
            GridTile {
                id: darkTile

                Layout.fillWidth: true
                Layout.fillHeight: true
                tone: root.tone
                active: MatusConfig.wallpaper.colorScheme === "dark"
                onClicked: Theming.setThemeMode("dark")

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                    spacing: Math.round(8 * Theming.spacingMultiplier)

                    // Miniature Dark Theme Preview
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Math.round(12 * Theming.radiusMultiplier)
                        color: Theming.darkColors.surface || Theming.surface
                        clip: true

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                            spacing: Math.round(8 * Theming.spacingMultiplier)

                            // Top Row: Theme Icon Container + Action Pill
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Math.round(8 * Theming.spacingMultiplier)

                                Rectangle {
                                    width: Math.round(28 * Theming.paddingMultiplier)
                                    height: width
                                    radius: Math.round(8 * Theming.radiusMultiplier)
                                    color: Theming.darkColors.primary_container || Theming.primaryContainer

                                    MatusIcon {
                                        anchors.centerIn: parent
                                        text: "dark_mode"
                                        font.pixelSize: Math.round(16 * Theming.paddingMultiplier)
                                        color: Theming.darkColors.on_primary_container || Theming.primaryContainerOn
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true
                                }

                                Rectangle {
                                    height: Math.round(22 * Theming.paddingMultiplier)
                                    width: Math.round(48 * Theming.paddingMultiplier)
                                    radius: height / 2
                                    color: Theming.darkColors.primary || Theming.primary

                                    MatusText {
                                        anchors.centerIn: parent
                                        text: "Aa"
                                        size: Theming.fontSizeSmallest
                                        weight: MatusText.Weight.DemiBold
                                        color: Theming.darkColors.on_primary || Theming.primaryOn
                                    }
                                }
                            }

                            // Bottom: M3 Surface Container card with secondary accent bar & tertiary dot
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: Math.round(8 * Theming.radiusMultiplier)
                                color: Theming.darkColors.surface_container_high || Theming.surfaceContainerHigh

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Math.round(10 * Theming.paddingMultiplier)
                                    anchors.rightMargin: Math.round(10 * Theming.paddingMultiplier)
                                    spacing: Math.round(8 * Theming.spacingMultiplier)

                                    Rectangle {
                                        width: Math.round(44 * Theming.paddingMultiplier)
                                        height: Math.round(6 * Theming.paddingMultiplier)
                                        radius: height / 2
                                        color: Theming.darkColors.secondary || Theming.secondary
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                    }

                                    Rectangle {
                                        width: Math.round(8 * Theming.paddingMultiplier)
                                        height: width
                                        radius: width / 2
                                        color: Theming.darkColors.tertiary || Theming.tertiary
                                    }
                                }
                            }
                        }
                    }

                    // Mode Label
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theming.spacingSm

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            MatusText {
                                text: "Dark"
                                color: darkTile.active ? (root.tone ? root.tone.accOn : Theming.secondaryContainerOn) : (root.tone ? root.tone.on : Theming.surfaceOn)
                                size: Theming.fontSizeNormal
                                weight: MatusText.Weight.DemiBold

                                Behavior on color {
                                    MatusColorAnim {
                                        type: MatusAnim.FastEffects
                                    }
                                }
                            }

                            MatusText {
                                text: "Always dark surfaces"
                                color: darkTile.active ? (root.tone ? root.tone.accOn : Theming.secondaryContainerOn) : (root.tone ? root.tone.on : Theming.surfaceVariantOn)
                                size: Theming.fontSizeSmallest
                                weight: MatusText.Weight.Regular
                                opacity: 0.8

                                Behavior on color {
                                    MatusColorAnim {
                                        type: MatusAnim.FastEffects
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // --- Light Mode Tile ---
            GridTile {
                id: lightTile

                Layout.fillWidth: true
                Layout.fillHeight: true
                tone: root.tone
                active: MatusConfig.wallpaper.colorScheme === "light"
                onClicked: Theming.setThemeMode("light")

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                    spacing: Math.round(8 * Theming.spacingMultiplier)

                    // Miniature Light Theme Preview
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Math.round(12 * Theming.radiusMultiplier)
                        color: Theming.lightColors.surface || Theming.inverseSurface
                        clip: true

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                            spacing: Math.round(8 * Theming.spacingMultiplier)

                            // Top Row: Theme Icon Container + Action Pill
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: Math.round(8 * Theming.spacingMultiplier)

                                Rectangle {
                                    width: Math.round(28 * Theming.paddingMultiplier)
                                    height: width
                                    radius: Math.round(8 * Theming.radiusMultiplier)
                                    color: Theming.lightColors.primary_container || Theming.primaryContainer

                                    MatusIcon {
                                        anchors.centerIn: parent
                                        text: "light_mode"
                                        font.pixelSize: Math.round(16 * Theming.paddingMultiplier)
                                        color: Theming.lightColors.on_primary_container || Theming.primaryContainerOn
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true
                                }

                                Rectangle {
                                    height: Math.round(22 * Theming.paddingMultiplier)
                                    width: Math.round(48 * Theming.paddingMultiplier)
                                    radius: height / 2
                                    color: Theming.lightColors.primary || Theming.inversePrimary

                                    MatusText {
                                        anchors.centerIn: parent
                                        text: "Aa"
                                        size: Theming.fontSizeSmallest
                                        weight: MatusText.Weight.DemiBold
                                        color: Theming.lightColors.on_primary || Theming.surface
                                    }
                                }
                            }

                            // Bottom: M3 Surface Container card with secondary accent bar & tertiary dot
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: Math.round(8 * Theming.radiusMultiplier)
                                color: Theming.lightColors.surface_container_high || Theming.surface

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: Math.round(10 * Theming.paddingMultiplier)
                                    anchors.rightMargin: Math.round(10 * Theming.paddingMultiplier)
                                    spacing: Math.round(8 * Theming.spacingMultiplier)

                                    Rectangle {
                                        width: Math.round(44 * Theming.paddingMultiplier)
                                        height: Math.round(6 * Theming.paddingMultiplier)
                                        radius: height / 2
                                        color: Theming.lightColors.secondary || Theming.secondary
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                    }

                                    Rectangle {
                                        width: Math.round(8 * Theming.paddingMultiplier)
                                        height: width
                                        radius: width / 2
                                        color: Theming.lightColors.tertiary || Theming.tertiary
                                    }
                                }
                            }
                        }
                    }

                    // Mode Label
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theming.spacingSm

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            MatusText {
                                text: "Light"
                                color: lightTile.active ? (root.tone ? root.tone.accOn : Theming.secondaryContainerOn) : (root.tone ? root.tone.on : Theming.surfaceOn)
                                size: Theming.fontSizeNormal
                                weight: MatusText.Weight.DemiBold

                                Behavior on color {
                                    MatusColorAnim {
                                        type: MatusAnim.FastEffects
                                    }
                                }
                            }

                            MatusText {
                                text: "Always light surfaces"
                                color: lightTile.active ? (root.tone ? root.tone.accOn : Theming.secondaryContainerOn) : (root.tone ? root.tone.on : Theming.surfaceVariantOn)
                                size: Theming.fontSizeSmallest
                                weight: MatusText.Weight.Regular
                                opacity: 0.8

                                Behavior on color {
                                    MatusColorAnim {
                                        type: MatusAnim.FastEffects
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // --- Smart Mode Tile ---
            GridTile {
                id: smartTile

                Layout.fillWidth: true
                Layout.fillHeight: true
                tone: root.tone
                active: MatusConfig.wallpaper.colorScheme === "smart"
                onClicked: Theming.setThemeMode("smart")

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                    spacing: Math.round(8 * Theming.spacingMultiplier)

                    // Miniature Split Dark/Light Theme Preview
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Math.round(12 * Theming.radiusMultiplier)
                        color: Theming.darkColors.surface || Theming.surface
                        clip: true

                        RowLayout {
                            anchors.fill: parent
                            spacing: 0

                            // Left half: Dark Preview
                            Item {
                                Layout.fillWidth: true
                                Layout.fillHeight: true

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                                    spacing: Math.round(8 * Theming.spacingMultiplier)

                                    RowLayout {
                                        Layout.fillWidth: true

                                        Rectangle {
                                            width: Math.round(28 * Theming.paddingMultiplier)
                                            height: width
                                            radius: Math.round(8 * Theming.radiusMultiplier)
                                            color: Theming.darkColors.primary_container || Theming.primaryContainer

                                            MatusIcon {
                                                anchors.centerIn: parent
                                                text: "dark_mode"
                                                font.pixelSize: Math.round(16 * Theming.paddingMultiplier)
                                                color: Theming.darkColors.on_primary_container || Theming.primaryContainerOn
                                            }
                                        }

                                        Item {
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        radius: Math.round(8 * Theming.radiusMultiplier)
                                        color: Theming.darkColors.surface_container_high || Theming.surfaceContainerHigh

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: Math.round(8 * Theming.paddingMultiplier)
                                            anchors.rightMargin: Math.round(8 * Theming.paddingMultiplier)

                                            Rectangle {
                                                width: Math.round(28 * Theming.paddingMultiplier)
                                                height: Math.round(6 * Theming.paddingMultiplier)
                                                radius: height / 2
                                                color: Theming.darkColors.primary || Theming.primary
                                            }

                                            Item {
                                                Layout.fillWidth: true
                                            }
                                        }
                                    }
                                }
                            }

                            // Center hairline divider with floating "auto_mode" pill / badge
                            Rectangle {
                                Layout.fillHeight: true
                                width: 1
                                color: Theming.withAlpha(Theming.outlineVariant, 0.3)
                                z: 2

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: Math.round(24 * Theming.paddingMultiplier)
                                    height: width
                                    radius: width / 2
                                    color: root.tone ? root.tone.acc : Theming.primary

                                    MatusIcon {
                                        anchors.centerIn: parent
                                        text: "auto_mode"
                                        font.pixelSize: Math.round(13 * Theming.paddingMultiplier)
                                        color: root.tone ? root.tone.accOn : Theming.primaryOn
                                    }
                                }
                            }

                            // Right half: Light Preview
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                color: Theming.lightColors.surface || Theming.inverseSurface

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: Math.round(10 * Theming.paddingMultiplier)
                                    spacing: Math.round(8 * Theming.spacingMultiplier)

                                    RowLayout {
                                        Layout.fillWidth: true

                                        Item {
                                            Layout.fillWidth: true
                                        }

                                        Rectangle {
                                            width: Math.round(28 * Theming.paddingMultiplier)
                                            height: width
                                            radius: Math.round(8 * Theming.radiusMultiplier)
                                            color: Theming.lightColors.primary_container || Theming.primaryContainer

                                            MatusIcon {
                                                anchors.centerIn: parent
                                                text: "light_mode"
                                                font.pixelSize: Math.round(16 * Theming.paddingMultiplier)
                                                color: Theming.lightColors.on_primary_container || Theming.primaryContainerOn
                                            }
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        radius: Math.round(8 * Theming.radiusMultiplier)
                                        color: Theming.lightColors.surface_container_high || Theming.surface

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: Math.round(8 * Theming.paddingMultiplier)
                                            anchors.rightMargin: Math.round(8 * Theming.paddingMultiplier)

                                            Item {
                                                Layout.fillWidth: true
                                            }

                                            Rectangle {
                                                width: Math.round(28 * Theming.paddingMultiplier)
                                                height: Math.round(6 * Theming.paddingMultiplier)
                                                radius: height / 2
                                                color: Theming.lightColors.primary || Theming.inversePrimary
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Mode Label
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theming.spacingSm

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            MatusText {
                                text: "Smart"
                                color: smartTile.active ? (root.tone ? root.tone.accOn : Theming.secondaryContainerOn) : (root.tone ? root.tone.on : Theming.surfaceOn)
                                size: Theming.fontSizeNormal
                                weight: MatusText.Weight.DemiBold

                                Behavior on color {
                                    MatusColorAnim {
                                        type: MatusAnim.FastEffects
                                    }
                                }
                            }

                            MatusText {
                                text: "Auto based of wallpaper lightness"
                                color: smartTile.active ? (root.tone ? root.tone.accOn : Theming.secondaryContainerOn) : (root.tone ? root.tone.on : Theming.surfaceVariantOn)
                                size: Theming.fontSizeSmallest
                                weight: MatusText.Weight.Regular
                                opacity: 0.8

                                Behavior on color {
                                    MatusColorAnim {
                                        type: MatusAnim.FastEffects
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Source Color Selector
    MatusConnectedRow {
        tone: root.tone
        enabled: MatusConfig.wallpaper.enabled && !MatusConfig.wallpaper.useCustomGenerator
        active: MatusConfig.wallpaper.enabled && !MatusConfig.wallpaper.useCustomGenerator
        first: false
        last: false
        interactive: false
        iconName: "colorize"
        title: "Source color"
        subtitle: "Color " + (MatusMatugenService.sourceIndex + 1)
    }

    MatusConnectedRect {
        tone: root.tone
        implicitWidth: parent.width
        implicitHeight: Math.round(122 * Theming.paddingMultiplier)
        enabled: MatusConfig.wallpaper.enabled && !MatusConfig.wallpaper.useCustomGenerator
        first: false
        last: false

        Component.onCompleted: MatusMatugenService.ensureSourceColors()

        RowLayout {
            anchors.fill: parent
            anchors.margins: Math.round(12 * Theming.paddingMultiplier)
            spacing: Math.round(8 * Theming.spacingMultiplier)

            Repeater {
                model: MatusMatugenService.sourceColors.length

                GridTile {
                    id: srcTile

                    required property int index

                    readonly property var swatch: {
                        var _dep = Theming.currentTheme + MatusConfig.wallpaper.matugenType + JSON.stringify(MatusMatugenService.sourceTrios)
                        return MatusMatugenService.sourceSwatchFor(index)
                    }

                    tone: root.tone
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    active: MatusMatugenService.sourceIndex === index
                    clickEnabled: swatch.length > 0
                    onClicked: {
                        MatusMatugenService.setSourceIndex(index)
                        MatusLogger.log("Set", "Source color: " + index)
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: Math.round(4 * Theming.spacingMultiplier)

                        MatusColorSwatch {
                            anchors.horizontalCenter: parent.horizontalCenter
                            colors: srcTile.swatch
                        }

                        MatusText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: "Color " + (srcTile.index + 1)
                            color: srcTile.active ? (root.tone ? root.tone.accOn : Theming.secondaryContainerOn) : (root.tone ? root.tone.on : Theming.surfaceOn)
                            size: Theming.fontSizeSmallest
                            weight: MatusText.Weight.Medium

                            Behavior on color {
                                MatusColorAnim {
                                    type: MatusAnim.FastEffects
                                }
                            }
                        }

                        MatusText {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: (MatusMatugenService.sourceColors[srcTile.index] || "").toUpperCase()
                            color: srcTile.active ? (root.tone ? root.tone.accOn : Theming.secondaryContainerOn) : (root.tone ? root.tone.on : Theming.surfaceVariantOn)
                            size: Math.round(10 * Theming.fontMultiplier)
                            weight: MatusText.Weight.Regular
                            opacity: 0.75

                            Behavior on color {
                                MatusColorAnim {
                                    type: MatusAnim.FastEffects
                                }
                            }
                        }
                    }
                }
            }
        }

        MatusSpinner {
            anchors.centerIn: parent
            running: !MatusMatugenService.sourceColorsSettled && MatusMatugenService.sourceColors.length === 0
            visible: running
        }

        MaterialWatermark {
            anchors.centerIn: parent
            visible: MatusMatugenService.sourceColors.length === 0 && (MatusMatugenService.sourceColorsSettled || !MatusConfig.wallpaper.enabled || MatusConfig.wallpaper.useCustomGenerator)
        }
    }

    // Scheme Type Preview
    ColorPaletteGrid {
        tone: root.tone
        enabled: MatusConfig.wallpaper.enabled && !MatusConfig.wallpaper.useCustomGenerator
        iconName: "invert_colors"
        title: "Scheme type"
        subtitle: root.typeLabel(MatusConfig.wallpaper.matugenType)
        columns: 5
        model: root.schemeModel
        currentKey: MatusConfig.wallpaper.matugenType
        onPicked: function (value) {
            MatusConfig.wallpaper.matugenType = value
            MatusLogger.log("Set", "Scheme type: " + value)
            Theming.recolorRequested()
        }

        Component.onCompleted: MatusMatugenService.ensureSchemePreviews()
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
            MatusConfig.wallpaper.useCustomGenerator = !MatusConfig.wallpaper.useCustomGenerator
            MatusLogger.log("Set", "Use custom generator: " + MatusConfig.wallpaper.useCustomGenerator)
            Theming.recolorRequested()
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
            MatusConfig.wallpaper.generator = text
            MatusLogger.log("Set", "Custom color generator: " + text)
            Theming.recolorRequested()
        }
        onResetClicked: {
            MatusConfig.wallpaper.generator = ""
            MatusLogger.log("Set", "Color generator reverted to default (matugen)")
        }
    }
}
