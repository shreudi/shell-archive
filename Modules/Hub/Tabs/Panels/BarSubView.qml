pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Hub

HubView {
    id: root

    signal backRequested

    function resetDropdowns() {
        barSettings.resetDropdowns();
    }

    title: "Bar & Widgets"
    showBackButton: true

    onBackClicked: backRequested()

    BarSettings {
        id: barSettings

        width: parent.width
    }
}
