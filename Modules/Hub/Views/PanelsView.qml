pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property int subViewIndex: 0

    function resetDropdowns() {
        barSubView.resetDropdowns();
    }

    color: "transparent"
    Layout.fillWidth: true
    Layout.fillHeight: true

    // Sub-view router: panels main landing page ↔ bar settings ↔ dock settings ↔ tray/workspace settings
    StackLayout {
        id: subViewStack

        anchors.fill: parent
        currentIndex: root.subViewIndex

        PanelsMainView {
            onBarSubViewRequested: root.subViewIndex = 1
            onDockSubViewRequested: root.subViewIndex = 2
            onTrayWorkspaceSubViewRequested: root.subViewIndex = 3
        }

        BarSubView {
            id: barSubView

            onBackRequested: root.subViewIndex = 0
        }

        DockSubView {
            onBackRequested: root.subViewIndex = 0
        }

        TrayWorkspaceSubView {
            onBackRequested: root.subViewIndex = 0
        }
    }
}
