pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Components.Animations
import qs.Components.Rows
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub
import qs.Modules.UnifiedShell
import qs.Modules.Hub.Components

MatusConnectedRect {
    id: root

    property var tone: null
    property string shape: "hugging"

    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(2)

    signal shapeSelected(string shape)

    Layout.fillWidth: true
    implicitHeight: Math.round(360 * Theming.paddingMultiplier)
    color: root.effTone.row

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Math.round(14 * Theming.paddingMultiplier)
        spacing: Math.round(10 * Theming.spacingMultiplier)

        RowLayout {
            Layout.fillWidth: true
            spacing: Math.round(10 * Theming.spacingMultiplier)

            MaterialShapeIcon {
                iconName: "dock_to_bottom"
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
                    text: "Connected style"
                    size: Theming.fontSizeLarge
                    weight: MatusText.Weight.DemiBold
                    color: root.effTone.on
                }

                MatusText {
                    text: root.shape === "waterdrop" ? "A centered capsule joined to the frame" : root.shape === "isolated" ? "Three independent islands attached to the frame" : "A continuous bar merged into the frame"
                    size: Theming.fontSizeSmallie
                    color: root.effTone.onVariant
                }
            }
        }

        ClippingRectangle {
            id: connectedPreview

            // Mini screen at real pixel scale so bar look settings (height,
            // round corner size, frame thickness, screen radius) map 1:1.
            readonly property real _thickness: Theming.barHeight + Theming.barPadding

            readonly property real _band: MatusConfig.bar.connectedFrameThickness

            // Same descriptors the real BarFieldShapes feeders build: hugging is
            // the frame band swollen to bar height, waterdrop/isolated fuse into
            // the band (fuse 2r / r) with square top-edge corners.
            readonly property var _shapes: {
                const w = width
                const r = MatusConfig.bar.roundCornerSize
                if (root.shape === "hugging")
                    return []
                if (root.shape === "waterdrop") {
                    const pillWidth = Math.min(w * 0.68, Math.round(280 * Theming.paddingMultiplier))
                    return [
                        {
                            "id": "barMiddle",
                            "x": (w - pillWidth) / 2,
                            "y": 0,
                            "width": pillWidth,
                            "height": _thickness,
                            "corners": {
                                "tl": 0,
                                "tr": 0,
                                "br": r,
                                "bl": r
                            },
                            "joins": "frame",
                            "fuse": r * 2 * _fuseScale(r * 2)
                        }
                    ]
                }
                const shapes = []
                for (let i = 0; i < 3; i++) {
                    const sectionWidth = w * (i === 1 ? 0.22 : 0.29)
                    shapes.push({
                        "id": i === 0 ? "barLeft" : i === 1 ? "barMiddle" : "barRight",
                        "x": i === 0 ? 0 : i === 1 ? (w - sectionWidth) / 2 : w - sectionWidth,
                        "y": 0,
                        "width": sectionWidth,
                        "height": _thickness,
                        "corners": {
                            "tl": 0,
                            "tr": 0,
                            "br": i === 2 ? 0 : r,
                            "bl": i === 0 ? 0 : r
                        },
                        "joins": "frame",
                        "fuse": r * _fuseScale(r)
                    })
                }
                return shapes
            }

            // BlobJelly.fuseScale at rest (extent = bar thickness).
            function _fuseScale(fuse) {
                return Math.min(1, _thickness / Math.max(1, fuse / 2))
            }

            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: Math.round(160 * Theming.paddingMultiplier)
            radius: Math.round(12 * Theming.radiusMultiplier)
            color: root.effTone.bg

            BlobField {
                anchors.fill: parent
                tint: Theming.surface
                floatTint: Theming.surface
                smoothing: 14
                framed: true
                frameLeft: connectedPreview._band
                frameTop: root.shape === "hugging" ? connectedPreview._thickness : connectedPreview._band
                frameRight: connectedPreview._band
                frameBottom: connectedPreview._band
                frameRadius: MatusConfig.appearance.screenCornerRadius
                shapes: connectedPreview._shapes
            }

            // Widget marks
            Repeater {
                model: root.shape === "waterdrop" ? 1 : 3

                delegate: Row {
                    required property int index

                    readonly property real _markWidth: Math.round(8 * Theming.paddingMultiplier)
                    readonly property real _markGap: Math.round(4 * Theming.spacingMultiplier)

                    x: root.shape === "waterdrop" ? (parent.width - width) / 2 : index === 0 ? parent.width * 0.10 : index === 1 ? (parent.width - width) / 2 : parent.width * 0.90 - width
                    y: (connectedPreview._thickness - height) / 2
                    spacing: _markGap

                    Repeater {
                        model: 3

                        delegate: Rectangle {
                            required property int index

                            width: parent._markWidth
                            height: Math.round(4 * Theming.paddingMultiplier)
                            radius: height / 2
                            color: root.effTone.acc
                        }
                    }
                }
            }
        }

        HubOptionGrid {
            Layout.fillWidth: true
            tone: root.effTone
            columns: 3
            tileHeight: Math.round(76 * Theming.paddingMultiplier)
            currentValue: root.shape
            model: [
                {
                    "label": "Hugging",
                    "value": "hugging",
                    "icon": "line_curve"
                },
                {
                    "label": "Waterdrop",
                    "value": "waterdrop",
                    "icon": "water_drop"
                },
                {
                    "label": "Isolated",
                    "value": "isolated",
                    "icon": "view_column"
                }
            ]
            onSelected: function (value) {
                root.shapeSelected(value)
            }
        }
    }
}
