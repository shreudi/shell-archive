pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

HubView {
    id: root

    signal backRequested

    title: "Idle Settings"
    showBackButton: true

    onBackClicked: backRequested()

    IdleSettings {
        width: parent.width
    }
}
