pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Hub.Pages.BackgroundWidgets.Components as BWComponents

// Floating right-side widget catalog card reusing the Hub category grids and
// "Remove all widgets" action. Publishes its rect so canvas drops remove widgets.
Item {
    id: root

    // Animated reveal scalar driven by MatusEditMode.drawerProgress
    property real progress: 0.0

    readonly property var _geometry: MatusEditMode.viewport
    readonly property real _drawerWidth: _geometry ? _geometry.drawerWidth : 0
    readonly property real _drawerHeight: _geometry ? _geometry.drawerHeight : 0
    readonly property real _targetX: _geometry ? _geometry.drawerX : 0
    readonly property real _targetY: _geometry ? _geometry.drawerY : 0
    readonly property real _clampedProgress: Math.max(0.0, Math.min(1.0, root.progress))
    readonly property int _totalWidgets: MatusWidgetRegistry.entries.length
    readonly property int _activeWidgets: {
        var count = 0
        for (var i = 0; i < MatusWidgetRegistry.entries.length; i++) {
            if (MatusWidgetRegistry.isEnabled(MatusWidgetRegistry.entries[i].id))
                count++
        }
        return count
    }

    function _publishRect() {
        MatusEditMode.drawerRect = {
            x: root.x,
            y: root.y,
            width: root.width,
            height: root.height
        }
    }

    implicitWidth: root._drawerWidth
    implicitHeight: root._drawerHeight
    // Zero geometry while hidden so the chrome window mask contributes nothing
    width: root.visible ? implicitWidth : 0
    height: root.visible ? implicitHeight : 0
    x: Math.round(root._targetX + (1.0 - root._clampedProgress) * Math.round(48 * Theming.paddingMultiplier))
    y: root._targetY
    opacity: MatusEditMode.drawerOpen ? 1.0 : 0.0
    visible: opacity > 0.001

    onXChanged: root._publishRect()
    onYChanged: root._publishRect()
    onWidthChanged: root._publishRect()
    onHeightChanged: root._publishRect()
    Component.onCompleted: root._publishRect()

    Connections {
        function onConfirmOpenChanged() {
            MatusEditMode.confirmOpen = catalog.confirmOpen
        }

        target: catalog
    }

    Behavior on opacity {
        MatusAnim {
            type: MatusAnim.FastEffects
        }
    }

    // Floating card shadow (matches CardPoster)
    RectangularShadow {
        anchors.fill: parent
        radius: Math.round(28 * Theming.radiusMultiplier)
        color: Theming.withAlpha(Theming.shadow, 0.45 * root.opacity)
        blur: Math.round(30 * root.opacity)
        spread: Math.round(10 * root.opacity)
        visible: MatusConfig.appearance.shadowsEnabled && root.opacity > 0.05
    }

    // Floating drawer surface
    Rectangle {
        anchors.fill: parent
        radius: Theming.radiusLg
        color: Theming.shellSurface
    }

    Item {
        anchors.fill: parent
        anchors.margins: Math.round(14 * Theming.paddingMultiplier)
        visible: MatusEditMode.drawerSection === "widgets"

        // Drawer header
        Row {
            id: drawerHeader

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Math.round(10 * Theming.spacingMultiplier)

            MatusIcon {
                anchors.verticalCenter: parent.verticalCenter
                text: "widgets"
                font.pixelSize: Theming.iconSizeLg
                color: Theming.primary
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                spacing: Math.round(1 * Theming.spacingMultiplier)

                MatusText {
                    text: "Widgets"
                    size: Theming.fontSizeLarger
                    weight: MatusText.Weight.DemiBold
                    color: Theming.surfaceOn
                }

                MatusText {
                    text: root._totalWidgets + " widgets available · " + root._activeWidgets + " on desktop"
                    size: Theming.fontSizeSmaller
                    color: Theming.surfaceVariantOn
                }
            }
        }

        // Scrollable Hub category grids + Remove all widgets
        MatusFadeFlickable {
            id: catalogFlick

            anchors.top: drawerHeader.bottom
            anchors.topMargin: Math.round(12 * Theming.spacingMultiplier)
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            contentWidth: width
            contentHeight: catalog.implicitHeight + Math.round(8 * Theming.paddingMultiplier)
            boundsBehavior: Flickable.StopAtBounds

            BWComponents.BackgroundWidgetsCatalog {
                id: catalog

                x: Math.round(2 * Theming.paddingMultiplier)
                y: Math.round(2 * Theming.paddingMultiplier)
                width: Math.max(0, catalogFlick.width - Math.round(10 * Theming.paddingMultiplier))
                columns: 2
                onOpenWidgetSettings: id => MatusEditMode.openWidgetSettings(id, {
                        x: root._targetX,
                        y: root._targetY,
                        width: root._drawerWidth,
                        height: root._drawerHeight
                    })
            }

            ScrollBar.vertical: MatusScrollBar {
                thickness: Theming.spacingMd
                flickable: catalogFlick
            }
        }
    }

    // Custom edit menu placeholder for non-widget sections
    EditSectionPlaceholder {
        anchors.fill: parent
        anchors.margins: Math.round(14 * Theming.paddingMultiplier)
        visible: MatusEditMode.drawerSection !== "widgets"
        section: MatusEditMode.drawerSection
    }
}
