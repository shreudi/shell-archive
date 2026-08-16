pragma ComponentBehavior: Bound

import QtQuick
import qs.Modules.Hub
import qs.Modules.Hub.Shared

// BarSubView exposes resetDropdowns() so Hub can clean up open split-button
// menus when the window closes, even if this sub-page is currently active.
HubPageBase {
    id: root

    required property HubState hubState

    // --- Functions ---
    function resetDropdowns() {
        barSettings.resetDropdowns();
    }

    // --- Bindings ---
    title: "Bar & Widgets"
    isSubPage: true

    BarSettings {
        id: barSettings

        width: parent.width
    }
}
