pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Rows
import qs.Components.Visual
import qs.Modules.Hub.Components

// Note this is temporarily disabled if wallpaper is disabled, but later in future will be enabled regardless of state
// When support for custom color scheme is added (Non Dynamic - Wallpaper independent) this will be enabled regardless of wallpaper state.
HubPageBase {
    id: root

    function typeLabel(value) {
        var map = {
            "scheme-tonal-spot": "Tonal spot",
            "scheme-content": "Content",
            "scheme-expressive": "Expressive",
            "scheme-fidelity": "Fidelity",
            "scheme-fruit-salad": "Fruit salad",
            "scheme-monochrome": "Monochrome",
            "scheme-neutral": "Neutral",
            "scheme-rainbow": "Rainbow",
            "scheme-vibrant": "Vibrant",
            "scheme-smart": "Smart"
        };
        return map[value] || value;
    }

    function typeIndex(value) {
        var order = ["scheme-tonal-spot", "scheme-content", "scheme-expressive", "scheme-fidelity", "scheme-fruit-salad", "scheme-monochrome", "scheme-neutral", "scheme-rainbow", "scheme-vibrant", "scheme-smart"];
        var idx = order.indexOf(value);
        return idx >= 0 ? idx : 0;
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

    // Scheme Type Preview
    MatusConnectedRect {
        implicitWidth: parent.width
        implicitHeight: 250
        visible: true
        enabled: true
        first: false
        last: false

        GridLayout {
            anchors.fill: parent
            anchors.margins: 12
            columns: 4
            rowSpacing: 8
            columnSpacing: 8

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "pink"
                radius: Theming.radiusLg
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "orange"
                radius: Theming.radiusLg
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "green"
                radius: Theming.radiusLg
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "blue"
                radius: Theming.radiusLg
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                color: "red"
                radius: Theming.radiusLg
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
        readonly property real stateOpacity: ma.containsPress ? Theming.opacityPress : ma.containsMouse ? Theming.opacityHover : 0

        signal clicked

        radius: ma.containsPress ? tile.pressedRadius : Theming.radiusLg
        color: tile.active ? Theming.primary : Theming.secondaryContainer
        scale: ma.containsMouse ? 1.02 : 1.0
        z: ma.containsMouse ? 1 : 0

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
}
