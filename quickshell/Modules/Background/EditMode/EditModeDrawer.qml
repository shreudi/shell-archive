pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Visual
import qs.Modules.Hub.Pages.BackgroundWidgets.Components as BWComponents

// Floating left-side widget catalog card reusing the Hub category grids and
// "Remove all widgets" action.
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

    function _openFullSettings(section) {
        MatusEditMode.closeEditMode()
        if (section === "wallpaper") {
            MatusOverlays.toggleWallpaperPicker()
            return
        }
        var chapterIdx = 1
        if (section === "bar")
            chapterIdx = 2
        else if (section === "dock")
            chapterIdx = 3
        else if (section === "style")
            chapterIdx = 0
        MatusOverlays.toggleHubChapter(chapterIdx, -1)
    }

    implicitWidth: root._drawerWidth
    implicitHeight: root._drawerHeight
    // Zero geometry while hidden so the chrome window mask contributes nothing
    width: root.visible ? implicitWidth : 0
    height: root.visible ? implicitHeight : 0
    // Slide in from fully offscreen left on the same drawerProgress scalar as
    // the card shift; clamped so the overshoot tail settles at the target
    // instead of overlapping the card (the card overshoots right, away from it).
    // Opacity tracks the same scalar so fade, slide, and card stay one motion.
    x: Math.round(root._targetX - (1.0 - root._clampedProgress) * (root._targetX + root._drawerWidth))
    y: root._targetY
    opacity: root._clampedProgress
    visible: opacity > 0.001

    Connections {
        function onConfirmOpenChanged() {
            MatusEditMode.confirmOpen = catalog.confirmOpen
        }

        target: catalog
    }

    // Floating card shadow (matches CardPoster)
    RectangularShadow {
        anchors.fill: parent
        radius: MatusEditMode.cardRadius
        color: Theming.withAlpha(Theming.shadow, Theming.modalShadowOpacity * root.opacity)
        blur: Math.round(30 * Theming.paddingMultiplier * root.opacity)
        spread: Math.round(10 * Theming.paddingMultiplier * root.opacity)
        visible: MatusConfig.appearance.shadowsEnabled && root.opacity > 0.05
    }

    // Floating drawer surface
    Rectangle {
        anchors.fill: parent
        radius: MatusEditMode.cardRadius
        color: Theming.shellSurface
    }

    Item {
        anchors.fill: parent
        anchors.margins: Math.round(14 * Theming.paddingMultiplier)
        visible: MatusEditMode.drawerSection === "widgets"

        // Drawer header
        RowLayout {
            id: drawerHeader

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: Math.round(10 * Theming.spacingMultiplier)

            MatusIcon {
                Layout.alignment: Qt.AlignVCenter
                text: "widgets"
                font.pixelSize: Theming.iconSizeLg
                color: Theming.primary
            }

            Column {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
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

            // Open full Background Widgets chapter in Hub and exit edit mode
            MatusButton {
                Layout.alignment: Qt.AlignVCenter
                size: MatusButton.Size.S
                iconName: "open_in_new"
                text: "Full settings"
                customColor: Theming.primaryContainer
                customTextColor: Theming.primaryContainerOn
                onClicked: root._openFullSettings("widgets")
            }
        }

        // Elevated Tier-2 container well separating catalog rows from shellSurface
        Rectangle {
            anchors.top: drawerHeader.bottom
            anchors.topMargin: Math.round(12 * Theming.spacingMultiplier)
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            radius: Theming.radiusLg
            color: Theming.withAlpha(Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)
            clip: true

            // Scrollable global controls, Hub category grids, and Remove all widgets
            MatusFadeFlickable {
                id: catalogFlick

                anchors.fill: parent
                anchors.margins: Math.round(8 * Theming.paddingMultiplier)
                contentWidth: width
                contentHeight: drawerContentCol.implicitHeight + Math.round(8 * Theming.paddingMultiplier)
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: drawerContentCol

                    x: Math.round(2 * Theming.paddingMultiplier)
                    y: Math.round(2 * Theming.paddingMultiplier)
                    width: Math.max(0, catalogFlick.width - Math.round(10 * Theming.paddingMultiplier))
                    spacing: Math.round(10 * Theming.spacingMultiplier)

                    BWComponents.BackgroundWidgetsGeneral {
                        Layout.fillWidth: true
                    }

                    BWComponents.BackgroundWidgetsCatalog {
                        id: catalog

                        Layout.fillWidth: true
                        onOpenWidgetSettings: id => MatusEditMode.openWidgetSettings(id, {
                                x: root._targetX,
                                y: root._targetY,
                                width: root._drawerWidth,
                                height: root._drawerHeight
                            })
                    }
                }

                ScrollBar.vertical: MatusScrollBar {
                    thickness: Theming.spacingMd
                    flickable: catalogFlick
                }
            }
        }
    }

    // Custom edit menu placeholder for non-widget sections
    EditSectionPlaceholder {
        anchors.fill: parent
        anchors.margins: Math.round(14 * Theming.paddingMultiplier)
        visible: MatusEditMode.drawerSection !== "widgets"
        section: MatusEditMode.drawerSection
        onOpenFullSettings: root._openFullSettings(MatusEditMode.drawerSection)
    }
}
