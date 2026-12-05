pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Rows
import qs.Modules.Hub
import qs.Modules.Hub.Components

MatusConnectedRect {
    id: root

    property var tone: null
    property string style: "free"
    property bool transparentPreview: false

    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(0)
    readonly property real _shadowFactor: Math.max(0, Math.min(100, MatusConfig.bar.shadowStrength ?? 85)) / 100.0

    signal styleSelected(string style)

    Layout.fillWidth: true
    implicitHeight: Math.round((root.transparentPreview ? 260 : 355) * Theming.paddingMultiplier)
    color: root.effTone.row

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(14 * Theming.paddingMultiplier)
        spacing: Math.round(10 * Theming.spacingMultiplier)

        BarIllustratorHeader {
            icon: root.transparentPreview ? "layers_clear" : "category"
            title: root.transparentPreview ? "Transparent style" : "Float style"
            subtitle: root.transparentPreview ? "Widget groups float directly over the wallpaper" : root.style === "isolated" ? "Independent floating island for each section" : "One continuous floating capsule"
            tone: root.effTone
        }

        Rectangle {
            id: floatPreview

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: Math.round(160 * Theming.paddingMultiplier)
            radius: Math.round(12 * Theming.radiusMultiplier)
            color: root.effTone.bg
            clip: true

            Item {
                id: floatEdgePreview

                // Real bar geometry thickness, same as the connected preview.
                readonly property real _barThickness: Theming.barHeight + Theming.barPadding
                // Float bars hug their screen edge (BarGeometry padAlong) instead of centering
                readonly property bool _topEdge: MatusConfig.bar.position !== "bottom"
                readonly property real _barY: _topEdge ? MatusConfig.bar.floatEdgeMargin : height - MatusConfig.bar.floatEdgeMargin - _barThickness

                width: parent.width
                height: parent.height
                anchors.centerIn: parent

                Rectangle {
                    visible: root.style === "free" && !root.transparentPreview
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: floatEdgePreview._barY
                    width: parent.width * MatusConfig.bar.width / 100
                    height: floatEdgePreview._barThickness
                    radius: Math.min(MatusConfig.bar.floatRadius, height / 2)
                    color: root.transparentPreview ? "transparent" : Theming.surface

                    BarIllustratorMarks {
                        anchors.centerIn: parent
                        tone: root.effTone
                    }
                }

                // Real float-isolated layout: sections pinned to the side margins
                // and centered, proportion-wide so they read as rounded rects.
                Repeater {
                    model: root.style === "isolated" ? 3 : 0

                    delegate: Rectangle {
                        required property int index

                        readonly property real _width: floatEdgePreview.width * (index === 1 ? 0.22 : 0.29)

                        x: index === 1 ? (floatEdgePreview.width - _width) / 2 : index === 0 ? MatusConfig.bar.floatSideMargin : floatEdgePreview.width - _width - MatusConfig.bar.floatSideMargin
                        y: floatEdgePreview._barY
                        width: _width
                        height: floatEdgePreview._barThickness
                        radius: Math.min(MatusConfig.bar.floatRadius, height / 2)
                        color: Theming.surface

                        BarIllustratorMarks {
                            anchors.centerIn: parent
                            marks: 2
                            tone: root.effTone
                        }
                    }
                }

                // Transparent mode: no bar background, widgets only, with the
                // adaptive contrast scrim (mirrors AdaptiveShadow.qml) when on
                Rectangle {
                    visible: root.transparentPreview && MatusConfig.bar.adaptiveShadow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    // Hugs the bar's edge like AdaptiveShadow; y binding instead of
                    // opposing anchors (gotchas §27)
                    y: floatEdgePreview._topEdge ? 0 : parent.height - height
                    height: Math.min(parent.height, MatusConfig.bar.floatEdgeMargin + floatEdgePreview._barThickness + Math.round(48 * Theming.paddingMultiplier))

                    gradient: Gradient {
                        GradientStop {
                            position: 0.0
                            color: Theming.withAlpha(Theming.surfaceContainerLowest, root._shadowFactor)
                        }
                        GradientStop {
                            position: 0.25
                            color: Theming.withAlpha(Theming.surfaceContainerLowest, Theming.scrimAlphaNear * root._shadowFactor)
                        }
                        GradientStop {
                            position: 0.50
                            color: Theming.withAlpha(Theming.surfaceContainerLowest, Theming.scrimAlphaMid * root._shadowFactor)
                        }
                        GradientStop {
                            position: 0.72
                            color: Theming.withAlpha(Theming.surfaceContainerLowest, Theming.scrimAlphaSoft * root._shadowFactor)
                        }
                        GradientStop {
                            position: 0.88
                            color: Theming.withAlpha(Theming.surfaceContainerLowest, Theming.scrimAlphaFade * root._shadowFactor)
                        }
                        GradientStop {
                            position: 1.0
                            color: "transparent"
                        }
                    }
                }

                // Widgets spread across the bar footprint (sections, no capsule)
                Repeater {
                    model: root.transparentPreview ? 3 : 0

                    delegate: BarIllustratorMarks {
                        required property int index

                        readonly property real _footprint: floatEdgePreview.width * MatusConfig.bar.width / 100
                        readonly property real _footX: (floatEdgePreview.width - _footprint) / 2

                        x: _footX + (index === 0 ? _footprint * 0.08 : index === 1 ? (_footprint - width) / 2 : _footprint * 0.92 - width)
                        y: floatEdgePreview._barY + (floatEdgePreview._barThickness - height) / 2
                        tone: root.effTone
                    }
                }
            }
        }

        HubOptionGrid {
            visible: !root.transparentPreview
            Layout.fillWidth: true
            tone: root.effTone
            columns: 2
            tileHeight: Math.round(76 * Theming.paddingMultiplier)
            currentValue: root.style
            model: [
                {
                    "label": "Free",
                    "value": "free",
                    "icon": "crop_16_9"
                },
                {
                    "label": "Isolated",
                    "value": "isolated",
                    "icon": "view_column"
                }
            ]
            onSelected: function (value) {
                root.styleSelected(value)
            }
        }
    }
}
