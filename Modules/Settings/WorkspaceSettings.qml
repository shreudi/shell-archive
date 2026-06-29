import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders

Column {
    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Workspaces"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.weight: Theming.fontWeightDemiBold
    }

    MatusSettingsRow {
        iconName: "view_compact"
        title: "Workspace pill background"
        subtitle: "Shape of the workspace indicator background"
        active: MatusConfig.wsPillShape !== "none"

        MatusConnectedButton {
            model: ["None", "Pill", "Waterdrop"]
            currentIndex: MatusConfig.wsPillShape === "pill" ? 1 : (MatusConfig.wsPillShape === "waterdrop" ? 2 : 0)
            onSelected: function(index) {
                const shape = index === 0 ? "none" : (index === 1 ? "pill" : "waterdrop");
                MatusConfig.wsPillShape = shape;
                MatusLogger.log("Set", "Workspace pill shape: " + shape);
            }
        }
    }

    MatusSliderRow {
        id: pillPaddingSlider

        width: parent.width
        visible: MatusConfig.wsPillShape !== "none"
        title: "Workspace pill padding"
        subtitle: "Padding around workspace indicator"
        iconName: "padding"
        sliderVariant: MatusSlider.Variant.XXS
        value: MatusConfig.wsPillPad
        minValue: 0
        maxValue: 20
        unit: " px"
        defaultValue: MatusConfig.defaults.wsPillPad
        onSliderValueChanged: function(newValue) {
            MatusConfig.wsPillPad = newValue;
            MatusLogger.log("Set", "Workspace pill padding: " + newValue + "px");
        }
        onResetClicked: {
            MatusConfig.wsPillPad = MatusConfig.defaults.wsPillPad;
            pillPaddingSlider.value = Qt.binding(function() {
                return MatusConfig.wsPillPad;
            });
            MatusLogger.log("Set", "Workspace pill padding reset to " + MatusConfig.defaults.wsPillPad + "px");
        }
    }
}
