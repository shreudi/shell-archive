pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

HubPageBase {
    id: root

    // --- Models ---
    readonly property var backdropModel: [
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

    readonly property bool pillMaterialMode: MatusConfig.backgroundWidgets.weather.pill.enabled && (MatusConfig.backgroundWidgets.weather.pill.style === "material" || !MatusConfig.backgroundWidgets.weather.pill.style)

    // --- Index helpers ---
    function pillBackdropIndex() {
        var s = MatusConfig.backgroundWidgets.weather.pill.style || "material"
        for (let i = 0; i < root.backdropModel.length; i++) {
            if (root.backdropModel[i].value === s)
                return i
        }
        return 1
    }

    // --- Bindings ---
    title: "Weather Pill Settings"
    isSubPage: true

    // --- Rows ---
    HubSectionHeader {
        first: true
        text: "Weather Pill"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.weather.pill.enabled
        iconName: "partly_cloudy_day"
        title: "Weather pill"
        subtitle: "Compact circular weather pill tile"
        active: MatusConfig.backgroundWidgets.weather.pill.enabled
        checked: MatusConfig.backgroundWidgets.weather.pill.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.weather.pill.enabled = !MatusConfig.backgroundWidgets.weather.pill.enabled
            MatusLogger.log("Set", "Weather pill enabled: " + MatusConfig.backgroundWidgets.weather.pill.enabled)
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.weather.pill.enabled
        first: false
        last: false
        interactive: false
        iconName: "blur_on"
        title: "Pill backdrop"
        subtitle: "Ambient glass reflection, frosted blur or solid Material surface"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.backdropModel
                currentIndex: root.pillBackdropIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.weather.pill.style = root.backdropModel[index].value
                    MatusLogger.log("Set", "Weather pill backdrop: " + root.backdropModel[index].value)
                }
            }
        ]
    }

    ColorPaletteGrid {
        visible: root.pillMaterialMode
        iconName: "palette"
        title: "Pill background"
        subtitle: "Matugen role for the pill surface"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.weather.pill.backgroundColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.weather.pill.backgroundColor = value
            MatusLogger.log("Set", "Weather pill background: " + value)
        }
    }

    ColorPaletteGrid {
        visible: root.pillMaterialMode
        last: false
        iconName: "palette"
        title: "Pill accent"
        subtitle: "Matugen role for the condition icon and temperature"
        model: Theming.singleRoles
        currentKey: MatusConfig.backgroundWidgets.weather.pill.accentColor
        onPicked: function (value) {
            MatusConfig.backgroundWidgets.weather.pill.accentColor = value
            MatusLogger.log("Set", "Weather pill accent: " + value)
        }
    }

    MatusSliderRow {
        visible: MatusConfig.backgroundWidgets.weather.pill.enabled
        first: false
        last: true
        iconName: "photo_size_select_large"
        title: "Widget scale"
        subtitle: "Scale size on desktop canvas"
        value: Math.round((MatusConfig.backgroundWidgets.weather.pill.scale ?? 1.0) * 100)
        minValue: 50
        maxValue: 200
        unit: "%"
        defaultValue: 100
        onSliderValueChanged: function (newValue) {
            MatusConfig.backgroundWidgets.weather.pill.scale = newValue / 100
            MatusLogger.log("Set", "Weather pill scale: " + newValue + "%")
        }
        onResetClicked: {
            MatusConfig.backgroundWidgets.weather.pill.scale = 1.0
            MatusLogger.log("Set", "Weather pill scale reset to 100%")
        }
    }
}
