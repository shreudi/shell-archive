pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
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
    // Entrance cascade scalar (drawer page transitions); 1 = settled
    property real cascadeT: 1.0

    readonly property color _surface: Theming.surfaceContainerLow

    signal activated

    Layout.fillWidth: true
    implicitHeight: Math.round(148 * Theming.paddingMultiplier)
    radius: Math.round(26 * Theming.radiusMultiplier)
    color: Theming.withAlpha(card._surface, MatusConfig.appearance.layerTransparency)
    opacity: card.cascadeT
    scale: card.cascadeT
    transform: Translate {
        y: (1.0 - card.cascadeT) * Math.round(17 * Theming.paddingMultiplier)
    }
    layer.enabled: card.cascadeT > 0.001 && card.cascadeT < 0.999
    layer.smooth: true

    // Rounded clipping for the bleed preview (plain clip ignores radius)
    ClippingRectangle {
        anchors.fill: parent
        radius: card.radius
        color: "transparent"

        // Live representative preview bleeding off the right edge, masked by
        // horizontal + bottom fades into the card surface (opaque card bg
        // underneath, so fading to transparent melts the preview in).
        // Two nested mask hosts: a mask gradient is single-axis.
        Item {
            anchors.fill: parent
            layer.enabled: card.previewsLive
            layer.effect: MultiEffect {
                maskEnabled: true
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
                maskSource: fadeMaskH

                Rectangle {
                    id: fadeMaskH

                    anchors.fill: parent
                    visible: false
                    layer.enabled: true
                    gradient: Gradient {
                        orientation: Gradient.Horizontal

                        // MatusFadeEffect-style profile, softened: near-0 at
                        // the left edge, fully opaque between the fade bands,
                        // softened at the right (bleed-off) edge
                        GradientStop {
                            position: 0.0
                            color: Qt.rgba(0.0, 0.0, 0.0, 0.22)
                        }
                        GradientStop {
                            position: 0.52
                            color: Qt.rgba(0.0, 0.0, 0.0, 1.0)
                        }
                        GradientStop {
                            position: 0.86
                            color: Qt.rgba(0.0, 0.0, 0.0, 1.0)
                        }
                        GradientStop {
                            position: 1.0
                            color: Qt.rgba(0.0, 0.0, 0.0, 0.3)
                        }
                    }
                }
            }

            Item {
                anchors.fill: parent
                layer.enabled: card.previewsLive
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskThresholdMin: 0.5
                    maskSpreadAtMin: 1.0
                    maskSource: fadeMaskV

                    Rectangle {
                        id: fadeMaskV

                        anchors.fill: parent
                        visible: false
                        layer.enabled: true
                        gradient: Gradient {
                            // Bottom fade only; opaque through the top
                            GradientStop {
                                position: 0.0
                                color: Qt.rgba(0.0, 0.0, 0.0, 1.0)
                            }
                            GradientStop {
                                position: 0.74
                                color: Qt.rgba(0.0, 0.0, 0.0, 1.0)
                            }
                            GradientStop {
                                position: 1.0
                                color: Qt.rgba(0.0, 0.0, 0.0, 0.3)
                            }
                        }
                    }
                }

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
            }
        }
    }

    // Hover state layer
    Rectangle {
        anchors.fill: parent
        radius: card.radius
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
