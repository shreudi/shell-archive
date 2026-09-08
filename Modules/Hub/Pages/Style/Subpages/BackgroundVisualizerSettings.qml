import QtQuick
import Quickshell.Services.Pipewire
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // Build device model from PipeWire sinks. "auto" follows the default sink;
    // selecting a specific device captures that sink's monitor (useful to bypass
    // EasyEffects — select the EE sink to see pre-effects audio).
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
        for (var i = 0; i < nodes.length; i++) {
            auto.push({
                text: nodes[i].description || nodes[i].name,
                value: nodes[i].name
            });
        }
        return auto;
    }

    // Render styles and theme-color palettes. Swatch trio = [main, alt, accent]
    // — main fills the visualizer, alt tops the wave gradient.
    readonly property var styleModel: [
        {
            "text": "Wave",
            "value": "wave"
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

    readonly property var colorModel: [
        {
            "label": "Primary",
            "value": "primary",
            "colors": [Theming.primary, Theming.inversePrimary, Theming.secondary]
        },
        {
            "label": "Secondary",
            "value": "secondary",
            "colors": [Theming.secondary, Theming.primary, Theming.tertiary]
        },
        {
            "label": "Tertiary",
            "value": "tertiary",
            "colors": [Theming.tertiary, Theming.secondary, Theming.error]
        },
        {
            "label": "Warm",
            "value": "warm",
            "colors": [Theming.error, Theming.tertiary, Theming.errorContainer]
        },
        {
            "label": "Deep",
            "value": "deep",
            "colors": [Theming.primaryContainer, Theming.primary, Theming.inversePrimary]
        }
    ]

    function sourceIndex() {
        var src = MatusConfig.visualizerSource;
        for (var i = 0; i < deviceModel.length; i++) {
            if (deviceModel[i].value === src)
                return i;
        }
        return 0;
    }

    function styleIndex() {
        for (var i = 0; i < styleModel.length; i++) {
            if (styleModel[i].value === MatusConfig.visualizerStyle)
                return i;
        }
        return 0;
    }

    function fpsIndex() {
        for (var i = 0; i < fpsModel.length; i++) {
            if (fpsModel[i].value === MatusConfig.visualizerFps)
                return i;
        }
        return 2;
    }

    title: "Background Widget Settings"
    isSubPage: true

    HubSectionHeader {
        first: true
        text: "Audio Visualizer"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.visualizerEnabled
        iconName: "graphic_eq"
        title: "Audio visualizer"
        subtitle: "Mountain-wave behind the desktop"
        active: MatusConfig.visualizerEnabled
        checked: MatusConfig.visualizerEnabled
        onToggled: {
            MatusConfig.visualizerEnabled = !MatusConfig.visualizerEnabled;
            MatusLogger.log("Set", "Visualizer enabled: " + MatusConfig.visualizerEnabled);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.visualizerEnabled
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
                    MatusConfig.visualizerStyle = root.styleModel[index].value;
                    MatusLogger.log("Set", "Visualizer style: " + root.styleModel[index].value);
                }
            }
        ]
    }

    // Color palette picker — one swatch tile per theme color trio.
    MatusConnectedRect {
        visible: MatusConfig.visualizerEnabled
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
                    active: MatusConfig.visualizerColor === modelData.value
                    onClicked: {
                        MatusConfig.visualizerColor = modelData.value;
                        MatusLogger.log("Set", "Visualizer color: " + modelData.value);
                    }

                    Column {
                        anchors.centerIn: parent
                        spacing: Theming.spacingSm

                        ColorSwatch {
                            anchors.horizontalCenter: parent.horizontalCenter
                            colors: colorTile.modelData.colors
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
        visible: MatusConfig.visualizerEnabled
        first: false
        last: false
        iconName: "layers_clear"
        title: "Auto-hide dock"
        subtitle: "Hide the dock while the visualizer is active"
        active: MatusConfig.visualizerAutoHideDock
        checked: MatusConfig.visualizerAutoHideDock
        onToggled: {
            MatusConfig.visualizerAutoHideDock = !MatusConfig.visualizerAutoHideDock;
            MatusLogger.log("Set", "Visualizer auto-hide dock: " + MatusConfig.visualizerAutoHideDock);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.visualizerEnabled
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
                    MatusConfig.visualizerFps = root.fpsModel[index].value;
                    MatusLogger.log("Set", "Visualizer fps: " + root.fpsModel[index].value);
                }
            }
        ]
    }

    MatusStepperRow {
        visible: MatusConfig.visualizerEnabled
        first: false
        last: false
        title: "Frequency bars"
        subtitle: "Number of FFT bars sent by cava"
        iconName: "bar_chart"
        value: MatusConfig.visualizerBars
        from: 20
        to: 120
        // Step of 5 keeps the range endpoints and the 60 default reachable
        // (a step of 8 topped out at 116).
        stepSize: 5
        onValueModified: function (newValue) {
            MatusConfig.visualizerBars = newValue;
            MatusLogger.log("Set", "Visualizer bars: " + newValue);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.visualizerEnabled
        first: false
        last: true
        interactive: false
        iconName: "speaker"
        title: "Input device"
        subtitle: "Audio source for the visualizer"
        active: true

        rightChildren: [
            MatusSplitButton {
                mode: MatusSplitButton.Mode.TextOnly
                model: root.deviceModel
                currentIndex: root.sourceIndex()
                onSelected: function (index) {
                    MatusConfig.visualizerSource = root.deviceModel[index].value;
                    MatusLogger.log("Set", "Visualizer source: " + root.deviceModel[index].value);
                }
            }
        ]
    }
}
