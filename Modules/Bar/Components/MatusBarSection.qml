import QtQuick
import qs.Core

// Repeater-based bar section that loads widgets from a layout model.
// The caller sets anchors (left/right/horizontalCenter) and verticalCenter.
// bar must provide isWidgetVisible(widgetId) and getWidgetUrl(widgetId).
// Each slot is wrapped in a MatusBarGroup; inter-group spacing follows
// MatusConfig.bar.groupStyle (end4: positive gap, near-zero merged, negative
// segmented overlap).
Item {
    id: section

    // --- Public API ---
    property var bar: null
    property var layout: []
    // Pin the middle widget to the section's horizontal center when the layout
    // has an odd count; the remaining widgets flank it as symmetric halves.
    // Only meaningful for a section anchored by horizontalCenter (the bar middle).
    property bool pinCenterWidget: false

    // --- Layout State ---
    readonly property string groupStyle: MatusConfig.bar.groupStyle
    // Inter-group spacing: today's pill gap, near-touching merged pills, or a
    // 1px negative overlap so segmented borders fuse into one.
    readonly property real groupSpacing: groupStyle === "pills" ? Theming.spacing : groupStyle === "segmented" ? -Math.round(Theming.spacingMultiplier) : Math.round(2 * Theming.spacingMultiplier)
    readonly property int midIndex: Math.floor(layout.length / 2)
    readonly property bool centerPinned: pinCenterWidget && layout.length % 2 === 1 && layout.length > 0
    readonly property var leftHalf: centerPinned ? layout.slice(0, midIndex) : []
    readonly property var rightHalf: centerPinned ? layout.slice(midIndex + 1) : []

    // --- Geometry ---
    // In pinned mode the section collapses to zero width so its horizontal
    // center (where the caller anchors) coincides with the middle widget; the
    // halves extend past the section edges and need no width declared here.
    implicitWidth: centerPinned ? 0 : normalRow.implicitWidth
    implicitHeight: centerPinned ? Math.max(middleGroup.implicitHeight, leftRow.implicitHeight, rightRow.implicitHeight) : normalRow.implicitHeight
    width: implicitWidth
    height: implicitHeight

    // Plain sequential layout — left / right / even-count middle
    Row {
        id: normalRow

        visible: !section.centerPinned
        spacing: section.groupSpacing

        Repeater {
            model: section.centerPinned ? [] : section.layout
            delegate: GroupSlot {}
        }
    }

    // Left half — anchored to the middle widget's left edge
    Row {
        id: leftRow

        visible: section.centerPinned
        spacing: section.groupSpacing
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: middleGroup.left
        anchors.rightMargin: section.groupSpacing

        Repeater {
            model: section.leftHalf
            delegate: GroupSlot {}
        }
    }

    // The centered widget itself
    MatusBarGroup {
        id: middleGroup

        visible: section.centerPinned
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter

        Loader {
            id: middleLoader

            active: section.centerPinned
            source: section.centerPinned && section.bar ? section.bar.getWidgetUrl(section.layout[section.midIndex]) : ""
            onLoaded: middleGroup.widgetStyle = item && item.hasOwnProperty("widgetStyle") ? item.widgetStyle : "auto"
        }
    }

    // Right half — anchored to the middle widget's right edge
    Row {
        id: rightRow

        visible: section.centerPinned
        spacing: section.groupSpacing
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: middleGroup.right
        anchors.leftMargin: section.groupSpacing

        Repeater {
            model: section.rightHalf
            delegate: GroupSlot {}
        }
    }

    // One group-wrapped widget slot. positionCount comes from the containing
    // Row's child count so the same delegate serves every Repeater.
    component GroupSlot: MatusBarGroup {
        id: slot

        required property string modelData
        required property int index

        positionIndex: slot.index
        positionCount: parent.children.length
        y: (parent.height - height) / 2

        Loader {
            active: section.bar ? section.bar.isWidgetVisible(slot.modelData) : true
            source: section.bar ? section.bar.getWidgetUrl(slot.modelData) : ""
            onLoaded: slot.widgetStyle = item && item.hasOwnProperty("widgetStyle") ? item.widgetStyle : "auto"
        }
    }
}
