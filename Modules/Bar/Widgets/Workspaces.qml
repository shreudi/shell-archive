pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.Core
import qs.Modules.Bar.Widgets as BarWidgets
import "WorkspacesWheel.js" as WheelHelper

Item {
    id: root

    // --- Layout Scale State ---
    readonly property real s: Theming.paddingMultiplier
    readonly property real fs: Theming.fontMultiplier
    readonly property int pillPadH: Math.round(16 * s)
    readonly property int pillPadV: Math.round(8 * s)

    // --- Workspace Data ---
    // ponytail: map rebuilt on values change, O(N) total instead of O(M*N) per-dot scan
    property var wsMap: {
        var map = {};
        var all = Hyprland.workspaces.values;
        for (let i = 0; i < all.length; i++)
            map[all[i].id] = all[i];
        return map;
    }

    property int maxWorkspaceId: {
        var maxId = 0;
        var all = Hyprland.workspaces.values;
        for (let i = 0; i < all.length; i++)
            if (all[i].id > maxId)
                maxId = all[i].id;
        return maxId;
    }

    implicitWidth: MatusConfig.wsStyle === "material" ? materialView.implicitWidth : gnomeView.implicitWidth
    implicitHeight: MatusConfig.wsStyle === "material" ? materialView.implicitHeight : gnomeView.implicitHeight

    // GNOME-style workspace dots view
    Item {
        id: gnomeView

        anchors.fill: parent
        visible: MatusConfig.wsStyle === "gnome"

        implicitWidth: row.implicitWidth + pillPadH * 2
        implicitHeight: row.implicitHeight + pillPadV * 2

        // Pill background fill
        Rectangle {
            anchors.fill: parent
            radius: Theming.radiusPill
            color: Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.layerTransparency)
        }

        // Workspace dots row
        RowLayout {
            id: row

            anchors.centerIn: parent
            spacing: Math.round(6 * root.s)

            Repeater {
                // Only create dots when this view is active — avoids keeping a
                // second full set of reactive items alive on the bar hot path.
                model: gnomeView.visible ? Math.max(MatusConfig.wsMinCount, root.maxWorkspaceId) : 0

                Rectangle {
                    id: wsDot

                    required property int index
                    property int wsId: index + 1

                    property var ws: root.wsMap[wsDot.wsId] || null

                    property bool isRelevant: ws ? (ws.id > -1 && (ws.active || (ws.toplevels && ws.toplevels.values && ws.toplevels.values.length > 0))) : false
                    property bool isActive: ws ? ws.active : false
                    property bool isOccupied: ws ? (!ws.active && ws.toplevels?.values?.length > 0) : false

                    visible: wsId <= MatusConfig.wsMinCount || isRelevant
                    Layout.preferredWidth: visible ? (isActive ? Math.round(38 * root.s) : Math.round(8 * root.s)) : 0
                    Layout.preferredHeight: visible ? Math.round(8 * root.fs) : 0
                    Layout.alignment: Qt.AlignVCenter
                    radius: height / 2
                    color: wsDot.isActive ? Theming.primary : wsDot.isOccupied ? Theming.withAlpha(Theming.primary, Theming.opacityHint) : Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)

                    Behavior on Layout.preferredWidth {
                        // Suppress animation while bar is not yet fully revealed to avoid stuttering on startup.
                        enabled: MatusOverlays.barContent && MatusOverlays.barContent.revealProgress > 0.99

                        NumberAnimation {
                            duration: Theming.motionDurationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastSpatial
                        }
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: Theming.motionDurationFastEffects
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastEffects
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -Math.round(8 * root.s)
                        z: 2
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            MatusLogger.log("Ws", "Clicked: " + wsDot.wsId);
                            Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsDot.wsId + " })");
                        }
                    }

                    Connections {
                        function onActiveChanged() {
                            if (wsDot.isActive)
                                MatusLogger.log("Ws", "Active: " + wsDot.ws.name);
                        }

                        target: wsDot.ws
                        ignoreUnknownSignals: true
                    }
                }
            }
        }
    }

    // Material-style workspace shapes view
    BarWidgets.MaterialWorkspaces {
        id: materialView

        anchors.fill: parent
        visible: MatusConfig.wsStyle === "material"
        wsMap: root.wsMap
        maxWorkspaceId: root.maxWorkspaceId
    }

    // Scroll-to-cycle workspaces (delegates the filtering/sort/wrap logic to WorkspacesWheel.js)
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        z: 1

        onWheel: wheel => {
            let target = WheelHelper.nextVisibleWorkspace(Hyprland.workspaces.values, wheel.angleDelta.y);
            if (!target)
                return;

            MatusLogger.log("Ws", "Scroll: " + target.name);
            target.activate();
        }
    }
}
