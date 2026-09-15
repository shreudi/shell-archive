pragma ComponentBehavior: Bound

import "WorkspacesWheel.js" as WheelHelper
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.Core
import qs.Components.Animations
import qs.Modules.Bar.Components
import qs.Modules.Bar.Widgets as BarWidgets

Item {
    id: root

    // --- Layout Scale State ---
    readonly property real s: Theming.paddingMultiplier
    readonly property real fs: Theming.fontMultiplier
    readonly property int pillPadH: Math.round(16 * s)
    readonly property int pillPadV: Math.round(8 * s)

    // --- Workspace Data ---
    // Workspaces are keyed by name
    property var wsMap: {
        const map = {};
        const all = Hyprland.workspaces.values;
        for (let i = 0; i < all.length; i++)
            map[all[i].name] = all[i];
        return map;
    }

    // Highest numbered workspace
    property int maxWorkspaceNumber: {
        let maxNumber = 0;
        const all = Hyprland.workspaces.values;
        for (let i = 0; i < all.length; i++) {
            const n = parseInt(all[i].name, 10);
            if (!isNaN(n) && n > maxNumber)
                maxNumber = n;
        }
        return maxNumber;
    }

    // Material mode always show a fixed number 6 workspace slots
    readonly property int wsShownCount: Math.min(6, Math.max(MatusConfig.appearance.wsMinCount, root.maxWorkspaceNumber))

    function focusWorkspace(wsName) {
        const quoted = wsName.replace(/\\/g, "\\\\").replace(/"/g, "\\\"");
        MatusLogger.log("Ws", "Focus: " + wsName);
        Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + quoted + "\" })");
    }

    implicitWidth: MatusConfig.appearance.wsStyle === "material" ? materialView.implicitWidth : gnomeView.implicitWidth
    implicitHeight: MatusConfig.appearance.wsStyle === "material" ? materialView.implicitHeight : gnomeView.implicitHeight

    // GNOME-style workspace dots view
    Item {
        id: gnomeView

        anchors.fill: parent
        visible: MatusConfig.appearance.wsStyle === "gnome"

        implicitWidth: row.implicitWidth + pillPadH * 2
        implicitHeight: row.implicitHeight + pillPadV * 2

        // Pill background fill
        Rectangle {
            anchors.fill: parent
            radius: Theming.radiusPill
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)
        }

        // Workspace dots row
        RowLayout {
            id: row

            anchors.centerIn: parent
            spacing: Math.round(6 * root.s)

            Repeater {
                // Only create this style when in gnome mode
                model: gnomeView.visible ? Math.max(MatusConfig.appearance.wsMinCount, root.maxWorkspaceNumber) : 0

                Rectangle {
                    id: wsDot

                    required property int index
                    property string wsName: String(wsDot.index + 1)

                    property var ws: root.wsMap[wsDot.wsName] || null

                    property bool isRelevant: ws ? (ws.active || (ws.toplevels && ws.toplevels.values && ws.toplevels.values.length > 0)) : false
                    property bool isActive: ws ? ws.active : false
                    property bool isOccupied: ws ? (!ws.active && ws.toplevels?.values?.length > 0) : false

                    visible: wsDot.index + 1 <= MatusConfig.appearance.wsMinCount || isRelevant
                    Layout.preferredWidth: visible ? (isActive ? Math.round(38 * root.s) : Math.round(8 * root.s)) : 0
                    Layout.preferredHeight: visible ? Math.round(8 * root.fs) : 0
                    Layout.alignment: Qt.AlignVCenter
                    radius: height / 2
                    color: wsDot.isActive ? Theming.primary : wsDot.isOccupied ? Theming.withAlpha(Theming.primary, Theming.opacityHint) : Theming.withAlpha(Theming.surfaceVariantOn, Theming.opacityHint)

                    Behavior on Layout.preferredWidth {
                        // Suppress animation while bar is not yet fully revealed to avoid stuttering on startup.
                        enabled: MatusOverlays.barContent && MatusOverlays.barContent.revealProgress > 0.99

                        MatusAnim {
                            type: MatusAnim.Emphasized
                        }
                    }

                    Behavior on color {
                        MatusBarColorAnimation {}
                    }

                    MouseArea {
                        anchors.fill: parent
                        anchors.margins: -Math.round(8 * root.s)
                        z: 2
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.focusWorkspace(wsDot.wsName)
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

    // Material-style workspace shapes
    BarWidgets.MaterialWorkspaces {
        id: materialView

        anchors.fill: parent
        visible: MatusConfig.appearance.wsStyle === "material"
        wsMap: root.wsMap
        shownCount: root.wsShownCount
    }

    // Scroll-to-cycle workspaces (delegates the filtering/sort/wrap logic to WorkspacesWheel.js)
    // Also add cursor shape pointing hand
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        z: 1
        cursorShape: Qt.PointingHandCursor

        onWheel: wheel => {
            if (MatusConfig.appearance.wsStyle === "material") {
                const targetName = WheelHelper.nextSequentialWorkspaceName(Hyprland.workspaces.values, wheel.angleDelta.y);
                if (!targetName)
                    return;

                root.focusWorkspace(targetName);
                return;
            }

            let targetWs = WheelHelper.nextVisibleWorkspace(Hyprland.workspaces.values, wheel.angleDelta.y);
            if (!targetWs)
                return;

            MatusLogger.log("Ws", "Scroll: " + targetWs.name);
            targetWs.activate();
        }
    }
}
