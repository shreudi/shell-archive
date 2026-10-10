pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// End4 AbstractWidget-style draggable wrapper. The MouseArea drags its parent holder and
// position is imperative (applied from config once, snapped and committed on release) —
// no declarative x/y for the loader stretch or drag writes to clobber. Clamping and the
// grid/center-snap guides go through the host canvas (isWidgetCanvas), found by walking up.
Item {
    id: root

    default property alias content: contentSlot.data

    // --- Public API ---
    property bool locked: root.canvas ? root.canvas.locked : true
    property real initialX: 100
    property real initialY: 100
    // Width resize handle enabled; the host wires widthResized to config
    property bool resizable: false
    property string resizeMode: "horizontal"
    // Hub sub-page index (Background Widgets tab) the settings gear deep-links
    // to; -1 opens the tab home
    property int settingsSubPage: -1
    readonly property bool dragging: dragArea.drag.active
    // Resolved once at completion by walking up to the host canvas
    property var canvas: null

    // --- Local State ---
    property bool pulsing: false
    property bool lockPulseArmed: false

    // Grid size lives on the host canvas so wrapper snapping and the grid
    // overlay can never disagree
    readonly property int gridSize: root.canvas ? root.canvas.gridSize : 24

    signal positionCommitted(real newX, real newY)
    // Live width updates while the resize handle is dragged
    signal widthResized(real newWidth)
    signal resizeFinished(real finalWidth)

    // --- Canvas & Coordinate Math ---

    function findCanvas(item) {
        var p = item;
        while (p) {
            if (p.isWidgetCanvas === true)
                return p;
            p = p.parent;
        }
        return null;
    }

    function snap(value) {
        return Math.round(value / root.gridSize) * root.gridSize;
    }

    function clampX(value) {
        var maxX = root.canvas ? Math.max(0, root.canvas.width - root.width) : 0;
        return Math.max(0, Math.min(maxX, snap(value)));
    }

    function clampY(value) {
        var maxY = root.canvas ? Math.max(0, root.canvas.height - root.height) : 0;
        return Math.max(0, Math.min(maxY, snap(value)));
    }

    function applyConfigPosition() {
        root.x = root.clampX(root.initialX);
        root.y = root.clampY(root.initialY);
    }

    function updateCenterHighlight() {
        if (!root.canvas)
            return;
        var nearX = Math.abs(root.x + root.width / 2 - root.canvas.width / 2) < root.gridSize;
        var nearY = Math.abs(root.y + root.height / 2 - root.canvas.height / 2) < root.gridSize;
        root.canvas.setCenterActive(nearX, nearY);
    }

    implicitWidth: contentSlot.children.length > 0 ? contentSlot.children[0].implicitWidth : 0
    implicitHeight: contentSlot.children.length > 0 ? contentSlot.children[0].implicitHeight : 0
    width: implicitWidth
    height: implicitHeight

    // No lift scale while dragging (nebula WidgetHost): a scaled widget's
    // footprint disagrees with where it will land, which fights grid
    // alignment — the footprint outline below marks the drag instead
    scale: root.pulsing ? 1.04 : 1.0

    Component.onCompleted: {
        root.canvas = root.findCanvas(root);
        root.applyConfigPosition();
        root.lockPulseArmed = true;
    }

    onXChanged: if (root.dragging)
        root.updateCenterHighlight()
    onYChanged: if (root.dragging)
        root.updateCenterHighlight()

    // Re-clamp when the hosted content's size changes (clock style swap, live
    // font sliders) — same imperative-position problem as the canvas resize
    // handler below: nothing else pulls an overhanging widget back on-surface.
    onImplicitWidthChanged: if (root.canvas && !root.dragging)
        root.applyConfigPosition()

    onImplicitHeightChanged: if (root.canvas && !root.dragging)
        root.applyConfigPosition()

    onLockedChanged: {
        if (!root.lockPulseArmed)
            return;
        root.pulsing = true;
        pulseTimer.restart();
    }

    onDraggingChanged: {
        if (root.canvas)
            root.canvas.setDragging(root.dragging);
        if (root.dragging) {
            return;
        }
        // Snap to grid on release, clear guides, then persist.
        root.x = root.clampX(root.x);
        root.y = root.clampY(root.y);
        if (root.canvas)
            root.canvas.setCenterActive(false, false);
        root.positionCommitted(root.x, root.y);
    }

    // Re-apply the config position when the canvas resizes (resolution or scaling
    // changes) — x/y are imperative, so nothing else clamps them back on-screen and
    // the widget would otherwise sit off-surface, ungrabbable, with a persisted
    // out-of-bounds position.
    Connections {
        function onWidthChanged() {
            if (!root.dragging)
                root.applyConfigPosition();
        }

        function onHeightChanged() {
            if (!root.dragging)
                root.applyConfigPosition();
        }

        target: root.canvas
    }

    // Drag interaction surface
    MouseArea {
        id: dragArea

        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        drag.target: root.locked ? undefined : root
        drag.minimumX: 0
        drag.minimumY: 0
        drag.maximumX: root.canvas ? Math.max(0, root.canvas.width - root.width) : 0
        drag.maximumY: root.canvas ? Math.max(0, root.canvas.height - root.height) : 0
        cursorShape: root.locked ? Qt.ArrowCursor : (root.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor)

        onClicked: mouse => {
            if (mouse.button === Qt.RightButton && root.canvas) {
                root.canvas.locked = !root.canvas.locked;
                MatusLogger.log("BgW", "Widgets locked: " + root.canvas.locked);
            }
        }

        // Content slot
        Item {
            id: contentSlot

            anchors.fill: parent
        }
    }

    // Footprint outline while arranging — drawn inside the bounds (nebula
    // WidgetHost) so it never shifts placement, and over the content so the
    // true footprint stays visible on transparent widgets
    Rectangle {
        anchors.fill: parent
        visible: root.dragging
        color: Theming.withAlpha(Theming.primary, 0.10)
        border.width: 2
        border.color: Theming.primary
    }

    HoverHandler {
        id: wrapperHover
    }

    // Bottom-right handle cluster: width resize (when the host enables it) at
    // the corner, settings gear beside it. Opacity-only reveal, `visible`
    // never flips (gotchas §14); hidden while locked, and cursors stay
    // conditional since Qt keeps advertising a disabled area's hover cursor.
    Rectangle {
        id: resizeHandle

        readonly property bool revealed: wrapperHover.hovered || resizeArea.containsMouse

        visible: root.resizable
        opacity: root.locked || !resizeHandle.revealed ? 0.0 : 1.0
        width: Math.round(24 * Theming.paddingMultiplier)
        height: Math.round(24 * Theming.paddingMultiplier)
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: -Math.round(8 * Theming.paddingMultiplier)
        radius: Math.round(8 * Theming.radiusMultiplier)
        color: Theming.primaryContainer

        Behavior on opacity {
            NumberAnimation {
                duration: MatusMotion.durationShort4
                easing.bezierCurve: MatusMotion.curveDefaultEffects
            }
        }

        MouseArea {
            id: resizeArea

            // --- Local State ---
            property real startGlobalX: 0
            property real startGlobalY: 0
            property real startWidth: 0

            anchors.fill: parent
            hoverEnabled: true
            enabled: !root.locked
            preventStealing: true
            cursorShape: root.locked ? Qt.ArrowCursor : (root.resizeMode === "diagonal" ? Qt.SizeFDiagCursor : Qt.SizeHorCursor)
            onPressed: mouse => {
                const global = mapToItem(null, mouse.x, mouse.y);
                startGlobalX = global.x;
                startGlobalY = global.y;
                startWidth = root.width;
            }
            onPositionChanged: mouse => {
                if (!pressed)
                    return;
                const global = mapToItem(null, mouse.x, mouse.y);
                const dx = global.x - startGlobalX;
                const dy = global.y - startGlobalY;
                const delta = root.resizeMode === "diagonal" ? (Math.abs(dx) > Math.abs(dy) ? dx : dy) : dx;
                const maxW = root.canvas ? (root.canvas.width - root.x) : 9999;
                root.widthResized(Math.min(maxW, Math.max(60, startWidth + delta)));
            }
            onReleased: {
                root.resizeFinished(root.width);
            }

            MatusIcon {
                anchors.centerIn: parent
                text: root.resizeMode === "diagonal" ? "open_in_full" : "swap_horiz"
                font.pixelSize: Math.round(15 * Theming.fontMultiplier)
                color: Theming.primaryContainerOn
            }
        }
    }

    // Settings handle — deep links to the Background Widgets settings page
    // (Hub). Sits next to the resize handle when one exists, hugging the
    // corner alone otherwise.
    Rectangle {
        id: settingsHandle

        readonly property bool revealed: wrapperHover.hovered || settingsArea.containsMouse

        visible: true
        opacity: root.locked || !settingsHandle.revealed ? 0.0 : 1.0
        width: Math.round(24 * Theming.paddingMultiplier)
        height: Math.round(24 * Theming.paddingMultiplier)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: -Math.round(8 * Theming.paddingMultiplier)
        anchors.right: root.resizable ? resizeHandle.left : parent.right
        anchors.rightMargin: root.resizable ? Math.round(8 * Theming.spacingMultiplier) : -Math.round(8 * Theming.paddingMultiplier)
        radius: Math.round(8 * Theming.radiusMultiplier)
        color: Theming.primaryContainer

        Behavior on opacity {
            NumberAnimation {
                duration: MatusMotion.durationShort4
                easing.bezierCurve: MatusMotion.curveDefaultEffects
            }
        }

        MouseArea {
            id: settingsArea

            anchors.fill: parent
            hoverEnabled: true
            enabled: !root.locked
            cursorShape: root.locked ? Qt.ArrowCursor : Qt.PointingHandCursor
            onClicked: {
                MatusOverlays.toggleWidgetSettings(root.settingsSubPage);
                MatusLogger.log("BgW", "Widget settings requested: sub-page " + root.settingsSubPage);
            }

            MatusIcon {
                anchors.centerIn: parent
                text: "settings"
                font.pixelSize: Math.round(15 * Theming.fontMultiplier)
                color: Theming.primaryContainerOn
            }
        }
    }

    // Play pulse anim on lock toggle
    Timer {
        id: pulseTimer

        interval: MatusMotion.durationShort2
        onTriggered: root.pulsing = false
    }

    Behavior on scale {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }
}
