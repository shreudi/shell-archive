pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Buttons
import qs.Components.Visual

// Unused-toggle catalog for the quick panel, hosted OUTSIDE the sidebar's
// scrollable area: the host pins it to the bottom of the sidebar while
// editing. All grid state (sections, controller, page index) lives on the
// panel; this component only renders it.
Item {
    id: root

    // --- Public API ---
    required property var panel
    property bool editMode: false

    signal openAudioOutputDialog
    signal openAudioInputDialog
    signal openBluetoothDialog
    signal openWifiDialog
    signal snipRequested
    signal recordRequested
    signal colorPickerRequested

    implicitHeight: visible && trayLoader.active && trayLoader.item ? trayLoader.item.implicitHeight : 0

    // Only the open section's content is built; destroyed with edit mode.
    Loader {
        id: trayLoader

        anchors.left: parent.left
        anchors.right: parent.right
        active: root.editMode || root.opacity > 0.01

        sourceComponent: Column {
            id: trayColumn

            anchors.left: parent.left
            anchors.right: parent.right
            spacing: root.panel.spacing

            // Edit header: names the tray and hosts the layout reset, which
            // only appears once the layout drifts from the default.
            RowLayout {
                width: parent.width
                spacing: Theming.spacing

                MatusText {
                    text: "Layout"
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.DemiBold
                    color: Theming.surfaceVariantOn
                }

                Item {
                    Layout.fillWidth: true
                }

                MatusResetButton {
                    isModified: root.panel.layoutModified
                    onClicked: root.panel.resetLayout()
                }
            }

            Repeater {
                model: root.panel.traySections

                delegate: Rectangle {
                    id: section

                    required property int index
                    required property var modelData

                    readonly property bool expanded: root.panel.trayExpandedSection === section.modelData.id
                    readonly property real headerHeight: root.panel.traySectionHeaderHeight
                    readonly property real openHeight: section.headerHeight + root.panel.trayBadgeOverhang + section.modelData.height + 10

                    width: parent.width
                    height: section.expanded ? section.openHeight : section.headerHeight
                    implicitHeight: height
                    radius: Theming.radiusLg
                    color: Theming.surfaceContainer

                    Behavior on height {
                        NumberAnimation {
                            duration: root.panel.traySectionDuration
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveStandard
                        }
                    }

                    // The whole header opens and closes the section.
                    MouseArea {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        height: section.headerHeight
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.panel.toggleTraySection(section.modelData.id)
                    }

                    RowLayout {
                        id: sectionHeader

                        anchors.left: parent.left
                        anchors.right: parent.right
                        // Clear of the corner's curve at both ends.
                        anchors.leftMargin: 18
                        anchors.rightMargin: 16
                        anchors.top: parent.top
                        height: section.headerHeight
                        spacing: Theming.spacing

                        MatusIcon {
                            text: section.modelData.icon
                            color: Theming.surfaceOn
                            font.pixelSize: Theming.iconSize
                        }

                        MatusText {
                            text: section.modelData.label
                            size: Theming.fontSizeSmall
                            weight: MatusText.Weight.DemiBold
                            color: Theming.surfaceOn
                        }

                        // What a closed section holds.
                        MatusText {
                            text: section.modelData.items.length
                            size: Theming.fontSizeSmaller
                            color: Theming.surfaceVariantOn
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        MatusIcon {
                            text: "expand_more"
                            color: Theming.surfaceOn
                            font.pixelSize: Theming.iconSize
                            rotation: section.expanded ? 180 : 0

                            Behavior on rotation {
                                NumberAnimation {
                                    duration: root.panel.traySectionDuration
                                    easing.type: Easing.BezierSpline
                                    easing.bezierCurve: MatusMotion.curveStandard
                                }
                            }
                        }
                    }

                    // The growing section reveals its tiles. The clip lives
                    // here rather than on the section: a rectangular clip over
                    // the section would cut its own rounded corners.
                    Item {
                        id: sectionBody

                        y: section.headerHeight
                        width: parent.width
                        height: Math.max(0, section.height - section.headerHeight)
                        clip: true
                        visible: sectionBody.height > 0

                        Item {
                            id: unusedCanvas

                            // Only the open section's tiles exist, and they outlive
                            // the close: destroyed at the first frame, the tiles
                            // would vanish and leave an empty box collapsing.
                            readonly property bool live: section.expanded || section.height > section.headerHeight + 1

                            y: root.panel.trayBadgeOverhang
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: parent.width - 2 * root.panel.traySectionInset
                            height: section.modelData.height

                            StableQuickToggleModel {
                                id: unusedToggleModel

                                sourceValues: unusedCanvas.live ? section.modelData.items : []
                            }

                            Repeater {
                                model: unusedToggleModel

                                delegate: QuickToggleDelegateChooser {
                                    editMode: root.editMode
                                    isUnused: true
                                    baseCellWidth: root.panel.trayCellWidth
                                    baseCellHeight: root.panel.baseCellHeight
                                    cellSpacing: root.panel.spacing
                                    compactRowHeight: root.panel.compactRowHeight
                                    compactToggleTypes: root.panel.compactToggleTypes
                                    pageIndex: root.panel.currentPage
                                    gridColumns: root.panel.columns
                                    panel: root.panel
                                    gridRef: unusedCanvas
                                    entranceTrigger: root.panel.entranceTrigger

                                    onOpenAudioOutputDialog: root.openAudioOutputDialog()
                                    onOpenAudioInputDialog: root.openAudioInputDialog()
                                    onOpenBluetoothDialog: root.openBluetoothDialog()
                                    onOpenWifiDialog: root.openWifiDialog()
                                    onSnipRequested: root.snipRequested()
                                    onRecordRequested: root.recordRequested()
                                    onColorPickerRequested: root.colorPickerRequested()
                                }
                            }
                        }
                    }
                }
            }
            // Control hints banner, styled like the section cards but
            // primary container colored.
            Rectangle {
                width: parent.width
                height: root.panel.traySectionHeaderHeight
                radius: Theming.radiusLg
                color: Theming.primaryContainer

                RowLayout {
                    anchors.fill: parent
                    // Clear of the corner's curve, matching section headers.
                    anchors.leftMargin: 18
                    anchors.rightMargin: 16
                    spacing: Theming.spacing

                    MatusIcon {
                        text: "touch_app"
                        color: Theming.primaryContainerOn
                        font.pixelSize: Theming.iconSize
                    }

                    MatusText {
                        Layout.fillWidth: true
                        text: "Drag to reorder • Pull corner to resize • Tap to remove"
                        elide: Text.ElideRight
                        size: Theming.fontSizeSmall
                        weight: MatusText.Weight.Medium
                        color: Theming.primaryContainerOn
                    }
                }
            }
        }
    }
}
