pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Buttons
import qs.Components.Rows
import qs.Modules.Hub.Components

// Todo settings — shared preset for every size variant.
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
        var s = MatusConfig.backgroundWidgets.todo.style || "material"
        for (let i = 0; i < styleModel.length; i++) {
            if (styleModel[i].value === s)
                return i
        }
        return 1
    }

    // --- Bindings ---
    title: "Todo Checklist Settings"
    isSubPage: true

    // --- Rows ---

    HubSectionHeader {
        first: true
        text: "To-Do Checklist"
    }

    MatusConnectedRow {
        interactive: false
        iconName: "category"
        title: "Preset"
        subtitle: "Ambient glass, solid Material, or liquid frosted blur"
        active: true

        rightChildren: [
            MatusConnectedButton {
                model: root.styleModel
                currentIndex: root.styleIndex()
                onSelected: function (index) {
                    MatusConfig.backgroundWidgets.todo.style = root.styleModel[index].value
                    MatusLogger.log("Set", "Todo preset: " + root.styleModel[index].value)
                }
            }
        ]
    }
}
