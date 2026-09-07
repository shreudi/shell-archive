pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// Bottom cap of a CC device list: closes the rounded container when the
// active row's full-pill radius would float without a bottom closure, and
// doubles as the "no results" placeholder when the list is empty. The caller
// binds `visible` and provides the message via `text`.
Rectangle {
    id: root

    // --- Public API ---
    property string text: ""

    // --- Layout & Geometry ---
    width: parent ? parent.width : 0
    height: visible ? 50 * Theming.paddingMultiplier : 0
    color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.layerTransparency)
    topLeftRadius: Theming.radiusSm
    topRightRadius: Theming.radiusSm
    bottomLeftRadius: height / 2
    bottomRightRadius: height / 2

    Text {
        anchors.centerIn: parent
        text: root.text
        color: Theming.surfaceVariantOn
        font.family: Theming.fontFamily
        font.pixelSize: Theming.fontSizeSmaller
        opacity: Theming.opacityHint
    }
}
