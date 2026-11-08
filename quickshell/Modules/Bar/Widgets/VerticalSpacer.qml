import QtQuick
import QtQuick.Layouts
import qs.Core

// Thin vertical line separator for visual grouping in the bar.
Item {
    id: root

    // Pure separator — never draws background group chrome in any bar mode.
    readonly property bool noChrome: true
    property string groupStyle: MatusConfig.bar.groupStyle

    readonly property int padH: Math.round(4 * Theming.paddingMultiplier)

    // --- Public API ---
    property bool vertical: false

    implicitWidth: root.vertical ? Theming.barPillHeight : 1 + padH * 2
    implicitHeight: root.vertical ? 1 + padH * 2 : Theming.barPillHeight
    width: implicitWidth
    height: implicitHeight

    Layout.fillHeight: root.vertical

    Rectangle {
        anchors.centerIn: parent
        width: root.vertical ? Math.round(0.5 * Theming.barPillHeight) : 1
        height: root.vertical ? 1 : Math.round(0.5 * Theming.barPillHeight)
        color: root.groupStyle === "none" ? Theming.surfaceOn : Theming.outlineVariant
    }
}
