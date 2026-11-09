pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar
import qs.Modules.Bar.Components

// "workspace index": no shapes anywhere — the workspaces are
// numerals, and the one you are on is simply much bigger than the rest.
Item {
    id: root

    // --- Public API ---
    required property var wsMap
    required property int shownCount
    property int orientation: 0
    // Deprecated alias of orientation; delete in Phase A3 (see vertical-bar-widget-orientation.md).
    readonly property bool vertical: orientation === BarGeometry.Orientation.Vertical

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
        const n = parseInt(root.activeWsName, 10)
        return isNaN(n) ? 0 : n
    }

    // Sticky pager base — the page of shownCount slots containing the active workspace
    property int groupOffset: 0

    // Widest label across the visible page, for slot measurement — numeral
    // systems like Roman/counting rods write 10+ as multiple glyphs
    readonly property string widestLabel: {
        let widest = "1"
        for (let i = 0; i < root.shownCount; i++) {
            const label = root.labelFor(String(root.groupOffset + i + 1))
            if (label.length > widest.length)
                widest = label
        }
        return widest
    }

    // --- Functions ---
    // Numeral for a workspace: preset map entry (wsNumberMap[n-1]), falling
    // back to the plain number
    function labelFor(wsName) {
        const map = MatusConfig.bar.widgets.workspaces.numberMap
        const n = parseInt(wsName, 10)
        if (!isNaN(n) && n >= 1 && n <= map.length && String(map[n - 1]).length > 0)
            return String(map[n - 1])
        return wsName
    }

    // Focus a workspace by name, the name is Lua-quoted inside the dispatch expression.
    function focusWorkspace(wsName) {
        const quoted = wsName.replace(/\\/g, "\\\\").replace(/"/g, "\\\"")
        MatusLogger.log("Ws", "Clicked: " + wsName)
        Hyprland.dispatch("hl.dsp.focus({ workspace = \"" + quoted + "\" })")
    }

    function updateGroupOffset() {
        if (root.shownCount <= 0 || root.activeWsNumber < 1)
            return
        root.groupOffset = Math.floor((root.activeWsNumber - 1) / root.shownCount) * root.shownCount
    }

    implicitWidth: root.orientation === BarGeometry.Orientation.Vertical ? Theming.barPillHeight : (row.implicitWidth + root.pad * 2)
    implicitHeight: root.orientation === BarGeometry.Orientation.Vertical ? (col.implicitHeight + root.pad * 2) : Theming.barPillHeight
    width: implicitWidth
    height: implicitHeight

    Component.onCompleted: updateGroupOffset()
    onActiveWsNumberChanged: updateGroupOffset()
    onShownCountChanged: updateGroupOffset()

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

        visible: root.orientation !== BarGeometry.Orientation.Vertical
        x: root.pad
        anchors.verticalCenter: parent.verticalCenter

        Repeater {
            model: root.visible && root.orientation !== BarGeometry.Orientation.Vertical ? root.shownCount : 0

            delegate: IndexSlot {}
        }
    }

    Column {
        id: col

        visible: root.orientation === BarGeometry.Orientation.Vertical
        y: root.pad
        anchors.horizontalCenter: parent.horizontalCenter

        Repeater {
            model: root.visible && root.orientation === BarGeometry.Orientation.Vertical ? root.shownCount : 0

            delegate: IndexSlot {}
        }
    }

    component IndexSlot: Item {
        id: slot

        required property int index

        readonly property string wsName: String(root.groupOffset + slot.index + 1)
        readonly property var ws: root.wsMap[slot.wsName] ?? null
        readonly property bool isActive: slot.wsName === root.activeWsName
        readonly property bool isOccupied: slot.ws ? (!slot.ws.active && slot.ws.toplevels?.values?.length > 0) : false
        readonly property bool hovered: slotMouse.containsMouse

        width: root.orientation === BarGeometry.Orientation.Vertical ? (root.activeSize + root.hoverLift) : root.slotWidth
        height: root.orientation === BarGeometry.Orientation.Vertical ? root.slotWidth : (root.activeSize + root.hoverLift)

        // State typography: big bold accent when active, demi when occupied,
        // faint when empty — opacity carries the occupied/empty crossfade.
        // Like ii, growth animates font.pixelSize itself (never a scale
        // transform); QtRendering keeps that continuous resizing smooth —
        // hinted NativeRendering glyphs snap at integer sizes (bouncy).
        MatusText {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: root.orientation === BarGeometry.Orientation.Vertical ? 0 : (slot.hovered && !slot.isActive ? -root.hoverLift : 0)
            anchors.horizontalCenterOffset: root.orientation === BarGeometry.Orientation.Vertical && slot.hovered && !slot.isActive ? -root.hoverLift : 0
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter

            renderType: Text.QtRendering
            text: root.labelFor(slot.wsName)
            size: slot.isActive ? root.activeSize : root.restSize
            weight: slot.isActive ? MatusText.Weight.Bold : slot.isOccupied ? MatusText.Weight.DemiBold : MatusText.Weight.Regular
            features: ({
                    "tnum": 1
                })
            color: slot.isActive || slot.hovered ? Theming.primary : Theming.surfaceVariantOn
            opacity: slot.isActive ? MatusConfig.bar.widgets.workspaces.activeOpacity / 100 : slot.hovered ? 1 : slot.isOccupied ? 0.75 : 0.32

            Behavior on font.pixelSize {
                enabled: MatusOverlays.barContent && MatusOverlays.barContent.state.revealProgress > 0.99

                MatusAnim {
                    type: MatusAnim.DefaultEffects
                }
            }

            Behavior on opacity {
                enabled: MatusOverlays.barContent && MatusOverlays.barContent.state.revealProgress > 0.99

                MatusAnim {
                    type: MatusAnim.DefaultEffects
                }
            }

            Behavior on anchors.verticalCenterOffset {
                enabled: MatusOverlays.barContent && MatusOverlays.barContent.state.revealProgress > 0.99

                MatusAnim {
                    type: MatusAnim.DefaultEffects
                }
            }

            Behavior on anchors.horizontalCenterOffset {
                enabled: MatusOverlays.barContent && MatusOverlays.barContent.state.revealProgress > 0.99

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
            onClicked: root.focusWorkspace(slot.wsName)
        }
    }
}
