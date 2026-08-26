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
    readonly property int pillPadH: Math.round(2 * s)
    readonly property int pillPadV: Math.round(3 * s)

    readonly property real cellWidth: Math.round(24 * root.s)
    readonly property real cellSpacing: Math.round(8 * root.s)
    readonly property real cellHeight: Math.round(24 * root.s)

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

    implicitWidth: row.implicitWidth + pillPadH * 2
    implicitHeight: row.implicitHeight + pillPadV * 2

    // Pill background fill
    Rectangle {
        anchors.fill: parent
        radius: Theming.radiusPill
        color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
    }

    // Sliding highlight that tracks the active workspace cell
    Rectangle {
        id: activePill

        parent: root
        x: Math.round(row.x + (root.activeWsIndex * (root.cellWidth + root.cellSpacing)))
        y: Math.round(row.y)
        width: root.cellWidth
        height: root.cellHeight
        radius: height / 2
        color: Theming.primary
        // Hidden on special workspaces — the page math only holds for positive ids
        visible: root.activeWsId >= 1 && root.activeWsIndex >= 0 && root.activeWsIndex < root.shownCount

        Behavior on x {
            enabled: MatusOverlays.barContent && MatusOverlays.barContent.revealProgress > 0.99

            NumberAnimation {
                duration: Theming.motionDurationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
            }
        }
    }

    // Workspace cells row
    Row {
        id: row

        x: Math.round((parent.width - width) / 2)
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
                property real shapeScale: isActive ? 0.70 : (isOccupied ? 0.45 : 1 / 3)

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
                    color: wsDot.isActive ? Theming.primaryOn : (wsDot.isOccupied ? Theming.withAlpha(Theming.primary, Theming.opacityHint) : Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint))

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

                // Click hit area (oversized for easier targeting)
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
}
