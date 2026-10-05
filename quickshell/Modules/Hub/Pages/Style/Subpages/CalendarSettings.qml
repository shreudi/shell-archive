pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// Calendar settings — enable toggle and card size selector. Inline section of
// BackgroundWidgetsSettings (not a sub-page).
Column {
    id: root

    // --- Models ---

    readonly property var sizeModel: [
        {
            "text": "1×1",
            "value": "1x1"
        },
        {
            "text": "1×2",
            "value": "1x2"
        },
        {
            "text": "2×2",
            "value": "2x2"
        },
        {
            "text": "2×3",
            "value": "2x3"
        }
    ]

    // --- Index helpers ---

    function sizeIndex() {
        var s = MatusConfig.backgroundWidgets.calendar.sizeMode;
        for (let i = 0; i < sizeModel.length; i++) {
            if (sizeModel[i].value === s)
                return i;
        }
        return 2;
    }

    // --- Bindings ---

    Layout.fillWidth: true
    spacing: Math.round(2 * Theming.spacingMultiplier)

    // --- Rows ---

    HubSectionHeader {
        first: false
        text: "Calendar"
    }

    MatusToggleRow {
        first: true
        last: !MatusConfig.backgroundWidgets.calendar.enabled
        iconName: "calendar_month"
        title: "Calendar"
        subtitle: "Month grid widget on the desktop"
        active: MatusConfig.backgroundWidgets.calendar.enabled
        checked: MatusConfig.backgroundWidgets.calendar.enabled
        onToggled: {
            MatusConfig.backgroundWidgets.calendar.enabled = !MatusConfig.backgroundWidgets.calendar.enabled;
            MatusLogger.log("Set", "Calendar enabled: " + MatusConfig.backgroundWidgets.calendar.enabled);
        }
    }

    MatusConnectedRow {
        visible: MatusConfig.backgroundWidgets.calendar.enabled
        first: false
        last: true
        interactive: false
        iconName: "dashboard"
        title: "Card size"
        subtitle: "Tile, strip, grid, or hero layout"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.sizeModel
                currentIndex: root.sizeIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.calendar.sizeMode = root.sizeModel[index].value;
                    MatusLogger.log("Set", "Calendar size: " + root.sizeModel[index].value);
                }
            }
        ]
    }
}
