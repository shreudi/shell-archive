import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Components.Sliders
import qs.Modules.Hub.Components

HubPageBase {
    title: "Workspace Settings"
    isSubPage: true

    MatusSettingsRow {
        iconName: "palette"
        title: "Workspace indicator style"
        active: true
        subtitle: {
            if (MatusConfig.wsStyle === "material")
                return "Material-style shapes: workspace indicator slides across random M3 morphing shapes";

            return "Gnome-style dots: active workspace expands as an active pill";
        }

        MatusConnectedButton {
            mode: MatusConnectedButton.Mode.TextOnly
            model: ["Material", "Gnome"]
            currentIndex: MatusConfig.wsStyle === "material" ? 0 : 1
            onSelected: function (index) {
                var value = index === 0 ? "material" : "gnome";
                MatusConfig.wsStyle = value;
                MatusLogger.log("Set", "Workspace indicator style: " + value);
            }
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
