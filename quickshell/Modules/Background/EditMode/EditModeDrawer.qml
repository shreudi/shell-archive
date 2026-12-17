pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Inputs
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub.Pages.BackgroundWidgets.Components as BWComponents

// Left-edge sidebar: category cards home, subpage per category, search.
Item {
    id: root

    // Animated reveal scalar driven by MatusEditMode.drawerProgress
    property real progress: 0.0

    readonly property var _geometry: MatusEditMode.viewport
    readonly property real _drawerWidth: _geometry ? _geometry.drawerWidth : 0
    readonly property real _drawerHeight: _geometry ? _geometry.drawerHeight : 0
    readonly property real _filletSize: Math.round(30 * Theming.radiusMultiplier)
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
    property string _searchInput: ""
    property string _query: ""
    readonly property bool _onSubpage: root._category !== ""
    readonly property bool _searching: root._query.trim() !== ""
    property real _pageT: 0.0
    property real _openT: 0.0
    property bool _openSnapping: false
    // Global-controls slot in the home cascade (after the category cards)
    readonly property real _globalT: MatusMotion.cascadeT((1.0 - root._pageT) * root._openT, root._categories.length, root._categories.length + 1)
    // Incoming page's cascade length: enter + capped stagger (ii timing)
    readonly property int _incomingCount: root._onSubpage ? (root._category === "Images" ? MatusWidgetRegistry.imageShapes.length : MatusWidgetRegistry.entriesForCategory(root._category).length) : (root._searching ? root._results.length : root._categories.length + 1)
    readonly property int _cascadeTotalMs: MatusMotion.cascadeTotalMs(root._incomingCount)

    readonly property var _categories: MatusWidgetRegistry.categories()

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

    function _openSettings(id) {
        MatusEditMode.openWidgetSettings(id, {
            x: root._targetX,
            y: root._targetY,
            width: root._drawerWidth,
            height: root._drawerHeight
        })
    }

    // Replay the home cascade from zero (edit-mode entry / late creation while
    // the drawer is already open); snap with the Behavior held off (ii pattern)
    function _restartOpenCascade() {
        root._openSnapping = true
        root._openT = 0.0
        root._openSnapping = false
        root._openT = MatusEditMode.drawerOpen ? 1.0 : 0.0
    }

    // Header title/subtitle entrance (widget-add PopAnim pattern), replayed
    // on drawer open and subpage navigation
    function _replayHeaderPops() {
        headerTitlePop.reset()
        headerSubtitlePop.reset()
        Qt.callLater(headerTitlePop.start)
        Qt.callLater(headerSubtitlePop.start)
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

    Component.onCompleted: {
        if (MatusEditMode.active)
            Qt.callLater(root._restartOpenCascade)
        Qt.callLater(root._replayHeaderPops)
    }

    on_OnSubpageChanged: {
        root._pageT = root._onSubpage ? 1.0 : 0.0
        root._replayHeaderPops()
    }

    onVisibleChanged: {
        if (visible) {
            root._replayHeaderPops()
        } else {
            searchDebounce.stop()
            root._category = ""
            root._searchInput = ""
            root._query = ""
            searchField.text = ""
        }
    }

    // shortcut: linear scalar, per-item slices carry MatusMotion.easeSpatial; upgrade if cascade timing moves to MatusMotion
    Behavior on _pageT {
        NumberAnimation {
            id: pageAnim

            duration: root._cascadeTotalMs
            alwaysRunToEnd: true
        }
    }

    Behavior on _openT {
        enabled: !root._openSnapping

        NumberAnimation {
            id: openAnim

            duration: root._cascadeTotalMs
            alwaysRunToEnd: true
        }
    }

    Timer {
        id: searchDebounce

        interval: 60
        onTriggered: root._query = root._searchInput
    }

    Connections {
        function onActiveChanged() {
            if (!MatusEditMode.active && removeAllRow.confirmOpen)
                removeAllRow.close()
            if (MatusEditMode.active)
                root._restartOpenCascade()
        }

        function onDrawerOpenChanged() {
            root._openT = MatusEditMode.drawerOpen ? 1.0 : 0.0
        }

        function onCancelConfirmRequested() {
            if (removeAllRow.confirmOpen)
                removeAllRow.close()
        }

        function onDrawerSectionChanged() {
            if (MatusEditMode.drawerSection !== "widgets") {
                searchDebounce.stop()
                root._category = ""
                root._searchInput = ""
                root._query = ""
                searchField.text = ""
            }
        }

        target: MatusEditMode
    }

    Connections {
        function onConfirmOpenChanged() {
            MatusEditMode.confirmOpen = removeAllRow.confirmOpen
        }

        target: removeAllRow
    }

    BWComponents.BackgroundWidgetPreviewCatalog {
        id: widgetCatalog
    }

    PopAnim {
        id: headerTitlePop

        target: headerTitle
    }

    PopAnim {
        id: headerSubtitlePop

        target: headerSubtitle
        delayBase: 70
    }

    // Edge-connected sidebar silhouette: flush left/top/bottom bezels,
    // concave fillets flare the right edge into the top/bottom bezels
    // (EditModeToolbar pattern, rotated; shadow decoupled, gotchas §23)
    Item {
        anchors.fill: parent
        layer.enabled: root.visible && MatusConfig.appearance.shadowsEnabled
        layer.smooth: true

        layer.effect: MultiEffect {
            shadowEnabled: true
            blurMax: Theming.shellShadowBlurMax
            shadowColor: Theming.shellShadowColor
            shadowOpacity: Theming.shellShadowOpacity
        }

        MatusConcavedRect {
            anchors.fill: parent
            color: Theming.shellSurface
            bodyX: 0
            bodyY: 0
            bodyWidth: width - root._filletSize
            bodyHeight: height
            topLeftRadius: 0
            bottomLeftRadius: 0
            topRightRadius: 0
            bottomRightRadius: 0
            fillets: root._filletSize <= 0 ? [] : [
                {
                    "x": width - root._filletSize,
                    "y": 0,
                    "size": root._filletSize,
                    "corner": MatusConcavedRect.CornerEnum.TopLeft
                },
                {
                    "x": width - root._filletSize,
                    "y": height - root._filletSize,
                    "size": root._filletSize,
                    "corner": MatusConcavedRect.CornerEnum.BottomLeft
                }
            ]
        }
    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: Math.round(14 * Theming.paddingMultiplier)
        anchors.topMargin: Math.round(14 * Theming.paddingMultiplier)
        anchors.rightMargin: root._filletSize + Math.round(14 * Theming.paddingMultiplier)
        anchors.bottomMargin: Math.round(14 * Theming.paddingMultiplier)
        visible: MatusEditMode.drawerSection === "widgets"

        ColumnLayout {
            anchors.fill: parent
            spacing: Math.round(10 * Theming.spacingMultiplier)

            // Drawer header: back button on subpages, title, full-settings shortcut
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: Theming.spacingSm
                Layout.rightMargin: Theming.spacingSm
                spacing: Math.round(10 * Theming.spacingMultiplier)

                ColumnLayout {
                    Layout.alignment: Qt.AlignVCenter
                    spacing: Math.round(1 * Theming.spacingMultiplier)

                    MatusText {
                        id: headerTitle

                        text: root._onSubpage ? root._category : "Widgets"
                        size: Theming.fontSizeLarger
                        weight: MatusText.Weight.DemiBold
                        color: Theming.surfaceOn
                        opacity: 0.0
                        scale: 0.9
                    }

                    MatusText {
                        id: headerSubtitle

                        text: root._onSubpage ? ((root._category === "Images" ? MatusWidgetRegistry.imageShapes.length : MatusWidgetRegistry.entriesForCategory(root._category).length) + " widgets") : (root._totalWidgets + " widgets available · " + root._activeWidgets + " on desktop")
                        size: Theming.fontSizeSmaller
                        color: Theming.surfaceVariantOn
                        opacity: 0.0
                        scale: 0.9
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                MatusIconButton {
                    visible: !root._onSubpage
                    Layout.alignment: Qt.AlignVCenter
                    iconName: "open_in_new"
                    buttonSize: Theming.iconCircleSize
                    iconSize: Theming.iconSizeSm
                    bgColor: Theming.primaryContainer
                    iconColor: Theming.primaryContainerOn
                    restShape: MaterialShape.Shape.Cookie9Sided
                    morphShape: MaterialShape.Shape.Cookie9Sided
                    onClicked: root._openFullSettings("widgets")
                }

                MatusIconButton {
                    visible: root._onSubpage
                    Layout.alignment: Qt.AlignVCenter
                    iconName: "arrow_back"
                    buttonSize: Theming.iconCircleSize
                    iconSize: Theming.iconSizeSm
                    bgColor: Theming.primaryContainer
                    iconColor: Theming.primaryContainerOn
                    restShape: MaterialShape.Shape.Cookie9Sided
                    morphShape: MaterialShape.Shape.Cookie9Sided
                    onClicked: root._category = ""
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
                    onTextEdited: text => {
                        root._searchInput = text
                        if (text.trim() === "") {
                            searchDebounce.stop()
                            root._query = ""
                        } else {
                            searchDebounce.restart()
                        }
                    }
                }

                // Clear search
                MatusIconButton {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.rightMargin: Math.round(6 * Theming.paddingMultiplier)
                    visible: root._searchInput.trim() !== ""
                    iconName: "close"
                    buttonSize: Math.round(28 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    restShape: MaterialShape.Shape.Circle
                    morphShape: MaterialShape.Shape.Cookie9Sided
                    onClicked: {
                        searchDebounce.stop()
                        searchField.text = ""
                        root._searchInput = ""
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
                    opacity: root._onSubpage ? 0.0 : Math.min(1.0, (1.0 - root._pageT) * 3.0)
                    visible: root._pageT < 0.98

                    Flickable {
                        id: homeFlick

                        anchors.fill: parent
                        flickableDirection: Flickable.VerticalFlick
                        clip: true
                        contentWidth: width
                        contentHeight: homeCol.implicitHeight + Math.round(8 * Theming.paddingMultiplier)
                        boundsBehavior: Flickable.StopAtBounds

                        ColumnLayout {
                            id: homeCol

                            x: Math.round(2 * Theming.paddingMultiplier)
                            y: Math.round(2 * Theming.paddingMultiplier)
                            width: Math.max(0, homeFlick.width - Math.round(10 * Theming.paddingMultiplier))
                            spacing: Math.round(12 * Theming.spacingMultiplier)

                            // Category cards with fitted live previews
                            Repeater {
                                id: catRepeater

                                model: root._searching ? [] : root._categories

                                delegate: BWComponents.BackgroundWidgetCategoryCard {
                                    required property var modelData
                                    required property int index

                                    cascadeT: MatusMotion.cascadeT((1.0 - root._pageT) * root._openT, index, catRepeater.count)

                                    categoryName: modelData.name
                                    itemCount: modelData.name === "Images" ? MatusWidgetRegistry.imageShapes.length : MatusWidgetRegistry.entriesForCategory(modelData.name).length
                                    representativeEntry: MatusWidgetRegistry.get(modelData.name === "Images" ? "customImage" : widgetCatalog.representative(modelData.name))
                                    catalog: widgetCatalog
                                    previewsLive: root.visible && root._pageT < 0.95
                                    onActivated: root._category = categoryName
                                }
                            }

                            // Flat search results
                            Repeater {
                                id: searchRepeater

                                model: root._searching ? root._results : []

                                delegate: BWComponents.BackgroundWidgetCard {
                                    required property var modelData
                                    required property int index

                                    cascadeT: MatusMotion.cascadeT((1.0 - root._pageT) * root._openT, index, searchRepeater.count)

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

                            // Global controls column: label, toggle, style, remove-all as one connected group
                            ColumnLayout {
                                visible: !root._searching
                                Layout.fillWidth: true
                                spacing: Math.round(2 * Theming.spacingMultiplier)
                                scale: root._globalT
                                opacity: root._globalT
                                transform: Translate {
                                    y: (1.0 - root._globalT) * Math.round(17 * Theming.paddingMultiplier)
                                }

                                MatusText {
                                    Layout.fillWidth: true
                                    Layout.leftMargin: Math.round(4 * Theming.paddingMultiplier)
                                    text: "Global controls"
                                    size: Theming.fontSizeSmaller
                                    weight: MatusText.Weight.Medium
                                    color: Theming.surfaceVariantOn
                                }

                                BWComponents.BackgroundWidgetsGeneral {
                                    Layout.fillWidth: true
                                }

                                // Remove all widgets
                                BWComponents.BackgroundWidgetRemoveAllRow {
                                    id: removeAllRow

                                    Layout.fillWidth: true
                                    onConfirmed: MatusEditMode.removeAllWidgets()
                                }
                            }
                        }

                        ScrollBar.vertical: MatusScrollBar {
                            thickness: Theming.spacingMd

                            flickable: homeFlick
                        }
                    }

                    EdgeFadeOverlay {
                        flickable: homeFlick
                    }
                }

                // Subpage: every widget in the open category with a live preview
                Item {
                    width: parent.width
                    height: parent.height
                    opacity: root._onSubpage ? Math.min(1.0, root._pageT * 3.0) : 0.0
                    visible: root._pageT > 0.02

                    Flickable {
                        id: subFlick

                        anchors.fill: parent
                        flickableDirection: Flickable.VerticalFlick
                        clip: true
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
                                id: subRepeater

                                model: root._category === "Images" ? [] : MatusWidgetRegistry.entriesForCategory(root._category)

                                delegate: BWComponents.BackgroundWidgetCard {
                                    required property var modelData
                                    required property int index

                                    cascadeT: MatusMotion.cascadeT(root._pageT * root._openT, index, subRepeater.count)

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
                                    id: shapeRepeater

                                    model: root._category === "Images" ? MatusWidgetRegistry.imageShapes : []

                                    delegate: BWComponents.BackgroundWidgetShapeCard {
                                        required property var modelData
                                        required property int index

                                        cascadeT: MatusMotion.cascadeT(root._pageT * root._openT, index, shapeRepeater.count)

                                        shapeValue: modelData.value
                                        shapeText: modelData.text
                                        count: MatusWidgetRegistry.shapeCount(modelData.value)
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

                    EdgeFadeOverlay {
                        flickable: subFlick
                    }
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

    // Zero-FBO top/bottom edge fade for scrollable drawer lists
    component EdgeFadeOverlay: Item {
        id: fadeRoot

        required property Flickable flickable

        anchors.fill: parent
        z: 10

        Rectangle {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            height: Math.round(fadeRoot.height * 0.12)
            opacity: fadeRoot.flickable.visibleArea.yPosition > 0.0 ? 1.0 : 0.0
            visible: opacity > 0.001
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: Theming.shellSurface
                }

                GradientStop {
                    position: 1.0
                    color: "transparent"
                }
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.SlowEffects
                }
            }
        }

        Rectangle {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            height: Math.round(fadeRoot.height * 0.12)
            opacity: (fadeRoot.flickable.visibleArea.yPosition + fadeRoot.flickable.visibleArea.heightRatio) < 0.999 ? 1.0 : 0.0
            visible: opacity > 0.001
            gradient: Gradient {
                GradientStop {
                    position: 0.0
                    color: "transparent"
                }

                GradientStop {
                    position: 1.0
                    color: Theming.shellSurface
                }
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.SlowEffects
                }
            }
        }
    }
}
