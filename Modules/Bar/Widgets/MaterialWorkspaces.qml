pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Components.Shapes

Item {
    id: root

    // --- Public API ---
    required property var wsMap
    required property int maxWorkspaceId

    // --- Layout Scale State ---
    readonly property real s: Theming.paddingMultiplier
    readonly property int pillPadH: Math.round(2 * s)
    readonly property int pillPadV: Math.round(3 * s)

    readonly property real cellWidth: Math.round(24 * root.s)
    readonly property real cellSpacing: Math.round(8 * root.s)
    readonly property real cellHeight: Math.round(24 * root.s)

    // ponytail: simplified material workspaces — count up to maxWorkspaceId with uniform cells, sliding active pill sibling
    readonly property int activeWsId: {
        var all = Hyprland.workspaces.values;
        for (let i = 0; i < all.length; i++) {
            if (all[i].active)
                return all[i].id;
        }
        return 1;
    }
    readonly property int activeWsIndex: root.activeWsId - 1

    implicitWidth: row.implicitWidth + pillPadH * 2
    implicitHeight: row.implicitHeight + pillPadV * 2

    Rectangle {
        anchors.fill: parent
        radius: Theming.radiusPill
        color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
    }

    Rectangle {
        id: activePill

        parent: root
        x: Math.round(row.x + (root.activeWsIndex * (root.cellWidth + root.cellSpacing)))
        y: Math.round(row.y)
        width: root.cellWidth
        height: root.cellHeight
        radius: height / 2
        color: Theming.primary
        visible: root.activeWsIndex >= 0 && root.activeWsIndex < Math.max(MatusConfig.wsMinCount, root.maxWorkspaceId)

        Behavior on x {
            enabled: MatusOverlays.barContent && MatusOverlays.barContent.revealProgress > 0.99

            NumberAnimation {
                duration: Theming.motionDurationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
            }
        }
    }

    Row {
        id: row

        x: Math.round((parent.width - width) / 2)
        y: Math.round((parent.height - height) / 2)
        spacing: root.cellSpacing

        Repeater {
            model: Math.max(MatusConfig.wsMinCount, root.maxWorkspaceId)

            Item {
                id: wsDot

                required property int index
                property int wsId: index + 1
                property var ws: root.wsMap[wsDot.wsId] || null

                property bool isActive: ws ? ws.active : false
                property bool isOccupied: ws ? (!ws.active && ws.toplevels?.values?.length > 0) : false

                property int currentShape: MaterialShape.Shape.Circle
                property real shapeScale: isActive ? 0.65 : (isOccupied ? 0.45 : 1 / 3)

                width: root.cellWidth
                height: root.cellHeight

                onIsActiveChanged: {
                    if (isActive) {
                        var shapes = [MaterialShape.Shape.Slanted, MaterialShape.Shape.Arch, MaterialShape.Shape.Oval, MaterialShape.Shape.Pill, MaterialShape.Shape.Triangle, MaterialShape.Shape.Arrow, MaterialShape.Shape.Diamond, MaterialShape.Shape.Pentagon, MaterialShape.Shape.Gem, MaterialShape.Shape.VerySunny, MaterialShape.Shape.Sunny, MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Cookie7Sided, MaterialShape.Shape.Cookie9Sided, MaterialShape.Shape.Cookie12Sided, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.Clover8Leaf, MaterialShape.Shape.SoftBurst, MaterialShape.Shape.Ghostish];
                        currentShape = shapes[Math.floor(Math.random() * shapes.length)];
                    } else {
                        currentShape = isOccupied ? MaterialShape.Shape.Square : MaterialShape.Shape.Circle;
                    }
                }

                onIsOccupiedChanged: {
                    if (!isActive) {
                        currentShape = isOccupied ? MaterialShape.Shape.Square : MaterialShape.Shape.Circle;
                    }
                }

                Component.onCompleted: {
                    if (isActive) {
                        var shapes = [MaterialShape.Shape.Slanted, MaterialShape.Shape.Arch, MaterialShape.Shape.Oval, MaterialShape.Shape.Pill, MaterialShape.Shape.Triangle, MaterialShape.Shape.Arrow, MaterialShape.Shape.Diamond, MaterialShape.Shape.Pentagon, MaterialShape.Shape.Gem, MaterialShape.Shape.VerySunny, MaterialShape.Shape.Sunny, MaterialShape.Shape.Cookie4Sided, MaterialShape.Shape.Cookie6Sided, MaterialShape.Shape.Cookie7Sided, MaterialShape.Shape.Cookie9Sided, MaterialShape.Shape.Cookie12Sided, MaterialShape.Shape.Clover4Leaf, MaterialShape.Shape.Clover8Leaf, MaterialShape.Shape.SoftBurst, MaterialShape.Shape.Ghostish];
                        currentShape = shapes[Math.floor(Math.random() * shapes.length)];
                    } else {
                        currentShape = isOccupied ? MaterialShape.Shape.Square : MaterialShape.Shape.Circle;
                    }
                }

                MaterialShape {
                    id: wsShape

                    anchors.centerIn: parent
                    implicitSize: wsDot.width
                    scale: wsDot.shapeScale
                    shape: wsDot.currentShape
                    color: wsDot.isActive ? Theming.primaryOn : (wsDot.isOccupied ? Theming.withAlpha(Theming.primary, Theming.opacityHint) : Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint))

                    Behavior on color {
                        ColorAnimation {
                            duration: Theming.motionDurationFastEffects
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastEffects
                        }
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
