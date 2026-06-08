import QtQuick
import qs.Core
import qs.Components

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
        subtitle: "Show background behind workspace indicator"
        active: MatusConfig.wsPillBg

        MatusToggleSwitch {
            checked: MatusConfig.wsPillBg
            onToggled: {
                MatusConfig.wsPillBg = !MatusConfig.wsPillBg;
                MatusLogger.log("Set", "Workspace pill bg: " + MatusConfig.wsPillBg);
            }
        }
    }

    MatusSliderRow {
        id: pillPaddingSlider

        width: parent.width
        visible: MatusConfig.wsPillBg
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
