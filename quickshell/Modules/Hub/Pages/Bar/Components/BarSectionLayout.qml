pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Rows
import qs.Components.Visual
import qs.Modules.Hub
import qs.Modules.Hub.Pages.Bar.Components

MatusConnectedRect {
    id: root

    // --- Public API ---
    property string sectionTitle: ""
    property string sectionIcon: "view_stream"
    property var layout: []
    property var availableWidgets: []
    property var registry: BarWidgetRegistry
    property var onUpdate: function (list) {}
    property string expandedSection: ""
    property HubState hubState: null
    property var tone: null

    // --- Local State ---
    readonly property var effTone: root.tone ?? QsWindow.window?.currentTone ?? null
    readonly property var _hubTone: effTone
    property bool isRemoving: false
    readonly property bool dropdownOpen: root.expandedSection === root.sectionTitle
    readonly property int widgetCount: root.layout ? root.layout.length : 0
    readonly property int padX: Math.round(14 * Theming.paddingMultiplier)
    readonly property int padY: Math.round(14 * Theming.paddingMultiplier)
    readonly property int sectionGap: Math.round(10 * Theming.spacingMultiplier)
    readonly property real pickerTrailingSlack: 1 + root.sectionGap * (1 - pickerHost.height / Math.max(1, pickerHost.effectiveDetailHeight))

    // --- Signals ---
    signal toggleRequest

    // --- Functions ---
    function toggleDropdown() {
        root.toggleRequest()
    }

    function moveUp(idx) {
        if (idx <= 0)
            return
        let list = root.layout ? root.layout.slice() : []
        const item = list.splice(idx, 1)[0]
        list.splice(idx - 1, 0, item)
        root.onUpdate(list)
    }

    function moveDown(idx) {
        if (idx >= root.widgetCount - 1)
            return
        let list = root.layout ? root.layout.slice() : []
        const item = list.splice(idx, 1)[0]
        list.splice(idx + 1, 0, item)
        root.onUpdate(list)
    }

    function removeWidget(idx) {
        if (idx < 0 || idx >= root.widgetCount) {
            root.isRemoving = false
            return
        }
        let list = root.layout.slice()
        list.splice(idx, 1)
        root.onUpdate(list)
        root.isRemoving = false
    }

    // --- Geometry & Sizing ---
    Layout.fillWidth: true
    Layout.preferredHeight: mainCol.implicitHeight + padY * 2 - root.pickerTrailingSlack

    Column {
        id: mainCol

        x: root.padX
        y: root.padY
        width: root.width - root.padX * 2
        spacing: root.sectionGap

        // Section header row inside the connected card
        RowLayout {
            width: parent.width
            height: Math.round(36 * Theming.paddingMultiplier)
            spacing: Theming.spacingSm

            MatusText {
                text: root.sectionTitle
                color: Theming.surfaceOn
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.Medium
            }

            MatusText {
                text: "•"
                size: Theming.fontSizeSmall
                color: Theming.surfaceOn
                weight: MatusText.Weight.Medium
                Layout.alignment: Qt.AlignVCenter
            }

            MatusText {
                text: root.widgetCount + (root.widgetCount === 1 ? " widget" : " widgets")
                size: Theming.fontSizeSmall
                color: Theming.surfaceOn
                weight: MatusText.Weight.Medium
            }

            Item {
                Layout.fillWidth: true
            }

            MatusIconButton {
                iconName: root.dropdownOpen ? "close" : "add"
                buttonSize: Math.round(32 * Theming.paddingMultiplier)
                iconSize: Theming.iconSizeSm
                Layout.alignment: Qt.AlignVCenter
                onClicked: root.toggleDropdown()
            }
        }

        // Empty state when section has no widgets
        Rectangle {
            visible: root.widgetCount === 0
            width: parent.width
            height: Theming.rowHeight
            radius: Theming.radiusSm
            color: Theming.withAlpha(Theming.surfaceContainerHigh, 0.2)

            RowLayout {
                anchors.centerIn: parent
                spacing: Theming.spacingSm

                MatusIcon {
                    text: "widgets"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.pixelSize: Theming.iconSizeSm
                }

                MatusText {
                    text: "No widgets in this section. Click '+' above."
                    size: Theming.fontSizeSmall
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityDisabled)
                }
            }
        }

        // Placed widgets list
        Column {
            visible: root.widgetCount > 0
            width: parent.width
            spacing: Math.round(4 * Theming.spacingMultiplier)

            move: Transition {
                NumberAnimation {
                    property: "y"
                    duration: MatusMotion.durationMedium2
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: MatusMotion.curveStandard
                }
            }

            Repeater {
                id: widgetRepeater

                model: ScriptModel {
                    objectProp: "key"
                    values: root.layout ? root.layout.map((id, i) => ({
                                id: id,
                                key: i
                            })) : []
                }

                delegate: MatusConnectedRect {
                    id: rowCard

                    required property var modelData
                    required property int index

                    readonly property string glanceId: rowCard.modelData.id
                    readonly property var widgetInfo: root.registry.getWidget(rowCard.glanceId)
                    readonly property string icon: rowCard.widgetInfo.icon
                    readonly property string name: rowCard.widgetInfo.name
                    readonly property bool hasStyleOptions: rowCard.widgetInfo.styleOptions && rowCard.widgetInfo.styleOptions.length > 0
                    readonly property bool hasSubPage: rowCard.widgetInfo.subPageIdx !== undefined && rowCard.widgetInfo.subPageIdx >= 0

                    property int exitingIndex: -1

                    function remove() {
                        if (root.isRemoving || exitAnim.running)
                            return
                        root.isRemoving = true
                        exitingIndex = rowCard.index
                        exitAnim.start()
                    }

                    onModelDataChanged: {
                        rowCard.x = 0
                        rowCard.opacity = 1
                    }

                    width: parent ? parent.width : 0
                    height: Theming.rowHeight
                    first: rowCard.index === 0
                    last: rowCard.index === root.widgetCount - 1
                    color: rowMa.containsMouse ? Theming.withAlpha(Theming.surfaceContainerHighest, 0.6) : Theming.withAlpha(Theming.surfaceContainerHigh, 0.3)

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }

                    MouseArea {
                        id: rowMa

                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.NoButton
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theming.spacingMd
                        anchors.rightMargin: Theming.spacingMd
                        spacing: Theming.spacingSm

                        // Move up button
                        MatusIconButton {
                            enabled: !root.isRemoving && rowCard.index > 0
                            opacity: enabled ? 1 : 0.2
                            iconName: "keyboard_arrow_up"
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Theming.iconSize
                            Layout.alignment: Qt.AlignVCenter
                            onClicked: root.moveUp(rowCard.index)
                        }

                        // Move down button
                        MatusIconButton {
                            enabled: !root.isRemoving && rowCard.index < root.widgetCount - 1
                            opacity: enabled ? 1 : 0.2
                            iconName: "keyboard_arrow_down"
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Theming.iconSize
                            Layout.alignment: Qt.AlignVCenter
                            onClicked: root.moveDown(rowCard.index)
                        }

                        // Widget icon bubble
                        Rectangle {
                            width: Theming.iconCircleSize
                            height: width
                            radius: width / 2
                            color: Theming.withAlpha(root.effTone ? root.effTone.acc : Theming.primary, 0.12)
                            Layout.alignment: Qt.AlignVCenter

                            MatusIcon {
                                anchors.centerIn: parent
                                text: rowCard.icon
                                color: root.effTone ? root.effTone.acc : Theming.primary
                                font.pixelSize: Theming.iconSizeMd
                            }
                        }

                        // Widget title
                        MatusText {
                            text: rowCard.name
                            size: Theming.fontSizeNormal
                            weight: MatusText.Weight.Medium
                            color: Theming.surfaceOn
                            Layout.alignment: Qt.AlignVCenter
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        // Inline style selector (split button)
                        Loader {
                            active: rowCard.hasStyleOptions
                            visible: active
                            Layout.alignment: Qt.AlignVCenter

                            sourceComponent: MatusSplitButton {
                                mode: MatusSplitButton.Mode.TextOnly
                                type: MatusSplitButton.Type.Tonal
                                model: root.registry.getStyleOptions(rowCard.glanceId)
                                currentIndex: root.registry.getStyleIndex(rowCard.glanceId)
                                buttonHeight: Math.round(28 * Theming.paddingMultiplier)
                                fontSize: Theming.fontSizeSmall
                                onSelected: function (idx) {
                                    root.registry.setStyleByIndex(rowCard.glanceId, idx)
                                }
                            }
                        }

                        // Widget detailed settings button
                        MatusIconButton {
                            visible: rowCard.hasSubPage
                            iconName: "settings"
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Theming.iconSize
                            Layout.alignment: Qt.AlignVCenter
                            onClicked: {
                                if (root.hubState && rowCard.widgetInfo.subPageIdx >= 0)
                                    root.hubState.openSubPage(rowCard.widgetInfo.subPageIdx)
                            }
                        }

                        // Remove widget button
                        MatusIconButton {
                            enabled: !root.isRemoving
                            iconName: "delete"
                            iconColor: Theming.error
                            hoverColor: Theming.withAlpha(Theming.error, 0.12)
                            rippleColor: Theming.withAlpha(Theming.error, 0.25)
                            buttonSize: Math.round(28 * Theming.paddingMultiplier)
                            iconSize: Theming.iconSize
                            Layout.alignment: Qt.AlignVCenter
                            onClicked: rowCard.remove()
                        }
                    }

                    // Delayed removal fires after the slide-out so the model drop is seamless
                    ParallelAnimation {
                        id: exitAnim

                        onStopped: {
                            const idx = rowCard.exitingIndex
                            rowCard.x = 0
                            rowCard.opacity = 1
                            root.removeWidget(idx)
                        }

                        NumberAnimation {
                            target: rowCard
                            property: "x"
                            to: -(rowCard.width ?? 0) * 0.5
                            duration: MatusMotion.durationMedium1
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: MatusMotion.curveStandardAccel
                        }

                        NumberAnimation {
                            target: rowCard
                            property: "opacity"
                            to: 0
                            duration: MatusMotion.durationMedium1
                        }
                    }
                }
            }
        }

        // Widget picker dropdown (warm detail host). The +1px floor keeps the
        // wrapper's slot alive while the host collapses to exactly 0; the
        // card height binding subtracts the eased slack to cancel it
        // (components.md §5.4 Pattern C — no end-of-collapse snap).
        Item {
            width: parent.width
            height: pickerCol.implicitHeight + 1

            Column {
                id: pickerCol

                width: parent.width
                spacing: 0

                MatusDetailHost {
                    id: pickerHost

                    width: parent.width
                    expanded: root.dropdownOpen
                    detailHeight: -1
                    source: Qt.resolvedUrl("AvailableWidgetFlow.qml")
                }
            }
        }

        Binding {
            target: pickerHost.item
            property: "availableWidgets"
            value: root.availableWidgets
        }

        Connections {
            function onWidgetPicked(id) {
                let list = root.layout ? root.layout.slice() : []
                list.push(id)
                root.onUpdate(list)
            }

            ignoreUnknownSignals: true
            target: pickerHost.item
        }
    }
}
