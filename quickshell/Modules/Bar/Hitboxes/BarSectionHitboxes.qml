pragma ComponentBehavior: Bound

import QtQuick

// The three isolated-section input hitboxes, laid out as children of
// BarContent's contentArea so their rects are contentArea-local.
Item {
    id: root

    // --- Public API ---
    property var geometry: null
    property var state: null
    property real areaAlongSize: 0
    property real leftAlongSize: 0
    property real middleAlongSize: 0
    property real rightAlongSize: 0
    property bool hasLeft: false
    property bool hasMiddle: false
    property bool hasRight: false

    property alias leftHitbox: leftSectionHitbox
    property alias middleHitbox: middleSectionHitbox
    property alias rightHitbox: rightSectionHitbox

    // Mask items consumed by ShellMask: null while the bar is hidden or the
    // mode is not isolated, so the active-time predicate lives here beside
    // the state it reads.
    readonly property bool _revealed: root.state && (!root.state.effectiveAutoHide || root.state.barReveal)
    readonly property Item leftMaskItem: _revealed && root.geometry.isIsolated && root.hasLeft ? leftSectionHitbox : null
    readonly property Item middleMaskItem: _revealed && root.geometry.isIsolated && root.hasMiddle ? middleSectionHitbox : null
    readonly property Item rightMaskItem: _revealed && root.geometry.isIsolated && root.hasRight ? rightSectionHitbox : null

    anchors.fill: parent

    BarSectionHitbox {
        id: leftSectionHitbox

        geometry: root.geometry
        state: root.state
        alongPos: 0
        alongSize: root.leftAlongSize
        available: root.hasLeft
    }

    BarSectionHitbox {
        id: middleSectionHitbox

        geometry: root.geometry
        state: root.state
        alongPos: (root.areaAlongSize - root.middleAlongSize) / 2
        alongSize: root.middleAlongSize
        available: root.hasMiddle
    }

    BarSectionHitbox {
        id: rightSectionHitbox

        geometry: root.geometry
        state: root.state
        alongPos: root.areaAlongSize - root.rightAlongSize
        alongSize: root.rightAlongSize
        available: root.hasRight
    }
}
