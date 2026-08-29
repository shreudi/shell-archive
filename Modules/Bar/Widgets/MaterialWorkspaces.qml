pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Components.Shapes
import qs.Modules.Bar.Components

Item {
    id: root

    // --- Public API ---
    required property var wsMap
    required property int shownCount

    // --- Layout Scale State ---
    readonly property real s: Theming.paddingMultiplier
    readonly property int pillPadLeft: Math.round(4 * root.s)
    readonly property int pillPadRight: Math.round(4 * root.s)

    readonly property real cellWidth: Math.round(25 * root.s)
    readonly property real cellSpacing: Math.round(8 * root.s)
    readonly property real cellHeight: Math.round(25 * root.s)

    // --- Constants ---
    // Fun shapes cycled through when a workspace becomes active (single source of truth).
    readonly property var funShapes: [MaterialShape.Shape.Slanted, MaterialShape.Shape.Arch, MaterialShape.Shape.Oval, MaterialShape.Shape.Pill, MaterialShape.Shape.Triangle, MaterialShape.Shape.Arrow, MaterialShape.Shape.Diamond, MaterialShape.Shape.Pentagon, MaterialShape.Shape.Gem, MaterialShape.Shape.VerySunny, MaterialShape.Shape.Sunny, MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Cookie7Sided, MaterialShape.Shape.Cookie9Sided, MaterialShape.Shape.Cookie12Sided, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.Clover8Leaf, MaterialShape.Shape.SoftBurst, MaterialShape.Shape.Ghostish]

    // --- Derived State ---
    // ponytail: material workspaces as a fixed-slot pager (caelestia-style groups):
    // slot i shows workspace groupOffset + i + 1, so ids past shownCount wrap back to position 1
    readonly property int activeWsId: {
        const all = Hyprland.workspaces.values;
        const active = all.find(ws => ws.active);
        return active ? active.id : 1;
    }
    readonly property int groupOffset: Math.floor((root.activeWsId - 1) / root.shownCount) * root.shownCount
    readonly property int activeWsIndex: root.activeWsId - root.groupOffset - 1

    // --- Hover & Trailing State ---
    // Hovered cell index, -1 once the pointer leaves the row so the hover
    // pill collapses back onto the active cell.
    property int hoveredIndex: -1
    readonly property real hoverTargetIndex: root.hoveredIndex >= 0 ? root.hoveredIndex : root.activeWsIndex

    // Dual-speed trailing indices per indicator (end4 AnimatedTabIndexPair
    // pattern): the lead races ahead while the follow lags behind, so a pill
    // anchored between the two stretches across the gap and contracts onto
    // the target cell.
    property real activeLead: root.activeWsIndex
    property real activeFollow: root.activeWsIndex
    property real hoverLead: root.hoverTargetIndex
    property real hoverFollow: root.hoverTargetIndex

    // Pill geometry from a trailing index pair: x pins to the trailing edge,
    // width spans exactly from the first cell's start to the last cell's end.
    function pillX(lead, follow) {
        return row.x + Math.min(lead, follow) * (root.cellWidth + root.cellSpacing);
    }

    function pillWidth(lead, follow) {
        return Math.abs(lead - follow) * (root.cellWidth + root.cellSpacing) + root.cellWidth;
    }

    // Nearest-cell mapping for the root hover area (end4 pattern): gap-free
    // index lookup, clamped so the pill padding still targets the edge cells.
    function cellIndexAt(mx) {
        const pitch = root.cellWidth + root.cellSpacing;
        const idx = Math.round((mx - row.x - root.cellWidth / 2) / pitch);
        return Math.max(0, Math.min(root.shownCount - 1, idx));
    }

    implicitWidth: row.implicitWidth + pillPadLeft + pillPadRight
    // Same pill height as the clock's material background pill
    implicitHeight: Math.round(34 * root.s)

    // Trailing index glides — lead races (100ms), follow lags (300ms); both
    // stay frozen until the bar reveal animation finishes.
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
        color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
    }

    // Hover affordance pill (end4 interaction indicator): trails the pointer
    // between cells carrying a subtle primary state-layer tint; collapses
    // back onto the active cell when the pointer leaves the row.
    Rectangle {
        id: hoverPill

        parent: root
        x: Math.round(root.pillX(root.hoverLead, root.hoverFollow))
        y: Math.round(row.y)
        width: Math.round(root.pillWidth(root.hoverLead, root.hoverFollow))
        height: root.cellHeight
        radius: height / 2
        color: "transparent"
        // Same visibility rules as the active pill — page math only holds for positive ids
        visible: root.activeWsId >= 1 && root.activeWsIndex >= 0 && root.activeWsIndex < root.shownCount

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

                NumberAnimation {
                    duration: Theming.motionDurationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }
            }
        }
    }

    // Trailing highlight that stretches between cells and contracts onto the
    // active workspace cell
    Rectangle {
        id: activePill

        parent: root
        x: Math.round(root.pillX(root.activeLead, root.activeFollow))
        y: Math.round(row.y)
        width: Math.round(root.pillWidth(root.activeLead, root.activeFollow))
        height: root.cellHeight
        radius: height / 2
        color: Theming.primary
        // Hidden on special workspaces — the page math only holds for positive ids
        visible: root.activeWsId >= 1 && root.activeWsIndex >= 0 && root.activeWsIndex < root.shownCount
    }

    // Workspace cells row
    Row {
        id: row

        x: root.pillPadLeft
        y: Math.round((parent.height - height) / 2)
        spacing: root.cellSpacing

        Repeater {
            model: root.visible ? root.shownCount : 0

            // Per-workspace delegate: shape morphs on active/occupied state
            Item {
                id: wsDot

                required property int index
                property int wsId: root.groupOffset + index + 1
                property var ws: root.wsMap[wsDot.wsId] || null

                property bool isActive: ws ? ws.active : false
                property bool isOccupied: ws ? (!ws.active && ws.toplevels?.values?.length > 0) : false

                property int currentShape: MaterialShape.Shape.Circle
                property real shapeScale: isActive ? 0.75 : (isOccupied ? 0.45 : 1 / 3)

                function applyShape() {
                    if (isActive)
                        currentShape = root.funShapes[Math.floor(Math.random() * root.funShapes.length)];
                    else
                        currentShape = isOccupied ? MaterialShape.Shape.Square : MaterialShape.Shape.Circle;
                }

                width: root.cellWidth
                height: root.cellHeight

                onIsActiveChanged: applyShape()
                // Page flips swap ids under slots, so occupancy can change without an active flip
                onIsOccupiedChanged: applyShape()

                Component.onCompleted: applyShape()

                // Morphing shape glyph — fun shape when active, square when occupied, circle when empty
                MaterialShape {
                    id: wsShape

                    anchors.centerIn: parent
                    implicitSize: wsDot.width
                    scale: wsDot.shapeScale
                    shape: wsDot.currentShape
                    color: wsDot.isActive ? Theming.primaryOn : (wsDot.isOccupied ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint) : Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint))

                    Behavior on color {
                        MatusBarColorAnimation {}
                    }

                    Behavior on scale {
                        enabled: MatusOverlays.barContent && MatusOverlays.barContent.revealProgress > 0.99

                        NumberAnimation {
                            duration: Theming.motionDurationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastSpatial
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
                    onClicked: {
                        MatusLogger.log("Ws", "Clicked: " + wsDot.wsId);
                        Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsDot.wsId + " })");
                    }
                }
            }
        }
    }

    // Pointer tracking surface (end4 single-area pattern): spans the whole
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
}
