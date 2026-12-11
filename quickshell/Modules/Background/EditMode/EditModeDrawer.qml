pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Inputs
import qs.Components.Overlays
import qs.Components.Rows
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub.Pages.BackgroundWidgets.Components as BWComponents

// Floating left-side widget catalog card: home page of category cards with live
// preview bleed, subpage per category with live widget previews, and search.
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

    // Page state: "" = home, otherwise the open category name
    property string _category: ""
    property string _query: ""
    readonly property bool _onSubpage: root._category !== ""
    readonly property bool _searching: root._query.trim() !== ""
    property real _pageT: 0.0

    readonly property var _categories: {
        var out = []
        var seen = {}
        for (var i = 0; i < MatusWidgetRegistry.entries.length; i++) {
            var cat = MatusWidgetRegistry.entries[i].category
            if (!seen[cat]) {
                seen[cat] = true
                out.push({
                    "name": cat,
                    "icon": widgetCatalog.categoryIcon(cat)
                })
            }
        }
        return out
    }

    readonly property var _results: {
        var q = root._query.trim().toLowerCase()
        var out = []
        if (q === "")
            return out
        for (var i = 0; i < MatusWidgetRegistry.entries.length; i++) {
            var e = MatusWidgetRegistry.entries[i]
            if (e.id === "customImage")
                continue
            if (e.name.toLowerCase().indexOf(q) !== -1 || e.category.toLowerCase().indexOf(q) !== -1)
                out.push(e)
        }
        return out
    }

    function _entriesForCategory(category) {
        var out = []
        for (var i = 0; i < MatusWidgetRegistry.entries.length; i++) {
            if (MatusWidgetRegistry.entries[i].category === category && MatusWidgetRegistry.entries[i].id !== "customImage")
                out.push(MatusWidgetRegistry.entries[i])
        }
        return out
    }

    function _shapeCount(shape) {
        var count = 0
        var images = MatusConfig.backgroundWidgets.customImage.images || []
        for (var i = 0; i < images.length; i++) {
            if ((images[i].shape || "Rounded") === shape)
                count++
        }
        return count
    }

    function _openSettings(id) {
        MatusEditMode.openWidgetSettings(id, {
            x: root._targetX,
            y: root._targetY,
            width: root._drawerWidth,
            height: root._drawerHeight
        })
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

    on_OnSubpageChanged: root._pageT = root._onSubpage ? 1.0 : 0.0

    onVisibleChanged: {
        if (!visible) {
            root._category = ""
            root._query = ""
            searchField.text = ""
        }
    }

    Behavior on _pageT {
        MatusAnim {
            type: MatusAnim.DefaultSpatial
        }
    }

    Connections {
        function onActiveChanged() {
            if (!MatusEditMode.active && removeAllPopup.isOpen)
                removeAllPopup.close()
        }

        function onCancelConfirmRequested() {
            if (removeAllPopup.isOpen)
                removeAllPopup.close()
        }

        function onDrawerSectionChanged() {
            if (MatusEditMode.drawerSection !== "widgets") {
                root._category = ""
                root._query = ""
                searchField.text = ""
            }
        }

        target: MatusEditMode
    }

    Connections {
        function onIsOpenChanged() {
            MatusEditMode.confirmOpen = removeAllPopup.isOpen
        }

        target: removeAllPopup
    }

    BWComponents.BackgroundWidgetPreviewCatalog {
        id: widgetCatalog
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

        ColumnLayout {
            anchors.fill: parent
            spacing: Math.round(10 * Theming.spacingMultiplier)

            // Drawer header: back button on subpages, title, full-settings shortcut
            RowLayout {
                Layout.fillWidth: true
                spacing: Math.round(10 * Theming.spacingMultiplier)

                MatusIconButton {
                    visible: root._onSubpage
                    Layout.alignment: Qt.AlignVCenter
                    iconName: "arrow_back"
                    buttonSize: Theming.iconCircleSize
                    iconSize: Theming.iconSizeSm
                    restShape: MaterialShape.Shape.Circle
                    morphShape: MaterialShape.Shape.Cookie9Sided
                    onClicked: root._category = ""
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: Math.round(1 * Theming.spacingMultiplier)

                    MatusText {
                        text: root._onSubpage ? root._category : "Widgets"
                        size: Theming.fontSizeLarger
                        weight: MatusText.Weight.DemiBold
                        color: Theming.surfaceOn
                    }

                    MatusText {
                        text: root._onSubpage ? ((root._category === "Images" ? MatusWidgetRegistry.imageShapes.length : root._entriesForCategory(root._category).length) + " widgets") : (root._totalWidgets + " widgets available · " + root._activeWidgets + " on desktop")
                        size: Theming.fontSizeSmaller
                        color: Theming.surfaceVariantOn
                    }
                }

                // Open full Background Widgets chapter in Hub and exit edit mode
                MatusIconButton {
                    Layout.alignment: Qt.AlignVCenter
                    iconName: "open_in_new"
                    buttonSize: Theming.iconCircleSize
                    iconSize: Theming.iconSizeSm
                    restShape: MaterialShape.Shape.Circle
                    morphShape: MaterialShape.Shape.Cookie9Sided
                    onClicked: root._openFullSettings("widgets")
                }
            }

            // Search pill (home only)
            Rectangle {
                Layout.fillWidth: true
                visible: !root._onSubpage
                Layout.preferredHeight: Theming.rowHeightSlim
                radius: height / 2
                color: Theming.withAlpha(Theming.primaryContainer, MatusConfig.appearance.layerTransparency)

                StyledTextInput {
                    id: searchField

                    anchors.fill: parent
                    iconName: "search"
                    showUnfocusedBorder: false
                    radius: height / 2
                    placeholderText: "Search widgets"
                    onTextEdited: text => root._query = text
                }

                // Clear search
                MatusIconButton {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.rightMargin: Math.round(6 * Theming.paddingMultiplier)
                    visible: root._searching
                    iconName: "close"
                    buttonSize: Math.round(28 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    restShape: MaterialShape.Shape.Circle
                    morphShape: MaterialShape.Shape.Cookie9Sided
                    onClicked: {
                        searchField.text = ""
                        root._query = ""
                    }
                }
            }

            // Two pages sliding over each other: home categories, category subpage
            Item {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true

                // Home page: category cards / search results / global controls
                Item {
                    width: parent.width
                    height: parent.height
                    x: -root._pageT * width * 0.25
                    opacity: 1.0 - root._pageT * 0.85
                    visible: root._pageT < 0.98

                    MatusFadeFlickable {
                        id: homeFlick

                        anchors.fill: parent
                        contentWidth: width
                        contentHeight: homeCol.implicitHeight + Math.round(8 * Theming.paddingMultiplier)
                        boundsBehavior: Flickable.StopAtBounds

                        ColumnLayout {
                            id: homeCol

                            x: Math.round(2 * Theming.paddingMultiplier)
                            y: Math.round(2 * Theming.paddingMultiplier)
                            width: Math.max(0, homeFlick.width - Math.round(10 * Theming.paddingMultiplier))
                            spacing: Math.round(12 * Theming.spacingMultiplier)

                            // Category cards with live preview bleed
                            Repeater {
                                model: root._searching ? [] : root._categories

                                delegate: CategoryCard {
                                    required property var modelData

                                    categoryName: modelData.name
                                    itemCount: modelData.name === "Images" ? MatusWidgetRegistry.imageShapes.length : root._entriesForCategory(modelData.name).length
                                    representativeEntry: modelData.name === "Images" ? null : MatusWidgetRegistry.get(widgetCatalog.representative(modelData.name))
                                    shapeName: modelData.name === "Images" ? "Diamond" : ""
                                    catalog: widgetCatalog
                                    previewsLive: root.visible && root._pageT < 0.95
                                    onActivated: root._category = categoryName
                                }
                            }

                            // Flat search results
                            Repeater {
                                model: root._searching ? root._results : []

                                delegate: BWComponents.BackgroundWidgetCard {
                                    required property var modelData

                                    entry: modelData
                                    catalog: widgetCatalog
                                    previewsLive: root.visible && root._pageT < 0.95
                                    onToggleRequested: MatusEditMode.toggleWidget(entry.id)
                                    onSettingsRequested: root._openSettings(entry.id)
                                }
                            }

                            // Empty search state
                            Item {
                                visible: root._searching && root._results.length === 0
                                Layout.fillWidth: true
                                Layout.preferredHeight: Math.round(150 * Theming.paddingMultiplier)

                                Column {
                                    anchors.centerIn: parent
                                    spacing: Math.round(8 * Theming.spacingMultiplier)

                                    MatusIcon {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "search_off"
                                        font.pixelSize: Theming.iconSizeLg
                                        color: Theming.surfaceVariantOn
                                    }

                                    MatusText {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "No widgets match \"" + root._query.trim() + "\""
                                        size: Theming.fontSizeNormal
                                        weight: MatusText.Weight.Medium
                                        color: Theming.surfaceOn
                                    }

                                    MatusText {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        text: "Try a different search"
                                        size: Theming.fontSizeSmaller
                                        color: Theming.surfaceVariantOn
                                    }
                                }
                            }

                            // Global controls
                            MatusText {
                                visible: !root._searching
                                Layout.fillWidth: true
                                Layout.leftMargin: Math.round(4 * Theming.paddingMultiplier)
                                text: "Global controls"
                                size: Theming.fontSizeSmaller
                                weight: MatusText.Weight.Medium
                                color: Theming.surfaceVariantOn
                            }

                            BWComponents.BackgroundWidgetsGeneral {
                                visible: !root._searching
                                Layout.fillWidth: true
                            }

                            // Remove all widgets
                            MatusConnectedRow {
                                visible: !root._searching
                                Layout.fillWidth: true
                                last: true
                                interactive: false
                                active: true
                                iconName: "layers_clear"
                                title: "Remove all widgets"
                                subtitle: "Fully clears the desktop canvas for a clean slate. Re-add widgets individually at any time."

                                rightChildren: [
                                    MatusConnectedButton {
                                        model: [
                                            {
                                                "text": "Remove all"
                                            }
                                        ]
                                        currentIndex: -1
                                        onSelected: removeAllPopup.show()
                                    }
                                ]
                            }
                        }

                        ScrollBar.vertical: MatusScrollBar {
                            thickness: Theming.spacingMd
                            flickable: homeFlick
                        }
                    }
                }

                // Subpage: every widget in the open category with a live preview
                Item {
                    width: parent.width
                    height: parent.height
                    x: (1.0 - root._pageT) * width
                    opacity: root._pageT
                    visible: root._pageT > 0.02

                    MatusFadeFlickable {
                        id: subFlick

                        anchors.fill: parent
                        contentWidth: width
                        contentHeight: subCol.implicitHeight + Math.round(8 * Theming.paddingMultiplier)
                        boundsBehavior: Flickable.StopAtBounds

                        ColumnLayout {
                            id: subCol

                            x: Math.round(2 * Theming.paddingMultiplier)
                            y: Math.round(2 * Theming.paddingMultiplier)
                            width: Math.max(0, subFlick.width - Math.round(10 * Theming.paddingMultiplier))
                            spacing: Math.round(12 * Theming.spacingMultiplier)

                            // Widget cards (all categories except Images)
                            Repeater {
                                model: root._category === "Images" ? [] : root._entriesForCategory(root._category)

                                delegate: BWComponents.BackgroundWidgetCard {
                                    required property var modelData

                                    entry: modelData
                                    catalog: widgetCatalog
                                    previewsLive: root.visible && root._pageT > 0.05
                                    onToggleRequested: MatusEditMode.toggleWidget(entry.id)
                                    onSettingsRequested: root._openSettings(entry.id)
                                }
                            }

                            // Material shape cards: each pins a new custom image in that shape
                            GridLayout {
                                visible: root._category === "Images"
                                Layout.fillWidth: true
                                columns: 2
                                columnSpacing: Math.round(10 * Theming.spacingMultiplier)
                                rowSpacing: Math.round(10 * Theming.spacingMultiplier)

                                Repeater {
                                    model: root._category === "Images" ? MatusWidgetRegistry.imageShapes : []

                                    delegate: BWComponents.BackgroundWidgetShapeCard {
                                        required property var modelData

                                        shapeValue: modelData.value
                                        shapeText: modelData.text
                                        count: root._shapeCount(modelData.value)
                                        catalog: widgetCatalog
                                        previewsLive: root.visible && root._pageT > 0.05
                                        onAddRequested: MatusEditMode.addCustomImage(shapeValue)
                                        onSettingsRequested: root._openSettings("customImage")
                                    }
                                }
                            }
                        }

                        ScrollBar.vertical: MatusScrollBar {
                            thickness: Theming.spacingMd
                            flickable: subFlick
                        }
                    }
                }
            }
        }

        // Destructive-canvas-clear confirmation (hidden holder avoids extra ColumnLayout gap)
        Item {
            visible: false

            MatusConfirmPopup {
                id: removeAllPopup

                bar: ({
                        "screen": QsWindow.window ? QsWindow.window.screen : Quickshell.screens[0]
                    })
                confirmColor: Theming.error
                confirmTextColor: Theming.errorOn
                title: "Remove all widgets"
                subtitle: "This clears the entire desktop canvas"
                description: "Every widget and the audio visualiser will be fully removed from the desktop. Re-add the ones you want from the categories above."
                confirmLabel: "Remove all"
                onConfirmed: MatusEditMode.removeAllWidgets()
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

    // Home category card: label over a live preview bleeding off the right edge
    component CategoryCard: Rectangle {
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
            BWComponents.BackgroundWidgetPreview {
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
}
