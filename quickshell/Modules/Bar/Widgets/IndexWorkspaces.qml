pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Components

// ii-p3drovfx style "workspace index": no shapes anywhere — the workspaces are
// numerals, and the one you are on is simply much bigger than the rest. Weight,
// size, color and opacity do all the work. State transitions ride ii's
// elementMoveFast (200ms expressive-effects), which maps 1:1 to MatusAnim.DefaultEffects.
// The numeral system is a preset map (workspaces.numberMap) copied from ii.
Item {
    id: root

    // --- Public API ---
    required property var wsMap
    required property int shownCount

    // --- Layout Scale State ---
    // Numerals scale off the pill height: active dominates, the rest whisper
    readonly property real activeSize: Math.round(Theming.barPillHeight * 0.52)
    readonly property real restSize: Math.max(Math.round(9 * Theming.fontMultiplier), Math.round(Theming.barPillHeight * 0.3))
    readonly property real hoverLift: Math.round(Theming.barPillHeight * 0.08)
    // Content breathing room — the slot pill is painted by the group chrome
    readonly property real pad: Math.round(8 * Theming.paddingMultiplier)
    // Fixed slot width so switching the big numeral never reflows the row,
    // sized from the widest possible label measured at active size
    readonly property real slotWidth: Math.max(Math.round(Theming.barPillHeight * 0.46), Math.ceil(widestMetrics.implicitWidth) + Math.round(6 * Theming.paddingMultiplier))

    // --- Workspace State ---
    readonly property string activeWsName: Hyprland.focusedWorkspace?.name ?? ""
    // 0 when the focused workspace is named
    readonly property int activeWsNumber: {
        const n = parseInt(root.activeWsName, 10);
        return isNaN(n) ? 0 : n;
    }

    // Sticky pager base — the page of shownCount slots containing the active workspace
    property int groupOffset: 0

    // Displayed names the pager window groupOffset+1 .. groupOffset+shownCount.
    readonly property var wsNames: {
        const names = [];
        for (let i = 0; i < root.shownCount; i++)
            names.push(String(root.groupOffset + i + 1));
        return names;
    }

    // Widest label across the visible page, for slot measurement — numeral
    // systems like Roman/counting rods write 10+ as multiple glyphs
    readonly property string widestLabel: {
        let widest = "1";
        for (let i = 0; i < root.shownCount; i++) {
            const label = root.labelFor(String(root.groupOffset + i + 1));
            if (label.length > widest.length)
                widest = label;
        }
        return widest;
    }

    // --- Functions ---
    // Numeral for a workspace: preset map entry (wsNumberMap[n-1]), falling
    // back to the plain number
    function labelFor(wsName) {
        const map = MatusConfig.bar.widgets.workspaces.numberMap;
        const n = parseInt(wsName, 10);
        if (!isNaN(n) && n >= 1 && n <= map.length && String(map[n - 1]).length > 0)
            return String(map[n - 1]);
        return wsName;
    }

    // Focus a workspace by name, the name is Lua-quoted inside the dispatch expression.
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

    implicitWidth: row.implicitWidth + root.pad * 2
    implicitHeight: Theming.barPillHeight
    width: implicitWidth
    height: implicitHeight

    Component.onCompleted: updateGroupOffset()
    onActiveWsNumberChanged: updateGroupOffset()

    // Hidden metrics text measuring the widest label at active size
    MatusText {
        id: widestMetrics

        visible: false
        text: root.widestLabel
        size: root.activeSize
        weight: MatusText.Weight.Bold
        features: ({
                "tnum": 1
            })
    }

    // Workspace numeral slots
    Row {
        id: row

        x: root.pad
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: root.visible ? root.wsNames : []

            delegate: IndexSlot {}
        }
    }

    component IndexSlot: Item {
        id: slot

        required property string modelData

        readonly property var ws: root.wsMap[slot.modelData] ?? null
        readonly property bool isActive: slot.modelData === root.activeWsName
        readonly property bool isOccupied: slot.ws ? (!slot.ws.active && slot.ws.toplevels?.values?.length > 0) : false
        readonly property bool hovered: slotMouse.containsMouse

        width: root.slotWidth
        height: root.activeSize + root.hoverLift

        // State typography: big bold accent when active, demi when occupied,
        // faint when empty — opacity carries the occupied/empty crossfade.
        // Like ii, growth animates font.pixelSize itself (never a scale
        // transform); QtRendering keeps that continuous resizing smooth —
        // hinted NativeRendering glyphs snap at integer sizes (bouncy).
        MatusText {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: slot.hovered && !slot.isActive ? -root.hoverLift : 0

            renderType: Text.QtRendering
            text: root.labelFor(slot.modelData)
            size: slot.isActive ? root.activeSize : root.restSize
            weight: slot.isActive ? MatusText.Weight.Bold : slot.isOccupied ? MatusText.Weight.DemiBold : MatusText.Weight.Regular
            features: ({
                    "tnum": 1
                })
            color: slot.isActive || slot.hovered ? Theming.primary : Theming.surfaceVariantOn
            opacity: slot.isActive ? MatusConfig.bar.widgets.workspaces.activeOpacity / 100 : slot.hovered ? 1 : slot.isOccupied ? 0.75 : 0.32

            Behavior on font.pixelSize {
                enabled: MatusOverlays.barContent && MatusOverlays.barContent.revealProgress > 0.99

                MatusAnim {
                    type: MatusAnim.DefaultEffects
                }
            }

            Behavior on opacity {
                enabled: MatusOverlays.barContent && MatusOverlays.barContent.revealProgress > 0.99

                MatusAnim {
                    type: MatusAnim.DefaultEffects
                }
            }

            Behavior on anchors.verticalCenterOffset {
                enabled: MatusOverlays.barContent && MatusOverlays.barContent.revealProgress > 0.99

                MatusAnim {
                    type: MatusAnim.DefaultEffects
                }
            }

            Behavior on color {
                MatusBarColorAnimation {}
            }
        }

        // Click + hover hit area
        MouseArea {
            id: slotMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.focusWorkspace(slot.modelData)
        }
    }
}
