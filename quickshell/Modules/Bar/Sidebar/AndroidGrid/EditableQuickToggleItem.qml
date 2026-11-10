pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import "QuickToggleCatalog.js" as QuickToggleCatalog
import "QuickToggleResize.js" as QuickToggleResize

// Shared editing surface attached to Android quick-toggle delegates.
// Handles mouse reorder dragging and resize handle gestures.
Item {
    id: root

    // --- Public API ---
    required property var target

    property int cornerRadius: Theming.radiusLg
    property bool resizing: false
    property bool resizePressed: false
    property real resizeStartReferenceX: 0
    property real resizeStartReferenceY: 0

    readonly property bool editMode: target ? target.editMode : false
    readonly property bool isUnused: target ? target.isUnused : false
    readonly property bool pageFocused: root.isUnused || !target?.panel || target.pageIndex === target.panel.currentPage
    readonly property var controller: target && target.panel ? target.panel.editController : null
    readonly property bool canResize: target && target.pageIndex >= 0 && !root.isUnused && QuickToggleCatalog.isResizable(target.buttonData?.type ?? "", target.gridColumns)
    readonly property real directionX: root.resizing && editOverlayLoader.item && editOverlayLoader.item.directionX !== undefined ? editOverlayLoader.item.directionX : 0
    readonly property real directionY: root.resizing && editOverlayLoader.item && editOverlayLoader.item.directionY !== undefined ? editOverlayLoader.item.directionY : 0

    // Live preview boundaries during resize
    readonly property real previewWidth: root.resizing && editOverlayLoader.item && editOverlayLoader.item.previewWidth > 0 ? editOverlayLoader.item.previewWidth : (root.target ? root.target.width : 0)
    readonly property real previewHeight: root.resizing && editOverlayLoader.item && editOverlayLoader.item.previewHeight > 0 ? editOverlayLoader.item.previewHeight : (root.target ? root.target.height : 0)
    readonly property real resizeOriginX: root.resizing && editOverlayLoader.item ? editOverlayLoader.item.resizeOriginX : (root.target ? root.target.x : 0)
    readonly property real resizeOriginY: root.resizing && editOverlayLoader.item ? editOverlayLoader.item.resizeOriginY : (root.target ? root.target.y : 0)

    // Reorder drag tracking
    property real pressPointerPanelX: 0
    property real pressPointerPanelY: 0
    property real pressItemPanelX: 0
    property real pressItemPanelY: 0

    // --- Functions ---
    function resizePointerInStableReference(sourceItem, localX, localY) {
        if (!sourceItem)
            return {
                "x": 0,
                "y": 0
            }
        var reference = root.target && root.target.gridRef ? root.target.gridRef : (root.target && root.target.panel ? root.target.panel : null)
        if (reference && typeof reference.mapFromItem === "function")
            return reference.mapFromItem(sourceItem, localX, localY)
        return {
            "x": localX,
            "y": localY
        }
    }

    function beginResize() {
        if (!root.canResize || !root.controller || root.isUnused)
            return false
        var ok = root.controller.beginResize(root.target.buttonData.id, root.target.pageIndex)
        if (!ok)
            return false
        root.resizing = true
        root.resizePressed = true
        return true
    }

    function previewResize(deltaX, deltaY) {
        if (!root.resizing || !root.controller)
            return
        var catalogSize = QuickToggleCatalog.normalizeSize(root.target.buttonData.type, root.target.buttonData.sizeW, root.target.buttonData.sizeH, root.target.gridColumns)
        var bounds = QuickToggleCatalog.footprintBounds(root.target.buttonData.type, root.target.gridColumns)
        var maxW = bounds ? bounds.maxW : root.target.gridColumns
        var maxH = bounds ? bounds.maxH : 2
        var minW = bounds ? bounds.minW : 1
        var minH = bounds ? bounds.minH : 1

        var currentSizeW = catalogSize[0]
        var currentSizeH = catalogSize[1]
        var nextW = QuickToggleResize.resizeSpanFromDelta(currentSizeW, deltaX, root.target.baseCellWidth, root.target.cellSpacing, maxW)
        var nextH = QuickToggleResize.resizeSpanFromDelta(currentSizeH, deltaY, root.target.baseCellHeight, root.target.cellSpacing, maxH)
        nextW = Math.max(minW, Math.min(nextW, maxW))
        nextH = Math.max(minH, Math.min(nextH, maxH))

        // Quantize candidate to allowed footprint
        var allowed = QuickToggleCatalog.allowedFootprints(root.target.buttonData.type, root.target.gridColumns)
        var best = [nextW, nextH]
        var bestDist = 999999
        for (var i = 0; i < allowed.length; i++) {
            var cand = allowed[i]
            var dw = cand[0] - nextW
            var dh = cand[1] - nextH
            var dist = dw * dw + dh * dh
            if (dist < bestDist) {
                bestDist = dist
                best = cand
            }
        }
        root.controller.previewResize(best[0], best[1])
    }

    function finishResize() {
        if (!root.resizing)
            return
        if (root.controller)
            root.controller.commitResize()
        root.resizing = false
        root.resizePressed = false
    }

    function cancelResize() {
        if (!root.resizing)
            return
        if (root.controller)
            root.controller.cancel()
        root.resizePressed = false
    }

    anchors.fill: parent

    // In edit mode: full-tile reorder drag area
    MouseArea {
        id: editInteraction

        anchors.fill: parent
        enabled: root.editMode && root.pageFocused && !root.resizing
        hoverEnabled: true
        preventStealing: true
        cursorShape: root.target && root.target.isDragging ? Qt.ClosedHandCursor : (root.isUnused ? Qt.PointingHandCursor : Qt.OpenHandCursor)
        acceptedButtons: Qt.LeftButton

        onPressed: event => {
            if (!root.isUnused && !root.controller)
                return
            if (!root.isUnused) {
                root.target.isDragging = true
                var pointer = root.target.panel ? root.target.panel.mapFromItem(editInteraction, event.x, event.y) : {
                    "x": event.x,
                    "y": event.y
                }
                var origin = root.target.panel ? root.target.panel.mapFromItem(root.target, 0, 0) : {
                    "x": 0,
                    "y": 0
                }
                root.pressPointerPanelX = pointer.x
                root.pressPointerPanelY = pointer.y
                root.pressItemPanelX = origin.x
                root.pressItemPanelY = origin.y
                root.controller.beginReorder(root.target.buttonData.id, root.target.pageIndex)
            }
        }

        onPositionChanged: event => {
            if (!pressed || root.isUnused)
                return
            var pointer = root.target.panel ? root.target.panel.mapFromItem(editInteraction, event.x, event.y) : {
                "x": event.x,
                "y": event.y
            }
            var dx = pointer.x - root.pressPointerPanelX
            var dy = pointer.y - root.pressPointerPanelY
            var currentOrigin = root.target.panel ? root.target.panel.mapFromItem(root.target, 0, 0) : {
                "x": 0,
                "y": 0
            }
            root.target.dragOffsetX = root.pressItemPanelX + dx - currentOrigin.x
            root.target.dragOffsetY = root.pressItemPanelY + dy - currentOrigin.y

            var gridRef = root.target.gridRef ? root.target.gridRef : root.target.panel
            var gridPos = gridRef && typeof gridRef.mapFromItem === "function" ? gridRef.mapFromItem(editInteraction, event.x, event.y) : {
                "x": event.x,
                "y": event.y
            }

            if (!root.isUnused && root.controller && root.controller.targetPage === root.target.pageIndex) {
                root.controller.previewReorderAt(root.target.pageIndex, gridPos.x, gridPos.y, root.target.baseCellWidth, root.target.baseCellHeight, root.target.cellSpacing, root.target.panel ? root.target.panel.compactRowHeight : 0, root.target.panel ? root.target.panel.compactToggleTypes : null)
            }

            if (root.target.panel && root.target.panel.handleDragScrollRequest) {
                var panelPos = root.target.panel.mapFromItem(editInteraction, event.x, event.y)
                root.target.panel.handleDragScrollRequest(panelPos.x, root.target)
            }
        }

        onReleased: {
            if (root.target.panel && root.target.panel.cancelDragScroll)
                root.target.panel.cancelDragScroll()

            if (!root.isUnused && root.controller && root.controller.active) {
                root.target.isDragging = false
                root.target.dragOffsetX = 0
                root.target.dragOffsetY = 0
                root.controller.commitReorder()
                return
            }

            root.target.isDragging = false
            root.target.dragOffsetX = 0
            root.target.dragOffsetY = 0

            if (root.controller && root.controller.active)
                root.controller.cancel()
            if (!root.controller)
                return
            if (root.isUnused)
                root.controller.addToggle(root.target.buttonData.type, root.target.pageIndex)
            else
                root.controller.removeToggle(root.target.buttonData.id)
        }

        onCanceled: {
            if (root.controller && root.controller.active)
                root.controller.cancel()
            root.target.isDragging = false
            root.target.dragOffsetX = 0
            root.target.dragOffsetY = 0
            root.cancelResize()
        }
    }

    Loader {
        id: editOverlayLoader

        anchors.fill: parent
        active: root.editMode || opacity > 0.01
        opacity: root.editMode ? 1.0 : 0.0
        visible: opacity > 0.01

        sourceComponent: Item {
            readonly property real directionX: resizeHandle.pressed ? 1 : 0
            readonly property real directionY: resizeHandle.pressed ? 1 : 0
            readonly property real previewWidth: resizeHandle.pressed ? resizeHandle.previewWidth : 0
            readonly property real previewHeight: resizeHandle.pressed ? resizeHandle.previewHeight : 0
            readonly property real resizeOriginX: root.target ? root.target.x : 0
            readonly property real resizeOriginY: root.target ? root.target.y : 0

            QuickToggleResizeHandle {
                id: resizeHandle

                readonly property real previewWidth: root.target ? root.target.width : 0
                readonly property real previewHeight: root.target ? root.target.height : 0

                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.rightMargin: -thickness / 2
                anchors.bottomMargin: -thickness / 2
                hitSize: Math.max(38, root.cornerRadius + thickness + 12)
                thickness: Math.max(3.5, Math.min(5, Math.round(root.target.baseCellHeight * 0.07)))
                cornerRadius: root.cornerRadius
                pressed: resizeArea.pressed
                hovered: resizeArea.containsMouse
                opacity: (root.editMode && root.pageFocused && root.canResize && !root.target.isDragging) ? 1.0 : 0.0
                visible: opacity > 0.01

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                MouseArea {
                    id: resizeArea

                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    width: Math.max(18, Math.min(22, (root.target ? root.target.width : 56) * 0.38))
                    height: width
                    cursorShape: Qt.SizeFDiagCursor
                    hoverEnabled: true
                    preventStealing: true
                    acceptedButtons: Qt.LeftButton

                    onPressed: event => {
                        var start = root.resizePointerInStableReference(resizeArea, event.x, event.y)
                        if (!root.beginResize()) {
                            event.accepted = false
                            return
                        }
                        root.resizeStartReferenceX = start.x
                        root.resizeStartReferenceY = start.y
                    }
                    onPositionChanged: event => {
                        if (!pressed || !root.resizing)
                            return
                        var current = root.resizePointerInStableReference(resizeArea, event.x, event.y)
                        root.previewResize(current.x - root.resizeStartReferenceX, current.y - root.resizeStartReferenceY)
                    }
                    onReleased: root.finishResize()
                    onCanceled: root.cancelResize()
                }
            }

            Rectangle {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.topMargin: -Math.round(6 * Theming.spacingMultiplier)
                anchors.rightMargin: -Math.round(6 * Theming.spacingMultiplier)
                width: Math.round(20 * Theming.paddingMultiplier)
                height: Math.round(20 * Theming.paddingMultiplier)
                radius: width / 2
                color: Theming.primary
                opacity: (root.editMode && root.isUnused) ? 1.0 : 0.0
                visible: opacity > 0.01

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                MatusIcon {
                    anchors.centerIn: parent
                    text: "add"
                    color: Theming.primaryOn
                    font.pixelSize: Theming.iconSizeSm
                }
            }
        }

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }
    }
}
