import QtQuick
import qs.Core

// Repeater-based bar section that loads widgets from a layout model.
// The caller sets anchors (left/right/horizontalCenter) and verticalCenter.
// barWindow must provide isWidgetVisible(widgetId) and getWidgetUrl(widgetId).
Row {
    id: section

    property var barWindow: null
    property var layout: []

    spacing: Theming.spacing

    Repeater {
        model: section.layout

        delegate: Loader {
            required property string modelData

            active: section.barWindow ? section.barWindow.isWidgetVisible(modelData) : true
            visible: active
            y: (section.height - height) / 2
            source: section.barWindow ? section.barWindow.getWidgetUrl(modelData) : ""
        }
    }
}
