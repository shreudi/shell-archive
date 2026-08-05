import QtQuick
import qs.Core
import qs.Components.Sliders

Column {
    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Workspaces"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesDemiBold
    }

    MatusSliderRow {
        id: pillPaddingSlider

        width: parent.width
        title: "Workspace pill padding"
        subtitle: "Padding around workspace indicator"
        iconName: "padding"
        sliderVariant: MatusSlider.Variant.XXS
        value: MatusConfig.wsPillPad
        minValue: 0
        maxValue: 20
        unit: " px"
        defaultValue: MatusConfig.defaults.wsPillPad
        onSliderValueChanged: function (newValue) {
            MatusConfig.wsPillPad = newValue;
            MatusLogger.log("Set", "Workspace pill padding: " + newValue + "px");
        }
        onResetClicked: {
            MatusConfig.wsPillPad = MatusConfig.defaults.wsPillPad;
            pillPaddingSlider.value = Qt.binding(function () {
                return MatusConfig.wsPillPad;
            });
            MatusLogger.log("Set", "Workspace pill padding reset to " + MatusConfig.defaults.wsPillPad + "px");
        }
    }

    MatusSliderRow {
        id: minCountSlider

        width: parent.width
        title: "Minimum workspaces"
        subtitle: "Always-visible workspace slots"
        iconName: "apps"
        sliderVariant: MatusSlider.Variant.XXS
        value: MatusConfig.wsMinCount
        minValue: 0
        maxValue: 9
        defaultValue: MatusConfig.defaults.wsMinCount
        onSliderValueChanged: function (newValue) {
            MatusConfig.wsMinCount = newValue;
            MatusLogger.log("Set", "Workspace min count: " + newValue);
        }
        onResetClicked: {
            MatusConfig.wsMinCount = MatusConfig.defaults.wsMinCount;
            minCountSlider.value = Qt.binding(function () {
                return MatusConfig.wsMinCount;
            });
            MatusLogger.log("Set", "Workspace min count reset to " + MatusConfig.defaults.wsMinCount);
        }
    }
}
