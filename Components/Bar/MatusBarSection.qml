import QtQuick
import qs.Core

// Repeater-based bar section that loads widgets from a layout model.
// The caller sets anchors (left/right/horizontalCenter) and verticalCenter.
// barWindow must provide isWidgetVisible(widgetId) and getWidgetUrl(widgetId).
Item {
    id: section

    // --- Public API ---
    property var barWindow: null
    property var layout: []
    // Pin the middle widget to the section's horizontal center when the layout
    // has an odd count; the remaining widgets flank it as symmetric halves.
    // Only meaningful for a section anchored by horizontalCenter (the bar middle).
    property bool pinCenterWidget: false

    // --- Layout State ---
    readonly property int midIndex: Math.floor(layout.length / 2)
    readonly property bool centerPinned: pinCenterWidget && layout.length % 2 === 1 && layout.length > 0
    readonly property var leftHalf: centerPinned ? layout.slice(0, midIndex) : []
    readonly property var rightHalf: centerPinned ? layout.slice(midIndex + 1) : []

    // --- Geometry ---
    // In pinned mode the section collapses to zero width so its horizontal
    // center (where the caller anchors) coincides with the middle widget; the
    // halves extend past the section edges and need no width declared here.
    implicitWidth: centerPinned ? 0 : normalRow.implicitWidth
    implicitHeight: centerPinned ? Math.max(middleLoader.implicitHeight, Math.max(leftRow.implicitHeight, rightRow.implicitHeight)) : normalRow.implicitHeight
    width: implicitWidth
    height: implicitHeight

    // Plain sequential layout — left / right / even-count middle
    Row {
        id: normalRow

        visible: !section.centerPinned
        spacing: Theming.spacing

        Repeater {
            model: section.centerPinned ? [] : section.layout
            delegate: WidgetLoader {}
        }
    }

    // Left half — anchored to the middle widget's left edge
    Row {
        id: leftRow

        visible: section.centerPinned
        spacing: Theming.spacing
        anchors.verticalCenter: parent.verticalCenter
        anchors.right: middleLoader.left
        anchors.rightMargin: Theming.spacing

        Repeater {
            model: section.leftHalf
            delegate: WidgetLoader {}
        }
    }

    // The centered widget itself
    Loader {
        id: middleLoader

        visible: section.centerPinned
        active: section.centerPinned
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.verticalCenter: parent.verticalCenter
        source: section.centerPinned && section.barWindow ? section.barWindow.getWidgetUrl(section.layout[section.midIndex]) : ""
    }

    // Right half — anchored to the middle widget's right edge
    Row {
        id: rightRow

        visible: section.centerPinned
        spacing: Theming.spacing
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: middleLoader.right
        anchors.leftMargin: Theming.spacing

        Repeater {
            model: section.rightHalf
            delegate: WidgetLoader {}
        }
    }

    // Shared loader delegate. `parent` resolves to the containing Row, so the
    // same vertical-centering math works for every Repeater.
    component WidgetLoader: Loader {
        required property string modelData

        active: section.barWindow ? section.barWindow.isWidgetVisible(modelData) : true
        visible: active
        y: (parent.height - height) / 2
        source: section.barWindow ? section.barWindow.getWidgetUrl(modelData) : ""
    }
}
