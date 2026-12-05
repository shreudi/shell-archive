pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Components.Animations
import qs.Components.Rows
import qs.Modules.Hub
import qs.Modules.UnifiedShell
import qs.Modules.Hub.Components

MatusConnectedRect {
    id: root

    property var tone: null

    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(0)
    readonly property bool _connected: MatusConfig.bar.mode === "connected"
    property real _cornerSize: root._connected ? MatusConfig.bar.roundCornerSize : MatusConfig.bar.island.roundCornerSize

    Layout.fillWidth: true
    implicitHeight: Math.round(260 * Theming.paddingMultiplier)
    color: root.effTone.row

    Behavior on _cornerSize {
        MatusAnim {
            type: MatusAnim.DefaultSpatial
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(14 * Theming.paddingMultiplier)
        spacing: Math.round(10 * Theming.spacingMultiplier)

        HubIllustratorHeader {
            icon: "line_curve"
            title: "Island notch"
            subtitle: root._connected ? "Notch fused into the connected bar frame" : "Notch pinned the top screen bezel"
            tone: root.effTone
        }

        // Mini screen at real pixel scale so island height and corner size map 1:1.
        ClippingRectangle {
            id: notchStage

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: Math.round(150 * Theming.paddingMultiplier)
            radius: Math.round(12 * Theming.radiusMultiplier)
            color: root.effTone.bg

            BlobField {
                anchors.fill: parent
                tint: Theming.surface
                floatTint: Theming.surface
                smoothing: 14
                shapes: {
                    const stageW = notchStage.width
                    const islandW = Math.min(stageW * 0.36, Math.round(240 * Theming.paddingMultiplier))
                    const islandH = MatusConfig.bar.island.height
                    const r = root._cornerSize
                    const x = (stageW - islandW) / 2
                    return [
                        {
                            "id": "islandEdge",
                            "x": x - r,
                            "y": -r,
                            "width": islandW + 2 * r,
                            "height": r,
                            "corners": {
                                "tl": 0,
                                "tr": 0,
                                "br": 0,
                                "bl": 0
                            }
                        },
                        {
                            "id": "island",
                            "x": x,
                            "y": 0,
                            "width": islandW,
                            "height": islandH,
                            "corners": {
                                "tl": 0,
                                "tr": 0,
                                "br": r,
                                "bl": r
                            },
                            "joins": "islandEdge",
                            "fuse": r,
                            "material": 1
                        }
                    ]
                }
            }

            BarIllustratorMarks {
                x: (notchStage.width - width) / 2
                y: (MatusConfig.bar.island.height - height) / 2
                tone: root.effTone
            }
        }
    }
}
