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
    // primaryContainer / surfaceContainer) shown until MatusSchemePreviewService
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
        enabled: MatusConfig.wallpaperEnabled && !MatusConfig.useCustomGenerator
        active: MatusConfig.wallpaperEnabled && !MatusConfig.useCustomGenerator
        first: true
        last: false
        interactive: false
        iconName: "palette"
        title: "Theme mode"
        subtitle: MatusConfig.colorScheme === "smart" ? "Smart · " + (Theming.currentTheme === "dark" ? "Dark" : "Light") : MatusConfig.colorScheme === "light" ? "Light" : "Dark"
    }

    // Theme Mode Selector — clickable mode preview tiles
    MatusConnectedRect {
        implicitWidth: parent.width
        implicitHeight: 150
        enabled: MatusConfig.wallpaperEnabled && !MatusConfig.useCustomGenerator
        first: false
        last: false

        GridLayout {
            anchors.fill: parent
            anchors.margins: 12
            columns: 3
            columnSpacing: 8

            ThemeModeTile {
                Layout.fillWidth: true
                Layout.fillHeight: true
                label: "Dark"
                iconName: "dark_mode"
                active: MatusConfig.colorScheme === "dark"
                onClicked: Theming.setThemeMode("dark")
            }

            ThemeModeTile {
                Layout.fillWidth: true
                Layout.fillHeight: true
                label: "Light"
                iconName: "light_mode"
                active: MatusConfig.colorScheme === "light"
                onClicked: Theming.setThemeMode("light")
            }

            ThemeModeTile {
                Layout.fillWidth: true
                Layout.fillHeight: true
                label: "Smart"
                iconName: "brightness_auto"
                active: MatusConfig.colorScheme === "smart"
                onClicked: Theming.setThemeMode("smart")
            }
        }
    }

    MatusConnectedRow {
        enabled: MatusConfig.wallpaperEnabled && !MatusConfig.useCustomGenerator
        active: MatusConfig.wallpaperEnabled && !MatusConfig.useCustomGenerator
        first: false
        last: false
        interactive: false
        iconName: "invert_colors"
        title: "Scheme type"
        subtitle: root.typeLabel(MatusConfig.matugenType)
    }

    // Scheme Type Preview — live matugen swatches via MatusSchemePreviewService,
    // hardcoded fallbacks while loading/missing
    MatusConnectedRect {
        implicitWidth: parent.width
        implicitHeight: 250
        enabled: MatusConfig.wallpaperEnabled && !MatusConfig.useCustomGenerator
        first: false
        last: false

        Component.onCompleted: MatusSchemePreviewService.ensure()

        GridLayout {
            anchors.fill: parent
            anchors.margins: 12
            columns: 5
            rowSpacing: 8
            columnSpacing: 8

            Repeater {
                model: root.schemeTypes

                SchemeTypeTile {
                    required property var modelData

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    label: modelData.label
                    colors: {
                        var swatch = MatusSchemePreviewService.swatchFor(modelData.value);
                        return swatch.length === 3 ? swatch : modelData.colors;
                    }
                    active: MatusConfig.matugenType === modelData.value
                    onClicked: {
                        MatusConfig.matugenType = modelData.value;
                        MatusLogger.log("Set", "Scheme type: " + modelData.value);
                        Theming.recolorRequested();
                    }
                }
            }
        }
    }

    MatusToggleRow {
        enabled: MatusConfig.wallpaperEnabled
        first: false
        last: false
        iconName: "settings"
        title: "Use custom generator"
        subtitle: "Use a custom command instead of matugen"
        active: MatusConfig.useCustomGenerator
        checked: MatusConfig.useCustomGenerator
        onToggled: {
            MatusConfig.useCustomGenerator = !MatusConfig.useCustomGenerator;
            MatusLogger.log("Set", "Use custom generator: " + MatusConfig.useCustomGenerator);
            Theming.recolorRequested();
        }
    }

    MatusTextInputRow {
        enabled: MatusConfig.wallpaperEnabled && MatusConfig.useCustomGenerator
        first: false
        last: true
        title: "Color generator"
        subtitle: "Placeholders: $wallpaper, $mode, $output"
        iconName: "terminal"
        active: MatusConfig.useCustomGenerator
        inputText: MatusConfig.wallpaperGenerator
        inputWidth: 240
        isModified: MatusConfig.wallpaperGenerator.length > 0
        onTextSubmitted: function (text) {
            MatusConfig.wallpaperGenerator = text;
            MatusLogger.log("Set", "Custom color generator: " + text);
            Theming.recolorRequested();
        }
        onResetClicked: {
            MatusConfig.wallpaperGenerator = "";
            MatusLogger.log("Set", "Color generator reverted to default (matugen)");
        }
    }

    // Theme mode tile — MatusButton-style press radius morph (active keeps the
    // rest radius), hover scale lift, and FILL-axis icon flip.
    component ThemeModeTile: Rectangle {
        id: tile

        // --- Public API ---
        property string label: ""
        property string iconName: ""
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

        // State icon + label — filled glyph on the primary tile when active
        Row {
            anchors.centerIn: parent
            spacing: Theming.spacingSm

            MatusIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: tile.iconName
                fill: tile.active ? 1 : 0
                color: tile.active ? Theming.primaryOn : Theming.secondaryContainerOn
                font.pixelSize: Theming.iconSizeXXl

                Behavior on color {
                    ColorAnimation {
                        duration: Theming.plainDurationShort3
                    }
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: tile.label
                color: tile.active ? Theming.primaryOn : Theming.secondaryContainerOn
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

        MouseArea {
            id: ma

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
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

    // Scheme type tile — same chrome as ThemeModeTile, with a 3-color swatch
    // circle (primary top, secondary bottom-left, tertiary bottom-right).
    component SchemeTypeTile: Rectangle {
        id: tile

        // --- Public API ---
        property string label: ""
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

        onColorsChanged: swatch.requestPaint()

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

        // Swatch circle + label
        Column {
            anchors.centerIn: parent
            spacing: Theming.spacingSm

            Canvas {
                id: swatch

                anchors.horizontalCenter: parent.horizontalCenter
                width: 56 * Theming.paddingMultiplier
                height: width
                antialiasing: true

                onPaint: {
                    var ctx = getContext("2d");
                    var cx = width / 2, cy = height / 2, r = width / 2;
                    ctx.clearRect(0, 0, width, height);
                    // Top half: primary
                    ctx.beginPath();
                    ctx.moveTo(cx, cy);
                    ctx.arc(cx, cy, r, Math.PI, 2 * Math.PI);
                    ctx.closePath();
                    ctx.fillStyle = tile.colors[0];
                    ctx.fill();
                    // Bottom-left: secondary
                    ctx.beginPath();
                    ctx.moveTo(cx, cy);
                    ctx.arc(cx, cy, r, Math.PI, Math.PI * 0.5, true);
                    ctx.closePath();
                    ctx.fillStyle = tile.colors[1];
                    ctx.fill();
                    // Bottom-right: tertiary
                    ctx.beginPath();
                    ctx.moveTo(cx, cy);
                    ctx.arc(cx, cy, r, Math.PI * 0.5, 2 * Math.PI, true);
                    ctx.closePath();
                    ctx.fillStyle = tile.colors[2];
                    ctx.fill();
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: tile.label
                color: tile.active ? Theming.primaryOn : Theming.secondaryContainerOn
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

        MouseArea {
            id: ma

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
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
