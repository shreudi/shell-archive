pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// User card settings — shared preset for every size variant.
HubPageBase {
    id: root

    // --- Models ---

    readonly property var styleModel: [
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

    // --- Index helpers ---

    function styleIndex() {
        var s = MatusConfig.backgroundWidgets.usercard.style || "material"
        for (let i = 0; i < styleModel.length; i++) {
            if (styleModel[i].value === s)
                return i
        }
        return 1
    }

    // --- Bindings ---
    title: "User Card Settings"
    isSubPage: true

    // --- Rows ---

    HubSectionHeader {
        first: true
        text: "User Card"
    }

    MatusConnectedRow {
        interactive: false
        iconName: "category"
        title: "Preset"
        subtitle: "Ambient glass reflection or solid Material surface"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.styleModel
                currentIndex: root.styleIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.usercard.style = root.styleModel[index].value
                    MatusLogger.log("Set", "Usercard preset: " + root.styleModel[index].value)
                }
            }
        ]
    }
}
