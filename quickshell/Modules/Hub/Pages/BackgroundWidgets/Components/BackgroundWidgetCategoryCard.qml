pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Components.Visual

// Shared home category card (Hub home grid + edit-mode drawer): label over a
// live representative preview bleeding off the right edge.
Rectangle {
    id: card

    property string categoryName: ""
    property int itemCount: 0
    property var representativeEntry: null
    property string shapeName: ""
    property var catalog: null
    property bool previewsLive: false

    signal activated

    Layout.fillWidth: true
    implicitHeight: Math.round(148 * Theming.paddingMultiplier)
    radius: Math.round(26 * Theming.radiusMultiplier)
    color: Theming.withAlpha(Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)

    // Rounded clipping for the bleed preview (plain clip ignores radius)
    ClippingRectangle {
        anchors.fill: parent
        radius: card.radius
        color: "transparent"

        // Live representative preview bleeding off the right edge
        BackgroundWidgetPreview {
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: parent.right
            width: Math.round(parent.width * 0.66)
            bleed: true
            catalog: card.catalog
            entry: card.representativeEntry
            shapeName: card.shapeName
            previewActive: card.previewsLive
        }

        // Legibility scrim under the label
        Rectangle {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            width: Math.round(parent.width * 0.62)
            color: "transparent"

            gradient: Gradient {
                orientation: Gradient.Horizontal

                GradientStop {
                    position: 0.0
                    color: Theming.withAlpha(Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)
                }

                GradientStop {
                    position: 1.0
                    color: "transparent"
                }
            }
        }

        // Hover state layer
        Rectangle {
            anchors.fill: parent
            color: cardArea.containsMouse ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover) : "transparent"
        }

        ColumnLayout {
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            anchors.leftMargin: Math.round(18 * Theming.paddingMultiplier)
            anchors.bottomMargin: Math.round(16 * Theming.paddingMultiplier)
            spacing: Math.round(2 * Theming.spacingMultiplier)

            MatusText {
                text: card.categoryName
                size: Theming.fontSizeLarger
                weight: MatusText.Weight.Medium
                color: Theming.surfaceOn
            }

            MatusText {
                text: card.itemCount + (card.itemCount === 1 ? " widget" : " widgets")
                size: Theming.fontSizeSmaller
                color: Theming.surfaceVariantOn
            }
        }

        MouseArea {
            id: cardArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: card.activated()
        }
    }
}
