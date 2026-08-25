import QtQuick
import qs.Core

MatusConnectedRect {
    id: root

    // --- Public API ---
    property string iconName: ""
    property string iconActiveName: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool showIconCircle: true
    default property alias contentChildren: rowLayout.rightChildren

    // --- Layout & Geometry ---
    // Participates in group rounding only when part of a connected group.
    connected: root.first || root.last

    // Implicit mirrors keep ColumnLayout-managed instances sized from live
    // bindings — without them the layout captures a one-shot fallback hint
    // that silently collapses after StackView hide/show cycles.
    width: parent.width
    implicitWidth: parent ? parent.width : 0
    height: Theming.rowHeightTall
    implicitHeight: Theming.rowHeightTall

    MatusRowLayout {
        id: rowLayout

        title: root.title
        subtitle: root.subtitle
        iconName: root.iconName
        iconActiveName: root.iconActiveName
        active: root.active
        showIconCircle: root.showIconCircle
    }
}
