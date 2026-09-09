pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Visual

// Stub dashboard view: marks an unbuilt nav destination. Publishes an
// explicit footprint (base size scaled by paddingMultiplier) so each view
// drives the popout's dynamic resize on its own.
Rectangle {
    id: root

    // --- Public API ---
    property string icon: "event"
    property string title: "Coming soon"
    property int baseWidth: 360
    property int baseHeight: 300

    // --- Layout & Geometry ---
    implicitWidth: Math.round(baseWidth * Theming.paddingMultiplier)
    implicitHeight: Math.round(baseHeight * Theming.paddingMultiplier)
    radius: Theming.radiusLg
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

    // Centered icon + title
    Column {
        anchors.centerIn: parent
        spacing: Theming.spacingMd

        MatusIcon {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.icon
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            font.pixelSize: Theming.iconSizeXXl
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.title
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
        }
    }
}
