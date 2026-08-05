pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root

    property int subViewIndex: 0

    color: "transparent"
    Layout.fillWidth: true
    Layout.fillHeight: true

    // Sub-view router: services main landing page ↔ night light settings ↔ idle settings
    StackLayout {
        id: subViewStack

        anchors.fill: parent
        currentIndex: root.subViewIndex

        ServicesMainView {
            onNightLightSubViewRequested: root.subViewIndex = 1
            onIdleSubViewRequested: root.subViewIndex = 2
        }

        NightLightSubView {
            onBackRequested: root.subViewIndex = 0
        }

        IdleSubView {
            onBackRequested: root.subViewIndex = 0
        }
    }
}
