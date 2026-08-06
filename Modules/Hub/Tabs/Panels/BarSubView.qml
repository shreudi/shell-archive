pragma ComponentBehavior: Bound

import QtQuick
import qs.Modules.Hub

HubView {
    id: root

    property var overlay: null

    signal backRequested

    function resetDropdowns() {
        barSettings.resetDropdowns();
    }

    title: "Bar & Widgets"
    showBackButton: true

    onBackClicked: backRequested()

    BarSettings {
        id: barSettings

        overlay: root.overlay
        width: parent.width
    }
}
