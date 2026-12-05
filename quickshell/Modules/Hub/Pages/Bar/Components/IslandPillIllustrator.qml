pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Components.Rows
import qs.Modules.Hub
import qs.Modules.Hub.Components

MatusConnectedRect {
    id: root

    property var tone: null

    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(0)
    readonly property string _groupStyle: MatusConfig.bar.island.groupStyle

    Layout.fillWidth: true
    implicitHeight: Math.round(260 * Theming.paddingMultiplier)
    color: root.effTone.row

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(14 * Theming.paddingMultiplier)
        spacing: Math.round(10 * Theming.spacingMultiplier)

        BarIllustratorHeader {
            icon: "pill"
            title: "Island pill"
            subtitle: "Capsule floating beside the screen edge"
            tone: root.effTone
        }

        // Mini screen at real pixel scale so island height and edge margin map 1:1.
        ClippingRectangle {
            id: pillStage

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: Math.round(150 * Theming.paddingMultiplier)
            radius: Math.round(12 * Theming.radiusMultiplier)
            color: root.effTone.bg

            // Floating capsule: full-stadium at rest (real pillShape radius = height / 2)
            Rectangle {
                id: capsule

                x: (parent.width - width) / 2
                y: Math.min(MatusConfig.bar.island.edgeMargin, parent.height - height - Math.round(10 * Theming.paddingMultiplier))
                width: Math.min(parent.width * 0.62, Math.round(320 * Theming.paddingMultiplier))
                height: MatusConfig.bar.island.height
                radius: height / 2
                color: Theming.surface
                clip: true

                Row {
                    anchors.centerIn: parent
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    // Separate glance pills
                    Repeater {
                        model: root._groupStyle === "pills" ? 3 : 0

                        delegate: Rectangle {
                            required property int index

                            width: Math.round(24 * Theming.paddingMultiplier)
                            height: Math.round(10 * Theming.paddingMultiplier)
                            radius: height / 2
                            color: root.effTone.pill
                        }
                    }

                    // Fused glance strip
                    Rectangle {
                        visible: root._groupStyle === "segmented"
                        width: Math.round(84 * Theming.paddingMultiplier)
                        height: Math.round(10 * Theming.paddingMultiplier)
                        radius: height / 2
                        color: root.effTone.pill

                        BarIllustratorMarks {
                            anchors.centerIn: parent
                            markWidth: Math.round(6 * Theming.paddingMultiplier)
                            spacing: Math.round(5 * Theming.spacingMultiplier)
                            tone: root.effTone
                        }
                    }

                    // Bare glance dots
                    BarIllustratorMarks {
                        visible: root._groupStyle === "none"
                        tone: root.effTone
                    }
                }
            }
        }
    }
}
