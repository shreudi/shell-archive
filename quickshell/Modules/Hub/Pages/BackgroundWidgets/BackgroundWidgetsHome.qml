pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Modules.Hub.Components
import qs.Modules.Hub.Pages.BackgroundWidgets.Components as BWComponents

HubPageBase {
    id: root

    title: "Background Widgets"

    BWComponents.BackgroundWidgetsGeneral {
        Layout.fillWidth: true
    }

    // Widget Categories section
    HubSectionHeader {
        text: "Widget Categories"
    }

    BWComponents.BackgroundWidgetsCatalog {
        Layout.fillWidth: true
        onOpenWidgetSettings: (_, subPageIdx) => root.hubState.openSubPage(subPageIdx)
    }
}
