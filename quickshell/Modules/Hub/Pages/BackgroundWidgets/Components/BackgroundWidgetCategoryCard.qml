pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// Shared home category card (Hub home grid + edit-mode drawer): label beside
// a live representative preview fitted inside the right edge.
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
    // Hover/press nudge, settled cards only (animated via _hoverFactor under cascadeT)
    property real hoverScale: 1.02
    property real pressScale: 0.97
    property real _hoverFactor: 1.0

    readonly property color _surface: Theming.surfaceContainerLow

    signal activated

    function _syncHoverFactor() {
        _hoverFactor = cascadeT > 0.99 ? (cardArea.containsPress ? pressScale : cardArea.containsMouse ? hoverScale : 1.0) : 1.0
    }

    Layout.fillWidth: true
    implicitHeight: Math.round(148 * Theming.paddingMultiplier)
    radius: Math.round(26 * Theming.radiusMultiplier)
    color: Theming.withAlpha(card._surface, MatusConfig.appearance.layerTransparency)
    opacity: card.cascadeT
    scale: card.cascadeT * card._hoverFactor
    z: cardArea.containsMouse ? 2 : 0
    transform: Translate {
        y: (1.0 - card.cascadeT) * Math.round(17 * Theming.paddingMultiplier)
    }
    layer.enabled: card.cascadeT > 0.001 && card.cascadeT < 0.999
    layer.smooth: true

    onCascadeTChanged: card._syncHoverFactor()

    Behavior on _hoverFactor {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    Connections {
        function onContainsMouseChanged() {
            card._syncHoverFactor()
        }

        function onContainsPressChanged() {
            card._syncHoverFactor()
        }

        target: cardArea
    }

    // Rounded clipping for the preview (plain clip ignores radius)
    ClippingRectangle {
        anchors.fill: parent
        radius: card.radius
        color: "transparent"

        // Live representative preview, fitted inside the right edge
        BackgroundWidgetPreview {
            anchors.right: parent.right
            anchors.rightMargin: Math.round(12 * Theming.paddingMultiplier)
            anchors.verticalCenter: parent.verticalCenter
            width: Math.min(Math.round(parent.width * 0.58), Math.round(parent.height * 1.7))
            height: parent.height - Math.round(24 * Theming.paddingMultiplier)
            catalog: card.catalog
            entry: card.representativeEntry
            shapeName: card.shapeName
            previewActive: card.previewsLive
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
        onClicked: {
            MatusSoundService.playUi("ui-nav")
            card.activated()
        }
    }
}
