pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Components.Animations
import qs.Components.Shapes
import qs.Modules.Bar.Components

Item {
    id: root

    // --- Public API ---
    required property var wsMap
    required property int shownCount

    // --- Layout Scale State ---
    readonly property real s: Theming.paddingMultiplier
    readonly property real cellSize: 24 * root.s
    readonly property real cellSpacing: Math.round(8 * root.s)
    readonly property int pillPad: Math.round(4 * root.s)
    readonly property real activeShapeScale: 2 / 3
    readonly property real occupiedShapeScale: 1 / 3
    readonly property real emptyShapeScale: 1 / 4

    // --- Constants ---
    readonly property var funShapes: [MaterialShape.Shape.Slanted, MaterialShape.Shape.Arch, MaterialShape.Shape.Oval, MaterialShape.Shape.Pill, MaterialShape.Shape.Triangle, MaterialShape.Shape.Arrow, MaterialShape.Shape.Diamond, MaterialShape.Shape.Pentagon, MaterialShape.Shape.Gem, MaterialShape.Shape.VerySunny, MaterialShape.Shape.Sunny, MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Cookie7Sided, MaterialShape.Shape.Cookie9Sided, MaterialShape.Shape.Cookie12Sided, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.Clover8Leaf, MaterialShape.Shape.SoftBurst, MaterialShape.Shape.Ghostish]

    // --- Workspace State ---
    // Workspaces are keyed by name — Hyprland's canonical identifier.
    readonly property string activeWsName: Hyprland.focusedWorkspace?.name ?? ""
    // 0 when the focused workspace is named rather than numbered — page
    // geometry only holds for numbered workspaces.
    readonly property int activeWsNumber: {
        const n = parseInt(root.activeWsName, 10);
        return isNaN(n) ? 0 : n;
    }
    readonly property int activeWsIndex: root.activeWsNumber - root.groupOffset - 1

    // Sticky pager base: latched while a numbered workspace is focused, so
    // focusing a named workspace keeps the current page instead of collapsing
    // it to a negative offset.
    property int groupOffset: 0

    // Displayed names: the pager window groupOffset+1 .. groupOffset+shownCount.
    readonly property var wsNames: {
        const names = [];
        for (let i = 0; i < root.shownCount; i++)
            names.push(String(root.groupOffset + i + 1));
        return names;
    }

    // --- Hover & Trailing State ---
    // Hovered cell index, -1 once the pointer leaves the row so the hover
    // pill collapses back onto the active cell.
    property int hoveredIndex: -1
    readonly property real hoverTargetIndex: root.hoveredIndex >= 0 ? root.hoveredIndex : root.activeWsIndex

    // Dual-speed animated trailing indices:
    // the lead races ahead while the follow lags behind, so a pill
    // anchored between the two stretches across the gap and contracts onto
    // the target cell.
    property real activeLead: root.activeWsIndex
    property real activeFollow: root.activeWsIndex
    property real hoverLead: root.hoverTargetIndex
    property real hoverFollow: root.hoverTargetIndex

    // Pill geometry from a trailing index pair: x pins to the trailing edge,
    // width spans exactly from the first cell's start to the last cell's end.
    function pillX(lead, follow) {
        return row.x + Math.min(lead, follow) * (root.cellSize + root.cellSpacing);
    }

    function pillWidth(lead, follow) {
        return Math.abs(lead - follow) * (root.cellSize + root.cellSpacing) + root.cellSize;
    }

    // Nearest-cell mapping for the root hover area: gap-free
    // index lookup, clamped so the pill padding still targets the edge cells.
    function cellIndexAt(mx) {
        const pitch = root.cellSize + root.cellSpacing;
        const idx = Math.round((mx - row.x - root.cellSize / 2) / pitch);
        return Math.max(0, Math.min(root.shownCount - 1, idx));
    }

    // Focus a workspace by name; the name is Lua-quoted inside the dispatch expression.
    function focusWorkspace(wsName) {
        const quoted = wsName.replace(/\\/g, "\\\\").replace(/"/g, "\\\"");
        MatusLogger.log("Ws", "Clicked: " + wsName);
        Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + quoted + "\" })");
    }

    function updateGroupOffset() {
        if (root.activeWsNumber < 1)
            return;
        root.groupOffset = Math.floor((root.activeWsNumber - 1) / root.shownCount) * root.shownCount;
    }

    implicitWidth: row.contentWidth + root.pillPad * 2
    implicitHeight: Math.round(34 * root.s)

    Component.onCompleted: updateGroupOffset()
    onActiveWsNumberChanged: updateGroupOffset()

    // Trailing index glides, follow lags, both
    // stay frozen until the bar reveal animation finishes.
    // These uses custom anim not in tokens
    Behavior on activeLead {
        enabled: MatusOverlays.barContent && MatusOverlays.barContent.revealProgress > 0.99

        NumberAnimation {
            duration: 100
            easing.type: Easing.OutSine
        }
    }

    Behavior on activeFollow {
        enabled: MatusOverlays.barContent && MatusOverlays.barContent.revealProgress > 0.99

        NumberAnimation {
            duration: 300
            easing.type: Easing.OutSine
        }
    }

    Behavior on hoverLead {
        enabled: MatusOverlays.barContent && MatusOverlays.barContent.revealProgress > 0.99

        NumberAnimation {
            duration: 100
            easing.type: Easing.OutSine
        }
    }

    Behavior on hoverFollow {
        enabled: MatusOverlays.barContent && MatusOverlays.barContent.revealProgress > 0.99

        NumberAnimation {
            duration: 300
            easing.type: Easing.OutSine
        }
    }

    // Pill background fill
    Rectangle {
        anchors.fill: parent
        radius: Theming.radiusPill
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
    }

    // Hover affordance pill: trails the pointer
    // between cells carrying a subtle primary state-layer tint; collapses
    // back onto the active cell when the pointer leaves the row.
    Rectangle {
        id: hoverPill

        x: Math.round(root.pillX(root.hoverLead, root.hoverFollow))
        y: row.y
        width: Math.round(root.pillWidth(root.hoverLead, root.hoverFollow))
        height: root.cellSize
        radius: height / 2
        color: "transparent"
        // Page math only holds for numbered workspaces
        visible: root.activeWsNumber >= 1 && root.activeWsIndex >= 0 && root.activeWsIndex < root.shownCount

        // The tint is the pill's whole fill (no separate card beneath), so it
        // runs ~2x the standard M3 hover layer to actually read on the
        // container background.
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: Theming.withAlpha(Theming.primary, 0.18)
            opacity: root.hoveredIndex >= 0 ? 1 : 0

            Behavior on opacity {
                enabled: MatusOverlays.barContent && MatusOverlays.barContent.revealProgress > 0.99

                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }
    }

    // Trailing highlight that stretches between cells and contracts onto the
    // active workspace cell
    Rectangle {
        id: activePill

        x: Math.round(root.pillX(root.activeLead, root.activeFollow))
        y: row.y
        width: Math.round(root.pillWidth(root.activeLead, root.activeFollow))
        height: root.cellSize
        radius: height / 2
        color: Theming.primary
        // Page math only holds for numbered workspaces
        visible: root.activeWsNumber >= 1 && root.activeWsIndex >= 0 && root.activeWsIndex < root.shownCount
    }

    // Horizontal lazy list of workspace cells — the trailing pills assume
    // uniform cell width and fixed spacing, so the pager model stays fixed-size
    // and only the names inside it change.
    ListView {
        id: row

        x: root.pillPad
        width: contentWidth
        height: root.cellSize
        anchors.verticalCenter: parent.verticalCenter

        orientation: ListView.Horizontal
        interactive: false
        spacing: root.cellSpacing

        model: ScriptModel {
            values: root.visible ? root.wsNames : []
        }

        delegate: WorkspaceCell {}
    }

    // Pointer tracking surface: spans the whole
    // widget so the hand cursor shows and hover tracking works everywhere —
    // no dead zones between cells from hit-area rounding. NoButton keeps
    // clicks with the cell areas and wheel with the outer scroll handler.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: mouse => root.hoveredIndex = root.cellIndexAt(mouse.x)
        onContainsMouseChanged: if (!containsMouse)
            root.hoveredIndex = -1
    }

    component WorkspaceCell: Item {
        id: cell

        required property string modelData

        readonly property var ws: root.wsMap[cell.modelData] ?? null
        readonly property bool isActive: cell.modelData === root.activeWsName
        readonly property bool isOccupied: cell.ws ? (!cell.ws.active && cell.ws.toplevels?.values?.length > 0) : false
        readonly property real shapeScale: isActive ? root.activeShapeScale : isOccupied ? root.occupiedShapeScale : root.emptyShapeScale

        property int currentShape: MaterialShape.Shape.Circle

        function applyShape() {
            if (isActive)
                currentShape = root.funShapes[Math.floor(Math.random() * root.funShapes.length)];
            else
                currentShape = isOccupied ? MaterialShape.Shape.Square : MaterialShape.Shape.Circle;
        }

        width: root.cellSize
        height: root.cellSize

        onIsActiveChanged: applyShape()
        // Page flips swap names under cells, so occupancy can change without an active flip
        onIsOccupiedChanged: applyShape()
        Component.onCompleted: applyShape()

        // Morphing shape glyph — fun shape when active, square when occupied,
        // circle when empty. The shape draws centered inside its box and the
        // scale transform origins from the item center, so every state is
        // concentric with the cell.
        MaterialShape {
            anchors.centerIn: parent
            implicitSize: cell.width
            scale: cell.shapeScale
            shape: cell.currentShape
            color: cell.isActive ? Theming.primaryOn : cell.isOccupied ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint) : Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)

            Behavior on color {
                MatusBarColorAnimation {}
            }

            Behavior on scale {
                enabled: MatusOverlays.barContent && MatusOverlays.barContent.revealProgress > 0.99

                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }
        }

        // Click hit area (oversized for easier targeting) — hover is
        // owned by the root pointer area, which tracks it gap-free
        MouseArea {
            anchors.fill: parent
            anchors.margins: -Math.round(4 * root.s)
            z: 2
            cursorShape: Qt.PointingHandCursor
            onClicked: root.focusWorkspace(cell.modelData)
        }
    }
}
