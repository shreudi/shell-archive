pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.Core
import qs.Components.Rows
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub
import qs.Modules.Bar.Components
import qs.Modules.Hub.Components

MatusConnectedRect {
    id: root

    property var tone: null

    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? HubChapters.cardTone(2)
    // Effective per-section styles — unified sections share the master style.
    readonly property string _leftStyle: MatusConfig.bar.unifyGroupStyle ? MatusConfig.bar.groupStyle : MatusConfig.bar.leftGroupStyle
    readonly property string _middleStyle: MatusConfig.bar.unifyGroupStyle ? MatusConfig.bar.groupStyle : MatusConfig.bar.middleGroupStyle
    readonly property string _rightStyle: MatusConfig.bar.unifyGroupStyle ? MatusConfig.bar.groupStyle : MatusConfig.bar.rightGroupStyle

    signal styleSelected(string style)

    // Marks ride on the resolved group color; container roles use their on-color.
    function _markColorFor(role) {
        if (role === "primaryContainer")
            return Theming.primaryContainerOn
        if (role === "secondaryContainer")
            return Theming.secondaryContainerOn
        if (role === "tertiaryContainer")
            return Theming.tertiaryContainerOn
        return Theming.surfaceOn
    }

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
                iconName: "widgets"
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
                    text: "Group style"
                    size: Theming.fontSizeLarge
                    weight: MatusText.Weight.DemiBold
                    color: root.effTone.on
                }

                MatusText {
                    text: MatusConfig.bar.unifyGroupStyle ? (root._leftStyle === "segmented" ? "Neighbouring widgets fuse, ChromeOS style" : root._leftStyle === "none" ? "No widget backgrounds at all" : "Each widget is its own floating pill") : "Mixed styles across sections"
                    size: Theming.fontSizeSmallie
                    color: root.effTone.onVariant
                }
            }
        }

        // Group chrome preview rendered with the real MatusBarGroup slots, so
        // seam radii and chrome rules can never drift from the actual bar.
        ClippingRectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: Math.round(160 * Theming.paddingMultiplier)
            radius: Math.round(12 * Theming.radiusMultiplier)
            color: root.effTone.bg

            Row {
                anchors.centerIn: parent
                spacing: Math.round(24 * Theming.spacingMultiplier)

                GroupRow {
                    kind: "left"
                    groupStyle: root._leftStyle
                    colorRole: MatusConfig.bar.unifyGroupColors ? MatusConfig.bar.groupColor : MatusConfig.bar.leftGroupColor
                }

                GroupRow {
                    kind: "middle"
                    groupStyle: root._middleStyle
                    colorRole: MatusConfig.bar.unifyGroupColors ? MatusConfig.bar.groupColor : MatusConfig.bar.middleGroupColor
                }

                GroupRow {
                    kind: "right"
                    groupStyle: root._rightStyle
                    colorRole: MatusConfig.bar.unifyGroupColors ? MatusConfig.bar.groupColor : MatusConfig.bar.rightGroupColor
                }
            }
        }

        HubOptionGrid {
            Layout.fillWidth: true
            tone: root.effTone
            columns: 3
            tileHeight: Math.round(76 * Theming.paddingMultiplier)
            currentValue: MatusConfig.bar.groupStyle
            model: [
                {
                    "label": "Pills",
                    "value": "pills",
                    "icon": "crop_3_2"
                },
                {
                    "label": "Segmented",
                    "value": "segmented",
                    "icon": "view_column"
                },
                {
                    "label": "None",
                    "value": "none",
                    "icon": "block"
                }
            ]
            onSelected: function (value) {
                root.styleSelected(value)
            }
        }
    }

    // One bar section preview: circle and pill slots in the section's style.
    component GroupRow: Item {
        id: groupRow

        property string kind: "left"
        property string groupStyle: "pills"
        property string colorRole: "surfaceContainer"

        // Left: circle · pill, middle: pill · circle · pill, right: pill · circle
        // — circles sit on the outer edges so the row mirrors around the middle
        readonly property var _slots: kind === "left" ? [
            {
                "circle": true
            },
            {
                "width": 56
            }
        ] : kind === "middle" ? [
            {
                "width": 48
            },
            {
                "circle": true
            },
            {
                "width": 48
            }
        ] : [
            {
                "width": 56
            },
            {
                "circle": true
            }
        ]

        readonly property real _zoom: 2

        width: slotRow.width
        height: slotRow.height

        Row {
            id: slotRow

            // Matches MatusBarSection.groupSpacing: configured gaps for
            // pills/none, near-touching 2px seam for segmented
            spacing: Math.round((groupRow.groupStyle === "segmented" ? 2 : groupRow.groupStyle === "pills" ? MatusConfig.bar.groupPillSpacing : MatusConfig.bar.groupNoneSpacing) * Theming.spacingMultiplier) * groupRow._zoom

            Repeater {
                model: groupRow._slots

                delegate: MatusBarGroup {
                    id: slotRoot

                    required property var modelData
                    required property int index

                    readonly property bool _circle: modelData.circle === true

                    groupStyle: groupRow.groupStyle
                    groupColor: Theming.resolveBarGroupColor(groupRow.colorRole)
                    positionIndex: index
                    positionCount: groupRow._slots.length

                    // Circles and pills share one height so the row reads as
                    // one bar line; zoomed up so the shapes read at card size
                    width: _circle ? height : Math.round(modelData.width * Theming.paddingMultiplier * groupRow._zoom)
                    height: Math.round(MatusConfig.bar.pillHeight * groupRow._zoom)

                    Rectangle {
                        anchors.centerIn: parent
                        width: slotRoot._circle ? Math.round(parent.height * 0.32) : Math.round(parent.height * 0.55)
                        height: slotRoot._circle ? width : Math.round(parent.height * 0.16)
                        radius: height / 2
                        color: groupRow.groupStyle === "none" ? root.effTone.acc : root._markColorFor(groupRow.colorRole)
                    }
                }
            }
        }
    }
}
