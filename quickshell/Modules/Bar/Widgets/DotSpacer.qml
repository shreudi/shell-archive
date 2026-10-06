import QtQuick
import qs.Core

// Small circular dot separator for visual grouping in the bar.
Item {
    id: root

    // Pure separator — never draws background group chrome in any bar mode.
    readonly property bool noChrome: true
    property string groupStyle: MatusConfig.bar.groupStyle

    readonly property real dotSize: Math.round(5 * Theming.paddingMultiplier)
    readonly property real padH: Math.round(4 * Theming.paddingMultiplier)

    implicitWidth: dotSize + padH * 2
    implicitHeight: Theming.barPillHeight
    width: implicitWidth
    height: implicitHeight

    Rectangle {
        anchors.centerIn: parent
        width: root.dotSize
        height: root.dotSize
        radius: root.dotSize / 2
        color: root.groupStyle === "none" ? Theming.surfaceOn : Theming.outlineVariant
    }
}
