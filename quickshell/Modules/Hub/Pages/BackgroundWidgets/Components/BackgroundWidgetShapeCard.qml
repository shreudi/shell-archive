pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual

// Shared material-shape catalog card (Hub Images section + drawer subpage):
// silhouette preview, tap pins a new custom image in that shape.
Rectangle {
    id: card

    property string shapeValue: ""
    property string shapeText: ""
    property int count: 0
    property var catalog: null
    property bool previewsLive: false
    // Entrance cascade scalar (drawer page transitions); 1 = settled
    property real cascadeT: 1.0

    signal addRequested
    signal settingsRequested

    Layout.fillWidth: true
    implicitHeight: Math.round(182 * Theming.paddingMultiplier)
    radius: Math.round(26 * Theming.radiusMultiplier)
    color: Theming.withAlpha(Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)
    opacity: card.cascadeT
    scale: card.cascadeT
    transform: Translate {
        y: (1.0 - card.cascadeT) * Math.round(17 * Theming.paddingMultiplier)
    }
    layer.enabled: card.cascadeT > 0.001 && card.cascadeT < 0.999
    layer.smooth: true

    // Rounded clipping for the hover layer and preview well (plain clip ignores radius)
    ClippingRectangle {
        anchors.fill: parent
        radius: card.radius
        color: "transparent"

        // Click surface under the tune button; pins a new image in this shape
        MouseArea {
            id: cardArea

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: card.addRequested()
        }

        // Hover state layer
        Rectangle {
            anchors.fill: parent
            color: cardArea.containsMouse ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover) : "transparent"
        }

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            // Shape silhouette well
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(128 * Theming.paddingMultiplier)
                color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

                BackgroundWidgetPreview {
                    anchors.fill: parent
                    anchors.margins: Math.round(12 * Theming.paddingMultiplier)
                    catalog: card.catalog
                    shapeName: card.shapeValue
                    previewActive: card.previewsLive
                }
            }

            // Name, pinned count and tune button
            Item {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(54 * Theming.paddingMultiplier)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(16 * Theming.paddingMultiplier)
                    anchors.rightMargin: Math.round(8 * Theming.paddingMultiplier)
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: Math.round(1 * Theming.spacingMultiplier)

                        MatusText {
                            Layout.fillWidth: true
                            text: card.shapeText
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Medium
                            color: Theming.surfaceOn
                            elide: Text.ElideRight
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: card.count > 0 ? (card.count + " pinned") : "Tap to add"
                            size: Theming.fontSizeSmaller
                            color: Theming.surfaceVariantOn
                            elide: Text.ElideRight
                        }
                    }

                    MatusIconButton {
                        Layout.alignment: Qt.AlignVCenter
                        iconName: "tune"
                        buttonSize: Theming.iconCircleSize
                        iconSize: Theming.iconSizeSm
                        bgColor: card.count > 0 ? Theming.primary : Theming.surfaceContainerHighest
                        iconColor: card.count > 0 ? Theming.primaryOn : Theming.surfaceOn
                        restShape: MaterialShape.Shape.Circle
                        morphShape: MaterialShape.Shape.Cookie9Sided
                        onClicked: card.settingsRequested()
                    }
                }
            }
        }
    }
}
