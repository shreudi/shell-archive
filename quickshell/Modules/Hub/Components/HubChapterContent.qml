pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Modules.Hub

// HubChapterContent — Right-hand content area of the Two-Column Chapter view.
// Houses the incubated page stack (Overview or active Subpage) via HubPages.
Item {
    id: root

    // --- Public API ---
    required property HubState hubState
    readonly property alias currentItem: pagesHost.currentItem

    // --- Child Objects ---
    HubPages {
        id: pagesHost

        anchors.fill: parent
        hubState: root.hubState
    }
}
