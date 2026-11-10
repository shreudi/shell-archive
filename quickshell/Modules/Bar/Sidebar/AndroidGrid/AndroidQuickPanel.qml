pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// Android-style Quick Panel: multi-page 4-column flickable tile grid
// with live drag-to-reorder, corner resize handles, and unused toggle drawer.
Item {
    id: root

    // --- Public API ---
    property bool editMode: false
    property int columns: MatusConfig.sidebar.quickToggles.columns || 4
    property real spacing: Theming.spacingSm
    property real padding: Theming.spacingSm
    property int currentPage: 0
    property real baseCellHeight: Math.round(56 * Theming.paddingMultiplier / 5)

    // --- Layout & Cell Metrics ---
    readonly property real baseCellWidth: {
        const available = root.width - (root.padding * 2) - (root.spacing * Math.max(0, root.columns - 1))
        return Math.max(1, available / Math.max(1, root.columns))
    }
    readonly property real gridWidth: Math.max(0, (root.columns * root.baseCellWidth) + (Math.max(0, root.columns - 1) * root.spacing))
    readonly property list<string> compactToggleTypes: ["volumeSlider", "micSlider", "brightnessSlider"]
    readonly property real compactRowHeight: Math.round(38 * Theming.paddingMultiplier / 5)

    // --- Model & Pages State ---
    readonly property var rawConfigPages: MatusConfig.sidebar.quickToggles.pages
    readonly property var pages: {
        const stored = root.rawConfigPages
        if (!stored || stored.length === 0)
            return [[]]
        return QuickToggleCatalog.normalizePages(stored, root.columns)
    }

    readonly property var geometryPages: {
        if (!editController.active)
            return root.pages
        if (editController.mode === "resize" || editController.targetPage === editController.sourcePage)
            return editController.draftPages
        return root.pages
    }

    readonly property var packedPages: {
        const result = []
        for (let i = 0; i < geometryPages.length; i++) {
            result.push(QuickToggleLayout.pack(geometryPages[i] || [], root.columns, root.baseCellWidth, root.baseCellHeight, root.spacing))
        }
        return result
    }

    readonly property var positionedPages: {
        const result = []
        for (let i = 0; i < root.pages.length; i++) {
            result.push(QuickToggleLayout.positionedItems(root.pages[i] || [], root.packedPages[i] || {
                "rowsUsed": 0,
                "items": []
            }, root.baseCellWidth, root.baseCellHeight, root.spacing, root.compactRowHeight, root.compactToggleTypes))
        }
        return result
    }

    readonly property real currentContentHeight: Math.max(pageHeight(currentPage), editController.resizePreviewBottom) + (editMode ? 14 : 0)

    // All toggle types currently placed on any page
    readonly property var allUsedTypes: {
        const types = []
        for (let p = 0; p < root.pages.length; p++) {
            const page = root.pages[p]
            if (!page)
                continue
            for (let i = 0; i < page.length; i++) {
                if (page[i] && page[i].type)
                    types.push(page[i].type)
            }
        }
        return types
    }

    // Unused toggles available to add from tray
    readonly property var unusedToggles: {
        const all = QuickToggleCatalog.allTypes()
        const unused = all.filter(t => !allUsedTypes.includes(t))
        return unused.map(t => QuickToggleCatalog.item(t, t, undefined, undefined, root.columns))
    }

    // --- Drag & Edge Paging ---
    property real dragScrollEdgeThreshold: 40
    property int dragScrollPendingPage: -1
    property alias editController: editController

    // --- Signals ---
    signal openAudioOutputDialog
    signal openAudioInputDialog
    signal openBluetoothDialog
    signal openWifiDialog

    // --- Functions ---
    function pageHeight(pageIndex) {
        if (pageIndex < 0 || pageIndex >= root.pages.length)
            return baseCellHeight
        const packedPage = packedPages[pageIndex]
        const rows = packedPage ? packedPage.rowsUsed : 0
        const rowHeights = QuickToggleLayout.rowPixelHeights(packedPage, baseCellHeight, spacing, compactRowHeight, compactToggleTypes)
        if (!rowHeights)
            return Math.max(baseCellHeight, rows * (baseCellHeight + spacing) - spacing)
        let total = 0
        for (let i = 0; i < rowHeights.length; i++)
            total += rowHeights[i] + spacing
        return Math.max(baseCellHeight, total - spacing)
    }

    function cancelDragScroll() {
        dragScrollTimer.stop()
        dragScrollPendingPage = -1
    }

    function handleDragScrollRequest(absX, dragButton) {
        let newPage = -1
        if (absX < dragScrollEdgeThreshold && currentPage > 0)
            newPage = currentPage - 1
        else if (absX > root.width - dragScrollEdgeThreshold && currentPage < root.pages.length - 1)
            newPage = currentPage + 1

        if (newPage >= 0 && newPage !== dragScrollPendingPage) {
            dragScrollPendingPage = newPage
            dragScrollTimer.restart()
        } else if (newPage < 0) {
            dragScrollPendingPage = -1
            dragScrollTimer.stop()
        }
    }

    function goToPage(pageIndex) {
        if (pageIndex < 0 || pageIndex >= root.pages.length)
            return
        currentPage = pageIndex
        flickable.contentX = pageIndex * flickable.width
    }

    implicitWidth: gridWidth + padding * 2
    implicitHeight: contentColumn.implicitHeight + padding * 2

    onEditModeChanged: {
        if (!editMode && editController.active)
            editController.cancel()
    }

    // --- Child Objects ---

    Timer {
        id: dragScrollTimer

        interval: 500
        repeat: false
        onTriggered: {
            if (root.dragScrollPendingPage >= 0 && root.dragScrollPendingPage < root.pages.length) {
                root.currentPage = root.dragScrollPendingPage
                if (root.editController.active)
                    root.editController.setTargetPage(root.dragScrollPendingPage)
                flickable.contentX = root.currentPage * flickable.width
            }
            root.dragScrollPendingPage = -1
        }
    }

    QuickToggleEditController {
        id: editController

        config: MatusConfig.sidebar.quickToggles
        persistedPages: root.pages
        columns: root.columns
        cellWidth: root.baseCellWidth
        cellHeight: root.baseCellHeight
        spacing: root.spacing
    }

    Column {
        id: contentColumn

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: root.padding
        spacing: Theming.spacingSm

        Item {
            id: flickableContainer

            width: parent.width
            height: root.currentContentHeight
            clip: !root.editMode

            Flickable {
                id: flickable

                anchors.fill: parent
                contentWidth: width * Math.max(1, root.pages.length)
                contentHeight: height
                flickableDirection: Flickable.HorizontalFlick
                boundsBehavior: Flickable.StopAtBounds
                interactive: !root.editMode

                onMovementEnded: {
                    let target = Math.round(contentX / width)
                    target = Math.max(0, Math.min(target, root.pages.length - 1))
                    root.currentPage = target
                    snapAnim.to = target * width
                    snapAnim.start()
                }

                NumberAnimation {
                    id: snapAnim

                    target: flickable
                    property: "contentX"
                    duration: MatusMotion.durationMedium1
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveStandard
                }

                Row {
                    id: pagesRow

                    height: parent.height

                    Repeater {
                        id: pagesRepeater

                        model: root.pages.length

                        Item {
                            id: pageContainer

                            required property int index

                            readonly property bool isCurrent: root.currentPage === pageContainer.index
                            readonly property var pageToggles: root.positionedPages[pageContainer.index] || []

                            width: flickable.width
                            height: flickable.height

                            Item {
                                id: pageCanvas

                                width: root.gridWidth
                                height: root.pageHeight(pageContainer.index)
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.top: parent.top
                                opacity: !root.editMode || pageContainer.isCurrent ? 1 : 0

                                Repeater {
                                    id: tileRepeater

                                    model: pageContainer.pageToggles

                                    delegate: Item {
                                        id: delegateContainer

                                        required property var modelData
                                        required property int index

                                        readonly property var catalogSize: QuickToggleCatalog.normalizeSize(modelData.type, modelData.sizeW, modelData.sizeH, root.columns)
                                        readonly property int effectiveSizeW: catalogSize[0]
                                        readonly property int effectiveSizeH: catalogSize[1]
                                        readonly property real baseWidth: root.baseCellWidth * effectiveSizeW + root.spacing * (effectiveSizeW - 1)
                                        readonly property real baseHeight: root.baseCellHeight * effectiveSizeH + root.spacing * (effectiveSizeH - 1)

                                        property bool isDragging: false
                                        property real dragOffsetX: 0
                                        property real dragOffsetY: 0
                                        property int pageIndex: pageContainer.index
                                        property int gridColumns: root.columns
                                        property var panel: root
                                        property var gridRef: pageCanvas
                                        property var buttonData: modelData
                                        property bool editMode: root.editMode
                                        property bool isUnused: false

                                        property real baseCellWidth: root.baseCellWidth
                                        property real baseCellHeight: root.baseCellHeight
                                        property real cellSpacing: root.spacing

                                        x: editableOverlay.resizing ? editableOverlay.resizeOriginX : Number(modelData.layoutX ?? 0)
                                        y: editableOverlay.resizing ? editableOverlay.resizeOriginY : Number(modelData.layoutY ?? 0)
                                        width: editableOverlay.resizing ? editableOverlay.previewWidth : (modelData.pixelWidth ?? baseWidth)
                                        height: editableOverlay.resizing ? editableOverlay.previewHeight : baseHeight
                                        z: isDragging || editableOverlay.resizing ? 100 : 0

                                        transform: Translate {
                                            x: delegateContainer.dragOffsetX
                                            y: delegateContainer.dragOffsetY
                                        }

                                        Behavior on x {
                                            enabled: !delegateContainer.isDragging && !editableOverlay.resizing

                                            NumberAnimation {
                                                duration: MatusMotion.durationFastSpatial
                                                easing.type: Easing.BezierSpline
                                                easing.bezierCurve: MatusMotion.curveStandard
                                            }
                                        }

                                        Behavior on y {
                                            enabled: !delegateContainer.isDragging && !editableOverlay.resizing

                                            NumberAnimation {
                                                duration: MatusMotion.durationFastSpatial
                                                easing.type: Easing.BezierSpline
                                                easing.bezierCurve: MatusMotion.curveStandard
                                            }
                                        }

                                        Rectangle {
                                            id: tileVisual

                                            anchors.fill: parent
                                            radius: Theming.radius
                                            color: Theming.surfaceContainer

                                            RowLayout {
                                                anchors.centerIn: parent
                                                spacing: Theming.spacingSm

                                                MatusIcon {
                                                    text: "widgets"
                                                    color: Theming.primary
                                                    font.pixelSize: Theming.iconSize
                                                }

                                                MatusText {
                                                    text: delegateContainer.modelData.type || "Toggle"
                                                    size: Theming.fontSizeNormal
                                                    weight: MatusText.Weight.Medium
                                                    visible: delegateContainer.effectiveSizeW > 1
                                                }
                                            }
                                        }

                                        EditableQuickToggleItem {
                                            id: editableOverlay

                                            target: delegateContainer
                                            visualItem: tileVisual
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: Theming.spacingSm
            visible: root.pages.length > 1

            Repeater {
                model: root.pages.length

                Rectangle {
                    required property int index

                    width: index === root.currentPage ? 18 : 6
                    height: 6
                    radius: 3
                    color: index === root.currentPage ? Theming.primary : Theming.withAlpha(Theming.surfaceVariantOn, 0.3)

                    Behavior on width {
                        NumberAnimation {
                            duration: MatusMotion.durationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveStandard
                        }
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: MatusMotion.durationFastEffects
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.goToPage(parent.index)
                    }
                }
            }
        }

        Column {
            width: parent.width
            spacing: Theming.spacingSm
            visible: root.editMode && root.unusedToggles.length > 0

            MatusDivider {
                width: parent.width
            }

            MatusText {
                text: "Available Toggles"
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.DemiBold
                color: Theming.surfaceVariantOn
            }

            Flow {
                width: parent.width
                spacing: Theming.spacingSm

                Repeater {
                    model: root.unusedToggles

                    delegate: Rectangle {
                        id: unusedItem

                        required property var modelData
                        required property int index

                        width: Math.max(90, Math.round(root.baseCellWidth * 1.5))
                        height: Math.round(36 * Theming.paddingMultiplier / 5)
                        radius: height / 2
                        color: Theming.surfaceContainerHigh
                        border.width: 1
                        border.color: Theming.withAlpha(Theming.surfaceVariantOn, 0.2)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: Theming.spacingSm
                            anchors.rightMargin: Theming.spacingSm
                            spacing: Theming.spacingXs

                            MatusIcon {
                                text: "add"
                                color: Theming.primary
                                font.pixelSize: Theming.iconSizeSm
                            }

                            MatusText {
                                text: unusedItem.modelData.type
                                size: Theming.fontSizeSmall
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.editController.addToggle(unusedItem.modelData.type, root.currentPage)
                        }
                    }
                }
            }
        }
    }
}
