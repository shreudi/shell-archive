pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // --- Models ---
    readonly property var alignModel: [
        {
            "text": "Left",
            "value": "left"
        },
        {
            "text": "Center",
            "value": "center"
        },
        {
            "text": "Right",
            "value": "right"
        }
    ]

    readonly property var presetModel: [
        {
            "text": "Glass",
            "value": "glass"
        },
        {
            "text": "Material",
            "value": "material"
        },
        {
            "text": "Blur",
            "value": "blur"
        }
    ]

    readonly property var hourFormatModel: [
        {
            "text": "24-hour",
            "value": false
        },
        {
            "text": "12-hour",
            "value": true
        }
    ]

    readonly property var stackedWeightModel: [
        {
            "text": "Light",
            "value": "light"
        },
        {
            "text": "Regular",
            "value": "regular"
        },
        {
            "text": "Medium",
            "value": "medium"
        },
        {
            "text": "Bold",
            "value": "bold"
        }
    ]

    // --- Index helpers ---
    function keyIndex(model, key) {
        for (let i = 0; i < model.length; i++) {
            if (model[i].value === key)
                return i;
        }
        return 0;
    }

    function stackedPresetIndex() {
        var s = MatusConfig.backgroundWidgets.clock.stacked.preset || "material";
        for (let i = 0; i < presetModel.length; i++) {
            if (presetModel[i].value === s)
                return i;
        }
        return 1;
    }

    // --- Bindings ---
    title: "Stacked Clock Settings"
    isSubPage: true

    // --- Rows ---
    HubSectionHeader {
        first: true
        text: "Stacked Clock"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.clock.stacked.enabled
        iconName: "schedule"
        title: "Stacked clock"
        subtitle: "Stacked day and time text layout"
        active: MatusConfig.backgroundWidgets.clock.stacked.enabled
        checked: MatusConfig.backgroundWidgets.clock.stacked.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.clock.stacked.enabled = !MatusConfig.backgroundWidgets.clock.stacked.enabled;
            MatusLogger.log("Set", "Stacked clock enabled: " + MatusConfig.backgroundWidgets.clock.stacked.enabled);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
        first: false
        last: false
        interactive: false
        iconName: "category"
        title: "Preset"
        subtitle: "Ambient glass reflection, frosted blur or solid Material surface"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.presetModel
                currentIndex: root.stackedPresetIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.stacked.preset = root.presetModel[index].value;
                    MatusLogger.log("Set", "Stacked clock preset: " + root.presetModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
        first: false
        last: false
        interactive: false
        iconName: "schedule"
        title: "Hour format"
        subtitle: "24-hour time or 12-hour with meridian tag"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.hourFormatModel
                currentIndex: root.keyIndex(root.hourFormatModel, MatusConfig.backgroundWidgets.clock.stacked.hour12)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.stacked.hour12 = root.hourFormatModel[index].value;
                    MatusLogger.log("Set", "Stacked clock hour format: " + (root.hourFormatModel[index].value ? "12-hour" : "24-hour"));
                }
            }
        ]
    }

    MatusToggleRow {
        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
        first: false
        last: false
        iconName: "calendar_today"
        title: "Date stack"
        subtitle: "Weekday and ordinal day above the time"
        active: MatusConfig.backgroundWidgets.clock.stacked.showDate
        checked: MatusConfig.backgroundWidgets.clock.stacked.showDate
        onToggled: {
            MatusConfig.backgroundWidgets.clock.stacked.showDate = !MatusConfig.backgroundWidgets.clock.stacked.showDate;
            MatusLogger.log("Set", "Stacked clock show date: " + MatusConfig.backgroundWidgets.clock.stacked.showDate);
        }
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
        iconName: "palette"
        title: "Time color"
        subtitle: "Matugen role for digits"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.clock.stacked.timeColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.clock.stacked.timeColor = value;
            MatusLogger.log("Set", "Stacked clock time color: " + value);
        }
    }

    ColorPaletteGrid {
        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
        iconName: "palette"
        title: "Label color"
        subtitle: "Matugen role for date and day labels"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.clock.stacked.labelColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.clock.stacked.labelColor = value;
            MatusLogger.log("Set", "Stacked clock label color: " + value);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
        first: false
        last: false
        interactive: false
        iconName: "format_align_left"
        title: "Alignment"
        subtitle: "Text alignment of the stacked elements"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.alignModel
                currentIndex: root.keyIndex(root.alignModel, MatusConfig.backgroundWidgets.clock.stacked.alignment)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.stacked.alignment = root.alignModel[index].value;
                    MatusLogger.log("Set", "Stacked clock align: " + root.alignModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
        first: false
        last: false
        interactive: false
        iconName: "format_bold"
        title: "Time font weight"
        subtitle: "Weight applied to the time digits"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.stackedWeightModel
                currentIndex: root.keyIndex(root.stackedWeightModel, MatusConfig.backgroundWidgets.clock.stacked.fontWeight)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.stacked.fontWeight = root.stackedWeightModel[index].value;
                    MatusLogger.log("Set", "Stacked clock font weight: " + root.stackedWeightModel[index].value);
                }
            }
        ]
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
        first: false
        last: false
        interactive: false
        iconName: "format_bold"
        title: "Label font weight"
        subtitle: "Weight applied to date and secondary text"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.stackedWeightModel
                currentIndex: root.keyIndex(root.stackedWeightModel, MatusConfig.backgroundWidgets.clock.stacked.labelFontWeight)
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.clock.stacked.labelFontWeight = root.stackedWeightModel[index].value;
                    MatusLogger.log("Set", "Stacked clock label weight: " + root.stackedWeightModel[index].value);
                }
            }
        ]
    }

    MatusSliderRow {
        id: timeSizeSlider

        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
        first: false
        last: false
        connected: true
        title: "Time size"
        subtitle: "Pixel size of the time and day number"
        iconName: "format_size"
        sliderVariant: MatusSlider.Variant.XXS
        value: MatusConfig.backgroundWidgets.clock.stacked.fontSize
        minValue: 40
        maxValue: 200
        unit: " px"
        defaultValue: 84
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.clock.stacked.fontSize = newValue;
            MatusLogger.log("Set", "Stacked clock time size: " + newValue + "px");
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.clock.stacked.fontSize = 84;
            timeSizeSlider.value = Qt.binding(function () {
                return MatusConfig.backgroundWidgets.clock.stacked.fontSize;
            });
            MatusLogger.log("Set", "Stacked clock time size reset to 84px");
        }
    }

    MatusSliderRow {
        id: labelSizeSlider

        visible: MatusConfig.backgroundWidgets.clock.stacked.enabled
        first: false
        last: true
        connected: true
        title: "Label size"
        subtitle: "Pixel size of the weekday and meridian text"
        iconName: "format_size"
        sliderVariant: MatusSlider.Variant.XXS
        value: MatusConfig.backgroundWidgets.clock.stacked.labelFontSize
        minValue: 20
        maxValue: 100
        unit: " px"
        defaultValue: 42
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.clock.stacked.labelFontSize = newValue;
            MatusLogger.log("Set", "Stacked clock label size: " + newValue + "px");
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.clock.stacked.labelFontSize = 42;
            labelSizeSlider.value = Qt.binding(function () {
                return MatusConfig.backgroundWidgets.clock.stacked.labelFontSize;
            });
            MatusLogger.log("Set", "Stacked clock label size reset to 42px");
        }
    }
}
