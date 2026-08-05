import QtQuick
import qs.Core
import qs.Components.Sliders

Column {
    width: parent.width
    spacing: Theming.spacing

    Text {
        text: "Transparency"
        color: Theming.primary
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeNormal
        font.variableAxes: Theming.fontAxesDemiBold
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
            MatusConfig.lockTransparency = Math.round(newValue) / 100;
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
        id: baseTransparencySlider

        width: parent.width
        title: "Base transparency"
        subtitle: "Status bar, launcher, and panel backgrounds"
        iconName: "dashboard"
        sliderVariant: MatusSlider.Variant.XXS
        mode: MatusSliderRow.Mode.Title
        // use update on release to not overload hypr eval exec
        updateOnRelease: true
        value: Math.round(MatusConfig.baseTransparency * 100)
        minValue: 10
        maxValue: 100
        unit: "%"
        defaultValue: Math.round(MatusConfig.defaults.baseTransparency * 100)
        // this one actually calls proper hypr eval for dynamic ignore rules
        onSliderValueChanged: function(newValue) {
            MatusConfig.baseTransparency = Math.round(newValue) / 100;
            MatusLogger.log("Set", "Base transparency: " + MatusConfig.baseTransparency);
        }
        onResetClicked: {
            MatusConfig.baseTransparency = MatusConfig.defaults.baseTransparency;
            baseTransparencySlider.value = Qt.binding(function() {
                return Math.round(MatusConfig.baseTransparency * 100);
            });
            MatusLogger.log("Set", "Base transparency reset to " + MatusConfig.baseTransparency);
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
            MatusConfig.layerTransparency = Math.round(newValue) / 100;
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
