pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Pipewire
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // Build device model from PipeWire sinks. "auto" follows the default sink
    readonly property var deviceModel: {
        var auto = [
            {
                text: "Auto (default)",
                value: "auto"
            }
        ];
        var nodes = Pipewire.nodes.values.filter(function (n) {
            return n.audio !== null && n.isSink === true && !n.isStream;
        });
        for (let i = 0; i < nodes.length; i++) {
            auto.push({
                text: nodes[i].description || nodes[i].name,
                value: nodes[i].name
            });
        }
        return auto;
    }

    // Render styles and theme-color palettes.
    readonly property var styleModel: [
        {
            "text": "Pure Wave",
            "value": "wave"
        },
        {
            "text": "Wave Outlined",
            "value": "wave_outlined"
        },
        {
            "text": "Bars",
            "value": "bars"
        }
    ]

    readonly property var fpsModel: [
        {
            "text": "15 fps",
            "value": 15
        },
        {
            "text": "30 fps",
            "value": 30
        },
        {
            "text": "60 fps",
            "value": 60
        },
        {
            "text": "90 fps",
            "value": 90
        },
        {
            "text": "120 fps",
            "value": 120
        }
    ]

    // Swatch picker model — colour is from Theming.visualiserPalettes
    readonly property var colorModel: Theming.visualiserPalettes

    function sourceIndex() {
        var src = MatusConfig.visualiserSource;
        for (let i = 0; i < deviceModel.length; i++) {
            if (deviceModel[i].value === src)
                return i;
        }
        return 0;
    }

    function styleIndex() {
        for (let i = 0; i < styleModel.length; i++) {
            if (styleModel[i].value === MatusConfig.visualiserStyle)
                return i;
        }
        return 0;
    }

    function fpsIndex() {
        for (let i = 0; i < fpsModel.length; i++) {
            if (fpsModel[i].value === MatusConfig.visualiserFps)
                return i;
        }
        return 2;
    }

    title: "Background Widget Settings"
    isSubPage: true

    HubSectionHeader {
        first: true
        text: "Audio Visualiser"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.visualiserEnabled
        iconName: "graphic_eq"
        title: "Audio visualiser"
        subtitle: !enabled ? "Unavailable while Game Mode disables CAVA" : "Mountain-wave behind the desktop"
        enabled: !MatusGamemodeService.isLocked("cava")
        active: MatusConfig.visualiserEnabled
        checked: MatusConfig.visualiserEnabled
        onToggled: {
            MatusConfig.visualiserEnabled = !MatusConfig.visualiserEnabled;
            MatusLogger.log("Set", "Visualiser enabled: " + MatusConfig.visualiserEnabled);
        }
    }

    MatusToggleRow {
        visible: MatusConfig.visualiserEnabled
        first: false
        last: false
        iconName: "layers_clear"
        title: "Auto-hide dock"
        subtitle: "Hide the dock while the visualiser is active"
        active: MatusConfig.visualiserAutoHideDock
        checked: MatusConfig.visualiserAutoHideDock
        onToggled: {
            MatusConfig.visualiserAutoHideDock = !MatusConfig.visualiserAutoHideDock;
            MatusLogger.log("Set", "Visualiser auto-hide dock: " + MatusConfig.visualiserAutoHideDock);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.visualiserEnabled
        first: false
        last: false
        interactive: false
        iconName: "cadence"
        title: "Style"
        subtitle: "Smooth wave or discrete frequency bars"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.styleModel
                currentIndex: root.styleIndex()
                onSelected: function (index) {
                    MatusConfig.visualiserStyle = root.styleModel[index].value;
                    MatusLogger.log("Set", "Visualiser style: " + root.styleModel[index].value);
                }
            }
        ]
    }

    MatusStepperRow {
        visible: MatusConfig.visualiserEnabled && MatusConfig.visualiserStyle === "bars"
        first: false
        last: false
        title: "Corner rounding"
        subtitle: "Rounding of bar top corners"
        iconName: "rounded_corner"
        suffix: "px"
        value: MatusConfig.visualiserRounding
        from: 0
        to: 24
        stepSize: 1
        onValueModified: function (newValue) {
            var val = Math.max(0, Math.min(24, Math.round(newValue)));
            MatusConfig.visualiserRounding = val;
            MatusLogger.log("Set", "Visualiser rounding: " + val + "px");
        }
    }

    MatusStepperRow {
        visible: MatusConfig.visualiserEnabled && MatusConfig.visualiserStyle === "bars"
        first: false
        last: false
        title: "Bar spacing"
        subtitle: "Gap between individual frequency bars"
        iconName: "space_bar"
        suffix: "px"
        value: MatusConfig.visualiserSpacing
        from: 0
        to: 20
        stepSize: 1
        onValueModified: function (newValue) {
            var val = Math.max(0, Math.min(20, Math.round(newValue)));
            MatusConfig.visualiserSpacing = val;
            MatusLogger.log("Set", "Visualiser spacing: " + val + "px");
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.visualiserEnabled
        first: false
        last: false
        interactive: false
        iconName: "palette"
        title: "Color palette"
        subtitle: "Theme color palette for the visualiser"
        active: true
    }

    MatusConnectedRect {
        visible: MatusConfig.visualiserEnabled
        implicitWidth: parent.width
        implicitHeight: Math.round(110 * Theming.paddingMultiplier)
        first: false
        last: false

        Row {
            id: colorRow

            anchors.fill: parent
            anchors.margins: 10 * Theming.paddingMultiplier
            spacing: 8 * Theming.spacingMultiplier

            Repeater {
                model: root.colorModel

                delegate: GridTile {
                    id: colorTile

                    required property var modelData

                    width: (colorRow.width - 4 * colorRow.spacing) / 5
                    height: colorRow.height
                    active: MatusConfig.visualiserColor === modelData.key
                    onClicked: {
                        MatusConfig.visualiserColor = modelData.key;
                        MatusLogger.log("Set", "Visualiser color: " + modelData.key);
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: Theming.spacingSm

                        ColorSwatch {
                            anchors.horizontalCenter: parent.horizontalCenter
                            colors: [colorTile.modelData.main, colorTile.modelData.alt]
                        }

                        Text {
                            anchors.horizontalCenter: parent.horizontalCenter
                            text: colorTile.modelData.label
                            color: colorTile.active ? Theming.secondaryContainerOn : Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmallest
                            font.variableAxes: Theming.fontAxesMedium
                        }
                    }
                }
            }
        }
    }

    MatusToggleRow {
        visible: MatusConfig.visualiserEnabled
        first: false
        last: false
        iconName: "blur_on"
        title: "Background blur"
        subtitle: "Blur the desktop background behind the visualiser"
        active: MatusConfig.visualiserBlur
        checked: MatusConfig.visualiserBlur
        onToggled: {
            MatusConfig.visualiserBlur = !MatusConfig.visualiserBlur;
            MatusLogger.log("Set", "Visualiser blur: " + MatusConfig.visualiserBlur);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.visualiserEnabled
        first: false
        last: false
        interactive: false
        iconName: "speed"
        title: "Frame rate"
        subtitle: "Higher is smoother and costs more CPU"
        active: true

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: root.fpsModel
                currentIndex: root.fpsIndex()
                onSelected: function (index) {
                    MatusConfig.visualiserFps = root.fpsModel[index].value;
                    MatusLogger.log("Set", "Visualiser fps: " + root.fpsModel[index].value);
                }
            }
        ]
    }

    MatusStepperRow {
        visible: MatusConfig.visualiserEnabled
        first: false
        last: false
        title: "Frequency bars"
        subtitle: "Number of FFT bars sent by cava"
        iconName: "bar_chart"
        value: MatusConfig.visualiserBars
        from: 20
        to: 120
        stepSize: 10
        onValueModified: function (newValue) {
            var val = Math.max(20, Math.min(120, Math.round(newValue / 10) * 10));
            MatusConfig.visualiserBars = val;
            MatusLogger.log("Set", "Visualiser bars: " + val);
        }
    }

    MatusStepperRow {
        visible: MatusConfig.visualiserEnabled
        first: false
        last: false
        title: "Gain"
        subtitle: "Amplitude gain of the visualiser"
        iconName: "bar_chart"
        value: MatusConfig.visualiserGain
        from: 0.0
        to: 2.0
        stepSize: 0.10
        onValueModified: function (newValue) {
            MatusConfig.visualiserGain = Math.max(0.0, Math.min(2.0, newValue));
            MatusLogger.log("Set", "Visualiser gain: " + newValue);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.visualiserEnabled
        first: false
        last: true
        interactive: false
        iconName: "speaker"
        title: "Input device"
        subtitle: "Audio source for the visualiser"
        active: true

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: root.deviceModel
                currentIndex: root.sourceIndex()
                onSelected: function (index) {
                    MatusConfig.visualiserSource = root.deviceModel[index].value;
                    MatusLogger.log("Set", "Visualiser source: " + root.deviceModel[index].value);
                }
            }
        ]
    }
}
