pragma ComponentBehavior: Bound

import QtQuick
import Quickshell

Item {
    id: root

    property var barWindowRef: null

    LazyLoader {
        loading: true

        OsdContent {
            barWindowRef: root.barWindowRef
        }
    }
}
