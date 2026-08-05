pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

HubView {
    id: root

    signal backRequested

    title: "Bar & Widgets"
    showBackButton: true

    onBackClicked: backRequested()

    function resetDropdowns() {
        barSettings.resetDropdowns();
    }

    BarSettings {
        id: barSettings

        width: parent.width
    }

    MatusDivider {}

    TraySettings {
        width: parent.width
    }

    MatusDivider {}

    WorkspaceSettings {
        width: parent.width
    }
}
