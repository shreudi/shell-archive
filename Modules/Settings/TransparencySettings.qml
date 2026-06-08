import QtQuick
import qs.Core
import qs.Components

Column {
    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Transparency"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.weight: Theming.fontWeightDemiBold
    }

    MatusSliderRow {
        id: lockTransparencySlider

        width: parent.width
        title: "Lock screen transparency"
        subtitle: "Card background opacity"
        iconName: "lock"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        value: Math.round(MatusConfig.lockTransparency * 100)
        minValue: 50
        maxValue: 100
        unit: "%"
        defaultValue: Math.round(MatusConfig.defaults.lockTransparency * 100)
        onSliderValueChanged: function(newValue) {
            MatusConfig.lockTransparency = newValue / 100;
            MatusLogger.log("Set", "Lock transparency: " + MatusConfig.lockTransparency);
        }
        onResetClicked: {
            MatusConfig.lockTransparency = MatusConfig.defaults.lockTransparency;
            lockTransparencySlider.value = Qt.binding(function() {
                return Math.round(MatusConfig.lockTransparency * 100);
            });
            MatusLogger.log("Set", "Lock transparency reset to " + MatusConfig.lockTransparency);
        }
    }

    MatusSliderRow {
        id: barTransparencySlider

        width: parent.width
        title: "Bar transparency"
        subtitle: "Status bar background opacity"
        iconName: "dock_to_bottom"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        value: Math.round(MatusConfig.barTransparency * 100)
        minValue: 10
        maxValue: 100
        unit: "%"
        defaultValue: Math.round(MatusConfig.defaults.barTransparency * 100)
        onSliderValueChanged: function(newValue) {
            MatusConfig.barTransparency = newValue / 100;
            MatusLogger.log("Set", "Bar transparency: " + MatusConfig.barTransparency);
        }
        onResetClicked: {
            MatusConfig.barTransparency = MatusConfig.defaults.barTransparency;
            barTransparencySlider.value = Qt.binding(function() {
                return Math.round(MatusConfig.barTransparency * 100);
            });
            MatusLogger.log("Set", "Bar transparency reset to " + MatusConfig.barTransparency);
        }
    }

    MatusSliderRow {
        id: panelTransparencySlider

        width: parent.width
        title: "Panels transparency"
        subtitle: "Control center, notifications, settings, launcher"
        iconName: "dashboard"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        value: Math.round(MatusConfig.panelTransparency * 100)
        minValue: 10
        maxValue: 100
        unit: "%"
        defaultValue: Math.round(MatusConfig.defaults.panelTransparency * 100)
        onSliderValueChanged: function(newValue) {
            MatusConfig.panelTransparency = newValue / 100;
            MatusLogger.log("Set", "Panels transparency: " + MatusConfig.panelTransparency);
        }
        onResetClicked: {
            MatusConfig.panelTransparency = MatusConfig.defaults.panelTransparency;
            panelTransparencySlider.value = Qt.binding(function() {
                return Math.round(MatusConfig.panelTransparency * 100);
            });
            MatusLogger.log("Set", "Panels transparency reset to " + MatusConfig.panelTransparency);
        }
    }

    MatusSliderRow {
        id: layerTransparencySlider

        width: parent.width
        title: "Layers transparency"
        subtitle: "Pills, buttons, and row interface backgrounds"
        iconName: "layers"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        value: Math.round(MatusConfig.layerTransparency * 100)
        minValue: 0
        maxValue: 100
        unit: "%"
        defaultValue: Math.round(MatusConfig.defaults.layerTransparency * 100)
        onSliderValueChanged: function(newValue) {
            MatusConfig.layerTransparency = newValue / 100;
            MatusLogger.log("Set", "Layers transparency: " + MatusConfig.layerTransparency);
        }
        onResetClicked: {
            MatusConfig.layerTransparency = MatusConfig.defaults.layerTransparency;
            layerTransparencySlider.value = Qt.binding(function() {
                return Math.round(MatusConfig.layerTransparency * 100);
            });
            MatusLogger.log("Set", "Layers transparency reset to " + MatusConfig.layerTransparency);
        }
    }
}
