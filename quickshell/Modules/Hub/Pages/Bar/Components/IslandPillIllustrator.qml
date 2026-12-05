pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Components.Animations
import qs.Components.Rows
import qs.Modules.Hub
import qs.Modules.Bar.Components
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

        HubIllustratorHeader {
            icon: "pill"
            title: "Island pill"
            subtitle: "Capsule pill floating"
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
                    spacing: root._groupStyle === "segmented" ? Math.round(2 * Theming.spacingMultiplier) : root._groupStyle === "pills" ? Math.round(MatusConfig.bar.groupPillSpacing * Theming.spacingMultiplier) : Theming.spacing

                    Behavior on spacing {
                        MatusAnim {
                            type: MatusAnim.DefaultSpatial
                        }
                    }

                    Repeater {
                        model: 3

                        delegate: MatusBarGroup {
                            id: groupSlot

                            required property int index

                            groupStyle: root._groupStyle
                            groupColor: Theming.barGroupColor
                            positionIndex: index
                            positionCount: 3
                            width: Math.round((index === 1 ? 46 : 32) * Theming.paddingMultiplier)
                            height: Math.min(Math.round(24 * Theming.paddingMultiplier), capsule.height - Math.round(8 * Theming.paddingMultiplier))

                            Rectangle {
                                anchors.centerIn: parent
                                width: Math.round(groupSlot.height * 0.48)
                                height: Math.round(3 * Theming.paddingMultiplier)
                                radius: height / 2
                                color: root._groupStyle === "none" ? root.effTone.acc : Theming.resolveBarGroupOnColor(MatusConfig.bar.groupColor)
                            }
                        }
                    }
                }
            }
        }
    }
}
