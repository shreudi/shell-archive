pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations

// Dynamic connected rectangle for notification cards
// Corner radii smoothly interpolate between radiusTrack and radiusLg based on topFree and bottomFree edge freedom.
Rectangle {
    id: root

    // --- Public API ---
    property real topFree: 1.0
    property real bottomFree: 1.0
    property bool isCritical: false
    property color customColor: Qt.rgba(0, 0, 0, 0)

    // --- Bindings ---
    color: customColor.a > 0 ? customColor : (isCritical ? Theming.errorContainer : Theming.surfaceContainerHigh)

    topLeftRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * root.topFree
    topRightRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * root.topFree
    bottomLeftRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * root.bottomFree
    bottomRightRadius: Theming.radiusTrack + (Theming.radiusLg - Theming.radiusTrack) * root.bottomFree
}
