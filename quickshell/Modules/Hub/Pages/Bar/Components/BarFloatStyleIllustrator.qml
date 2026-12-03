pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Rows
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub
import qs.Modules.Hub.Components

MatusConnectedRect {
    id: root

    property var tone: null
    property string style: "free"
    property bool transparentPreview: false

    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(2)

    signal styleSelected(string style)

    Layout.fillWidth: true
    implicitHeight: Math.round((root.transparentPreview ? 260 : 355) * Theming.paddingMultiplier)
    color: root.effTone.row

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(14 * Theming.paddingMultiplier)
        spacing: Math.round(10 * Theming.spacingMultiplier)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(10 * Theming.spacingMultiplier)

            MaterialShapeIcon {
                iconName: root.transparentPreview ? "layers_clear" : "category"
                iconSize: Theming.iconSize
                padding: Math.round(6 * Theming.paddingMultiplier)
                containerColor: root.effTone.acc
                iconColor: root.effTone.accOn
                Layout.alignment: Qt.AlignVCenter
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: Theming.spacingXs

                MatusText {
                    text: root.transparentPreview ? "Transparent style" : "Float style"
                    size: Theming.fontSizeLarge
                    weight: MatusText.Weight.DemiBold
                    color: root.effTone.on
                }

                MatusText {
                    text: root.transparentPreview ? "Widget groups float directly over the wallpaper" : root.style === "isolated" ? "Independent floating island for each section" : "One continuous floating capsule"
                    size: Theming.fontSizeSmallie
                    color: root.effTone.onVariant
                }
            }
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

                width: parent.width
                height: parent.height
                anchors.centerIn: parent

                Rectangle {
                    visible: root.style === "free"
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: (parent.height - height) / 2
                    width: Math.min(parent.width * MatusConfig.bar.width / 100, parent.width * 0.82)
                    height: floatEdgePreview._barThickness
                    radius: Math.min(MatusConfig.bar.floatRadius, height / 2)
                    color: root.transparentPreview ? "transparent" : Theming.surface

                    Row {
                        anchors.centerIn: parent
                        spacing: Math.round(6 * Theming.spacingMultiplier)

                        Repeater {
                            model: 3

                            delegate: Rectangle {
                                required property int index

                                width: Math.round(16 * Theming.paddingMultiplier)
                                height: Math.round(4 * Theming.paddingMultiplier)
                                radius: height / 2
                                color: root.effTone.acc
                            }
                        }
                    }
                }

                // Real float-isolated layout: sections pinned to the side margins
                // and centered, proportion-wide so they read as rounded rects.
                Repeater {
                    visible: root.style === "isolated"
                    model: 3

                    delegate: Rectangle {
                        required property int index

                        readonly property real _width: parent.width * (index === 1 ? 0.22 : 0.29)

                        x: index === 1 ? (parent.width - _width) / 2 : index === 0 ? MatusConfig.bar.floatSideMargin : parent.width - _width - MatusConfig.bar.floatSideMargin
                        y: (parent.height - height) / 2
                        width: _width
                        height: floatEdgePreview._barThickness
                        radius: Math.min(MatusConfig.bar.floatRadius, height / 2)
                        color: Theming.surface

                        Row {
                            anchors.centerIn: parent
                            spacing: Math.round(6 * Theming.spacingMultiplier)

                            Repeater {
                                model: 2

                                delegate: Rectangle {
                                    width: Math.round(16 * Theming.paddingMultiplier)
                                    height: Math.round(4 * Theming.paddingMultiplier)
                                    radius: height / 2
                                    color: root.effTone.acc
                                }
                            }
                        }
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
