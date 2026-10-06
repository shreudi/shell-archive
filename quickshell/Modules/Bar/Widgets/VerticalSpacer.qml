import QtQuick
import qs.Core

// Thin vertical line separator for visual grouping in the bar.
Item {
    id: root

    // Pure separator — never draws background group chrome in any bar mode.
    readonly property bool noChrome: true
    property string groupStyle: MatusConfig.bar.groupStyle

    readonly property int padH: Math.round(4 * Theming.paddingMultiplier)

    implicitWidth: 1 + padH * 2
    implicitHeight: Theming.barPillHeight
    width: implicitWidth
    height: implicitHeight

    Rectangle {
        anchors.centerIn: parent
        width: 1
        height: Math.round(0.5 * Theming.barPillHeight)
        color: root.groupStyle === "none" ? Theming.surfaceOn : Theming.outlineVariant
    }
}
