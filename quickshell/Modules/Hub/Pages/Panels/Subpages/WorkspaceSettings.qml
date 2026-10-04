import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: page

    // ii's numeral presets for the index style: workspace n renders map[n-1]
    readonly property var numberPresets: [
        {
            "name": "Normal",
            "map": []
        },
        {
            "name": "Han",
            "map": ["一", "二", "三", "四", "五", "六", "七", "八", "九", "十", "十一", "十二", "十三", "十四", "十五", "十六", "十七", "十八", "十九", "二十"]
        },
        {
            "name": "Roman",
            "map": ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII", "XIII", "XIV", "XV", "XVI", "XVII", "XVIII", "XIX", "XX"]
        },
        {
            "name": "Greek",
            "map": ["α", "β", "γ", "δ", "ε", "ζ", "η", "θ", "ι", "κ", "λ", "μ", "ν", "ξ", "ο", "π", "ρ", "σ", "τ", "υ"]
        },
        {
            "name": "Rods",
            "map": ["〡", "〢", "〣", "〤", "〥", "〦", "〧", "〨", "〩", "〸", "〸〡", "〸〢", "〸〣", "〸〤", "〸〥", "〸〦", "〸〧", "〸〨", "〸〩", "〹"]
        }
    ]

    title: "Workspace Settings"
    isSubPage: true

    MatusConnectedRow {
        first: true
        last: false
        interactive: false
        active: true
        iconName: "palette"
        title: "Workspace indicator style"
        subtitle: {
            if (MatusConfig.appearance.wsStyle === "material")
                return "Material-style shapes: workspace indicator slides across random M3 morphing shapes";

            if (MatusConfig.appearance.wsStyle === "index")
                return "Index-style numerals: the active workspace is simply written larger";

            return "Gnome-style dots: active workspace expands as an active pill";
        }

        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: ["Material", "Gnome", "Index"]
                currentIndex: MatusConfig.appearance.wsStyle === "material" ? 0 : MatusConfig.appearance.wsStyle === "index" ? 2 : 1
                onSelected: function (index) {
                    var value = index === 0 ? "material" : index === 2 ? "index" : "gnome";
                    MatusConfig.appearance.wsStyle = value;
                    MatusLogger.log("Set", "Workspace indicator style: " + value);
                }
            }
        ]
    }

    // Numeral system for the index style (ii's numberMap presets)
    MatusConnectedRow {
        visible: MatusConfig.appearance.wsStyle === "index"
        first: false
        last: false
        interactive: false
        active: true
        iconName: "format_list_numbered"
        title: "Number style"
        subtitle: "Numeral system for the workspace index"
        rightChildren: [
            MatusConnectedButton {
                mode: MatusConnectedButton.Mode.TextOnly
                model: page.numberPresets.map(preset => preset.name)
                currentIndex: {
                    const current = JSON.stringify(MatusConfig.appearance.wsNumberMap);
                    const idx = page.numberPresets.findIndex(preset => JSON.stringify(preset.map) === current);
                    return Math.max(0, idx);
                }
                onSelected: function (index) {
                    MatusConfig.appearance.wsNumberMap = page.numberPresets[index].map;
                    MatusLogger.log("Set", "Workspace number style: " + page.numberPresets[index].name);
                }
            }
        ]
    }

    // Active numeral opacity, index style only (ii's activeIndicatorOpacity)
    MatusSliderRow {
        visible: MatusConfig.appearance.wsStyle === "index"
        first: false
        last: false
        connected: true
        title: "Active indicator opacity"
        subtitle: "Opacity of the active workspace numeral"
        iconName: "contrast"
        value: MatusConfig.appearance.wsActiveOpacity
        minValue: 0
        maxValue: 100
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.appearance.wsActiveOpacity = newValue;
            MatusLogger.log("Set", "Workspace active indicator opacity: " + newValue + "%");
        }
        onResetClicked: {
            MatusConfig.appearance.wsActiveOpacity = 100;
            MatusLogger.log("Set", "Workspace active indicator opacity reset to 100%");
        }
    }

    MatusStepperRow {
        first: false
        last: true
        title: "Minimum workspaces"
        subtitle: MatusConfig.appearance.wsStyle === "material" ? "Always-visible workspace slots (material style shows at most 6)" : "Always-visible workspace slots"
        iconName: "apps"
        value: MatusConfig.appearance.wsMinCount
        from: 1
        to: 9
        stepSize: 1
        onValueModified: function (newValue) {
            MatusConfig.appearance.wsMinCount = newValue;
            MatusLogger.log("Set", "Workspace min count: " + newValue);
        }
    }
}
