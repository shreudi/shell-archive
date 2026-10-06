pragma ComponentBehavior: Bound

import "WorkspacesWheel.js" as WheelHelper
import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Modules.Bar.Components
import qs.Modules.Bar.Widgets as BarWidgets

Item {
    id: root

    // --- Layout Scale State ---
    readonly property real s: Theming.paddingMultiplier
    readonly property real fs: Theming.fontMultiplier
    // Content breathing room — the slot pill is painted by the group chrome
    readonly property int padH: Math.round(16 * s)

    // --- Workspace Data ---
    // Workspaces are keyed by name; updated together on workspace list changes
    property var wsMap: ({})
    property int maxWorkspaceNumber: 0

    // Material and index modes show a fixed number of slots (at most 6)
    readonly property int wsShownCount: Math.min(6, Math.max(MatusConfig.bar.widgets.workspaces.minCount, root.maxWorkspaceNumber))

    // The view matching the configured workspace style
    readonly property Item activeView: MatusConfig.bar.widgets.workspaces.style === "material" ? materialView : MatusConfig.bar.widgets.workspaces.style === "index" ? indexView : gnomeView

    // --- Functions ---
    function updateWorkspaceData() {
        const all = Hyprland.workspaces.values;
        const map = {};
        let maxNumber = 0;
        const tempValues = MatusLockService.temporaryWorkspaces ? Object.values(MatusLockService.temporaryWorkspaces) : [];
        for (let i = 0; i < all.length; i++) {
            const ws = all[i];
            const n = parseInt(ws.name, 10);
            if (!isNaN(n) && tempValues.indexOf(n) !== -1)
                continue;
            if (ws.id > MatusLockService.workspaceIdSentinel)
                continue;
            map[ws.name] = ws;
            if (!isNaN(n) && n > maxNumber)
                maxNumber = n;
        }
        root.wsMap = map;
        root.maxWorkspaceNumber = maxNumber;
    }

    function focusWorkspace(wsName) {
        const quoted = wsName.replace(/\\/g, "\\\\").replace(/"/g, "\\\"");
        MatusLogger.log("Ws", "Focus: " + wsName);
        Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + quoted + "\" })");
    }

    implicitWidth: activeView.implicitWidth
    implicitHeight: activeView.implicitHeight
    width: implicitWidth
    height: implicitHeight

    Component.onCompleted: root.updateWorkspaceData()

    Connections {
        function onValuesChanged() {
            root.updateWorkspaceData();
        }

        target: Hyprland.workspaces
    }

    // Re-lock may reuse a workspace number without a list change — refresh the exclusion on lock.
    Connections {
        function onLockInitiated() {
            root.updateWorkspaceData();
        }

        target: MatusLockService
    }

    // GNOME-style workspace dots view
    Item {
        id: gnomeView

        anchors.fill: parent
        visible: MatusConfig.bar.widgets.workspaces.style === "gnome"

        implicitWidth: row.implicitWidth + padH * 2
        implicitHeight: Theming.barPillHeight

        // Workspace dots row
        RowLayout {
            id: row

            anchors.centerIn: parent
            spacing: Math.round(6 * root.s)

            Repeater {
                // Only create this style when in gnome mode
                model: gnomeView.visible ? Math.max(MatusConfig.bar.widgets.workspaces.minCount, root.maxWorkspaceNumber) : 0

                Rectangle {
                    id: wsDot

                    required property int index
                    property string wsName: String(wsDot.index + 1)

                    property var ws: root.wsMap[wsDot.wsName] || null

                    property bool isRelevant: ws ? (ws.active || (ws.toplevels && ws.toplevels.values && ws.toplevels.values.length > 0)) : false
                    property bool isActive: ws ? ws.active : false
                    property bool isOccupied: ws ? (!ws.active && ws.toplevels?.values?.length > 0) : false

                    visible: wsDot.index + 1 <= MatusConfig.bar.widgets.workspaces.minCount || isRelevant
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
                }
            }
        }
    }

    // Material-style workspace shapes
    BarWidgets.MaterialWorkspaces {
        id: materialView

        anchors.fill: parent
        visible: MatusConfig.bar.widgets.workspaces.style === "material"
        wsMap: root.wsMap
        shownCount: root.wsShownCount
    }

    // ii-p3drovfx style text index view
    IndexWorkspaces {
        id: indexView

        anchors.fill: parent
        visible: MatusConfig.bar.widgets.workspaces.style === "index"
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
            if (MatusConfig.bar.widgets.workspaces.style === "gnome") {
                let targetWs = WheelHelper.nextVisibleWorkspace(Hyprland.workspaces.values, wheel.angleDelta.y);
                if (!targetWs)
                    return;

                MatusLogger.log("Ws", "Scroll: " + targetWs.name);
                targetWs.activate();
                return;
            }

            // Material and index styles cycle sequentially
            const targetName = WheelHelper.nextSequentialWorkspaceName(Hyprland.workspaces.values, wheel.angleDelta.y);
            if (!targetName)
                return;

            root.focusWorkspace(targetName);
        }
    }
}
