pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Inputs
import qs.Components.Visual

// Alarm view: list of configurable alarms with repeat days and toggle switches,
// plus an inline creation sheet.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Local State ---
    property bool isAddingAlarm: false
    property int newHour: 7
    property int newMinute: 0
    property string newLabel: ""
    property var newDays: [] // 0=Mon..6=Sun

    readonly property var dayLetters: ["M", "T", "W", "T", "F", "S", "S"]
    readonly property var dayNames: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

    function openAddSheet() {
        const now = new Date();
        newHour = now.getHours();
        newMinute = (Math.floor(now.getMinutes() / 5) * 5 + 5) % 60;
        newLabel = "";
        newDays = [];
        isAddingAlarm = true;
    }

    function toggleNewDay(d) {
        if (newDays.includes(d)) {
            newDays = newDays.filter(x => x !== d);
        } else {
            newDays = [...newDays, d].sort((a, b) => a - b);
        }
    }

    function saveNewAlarm() {
        const timeStr = String(newHour).padStart(2, "0") + ":" + String(newMinute).padStart(2, "0");
        MatusAlarmService.addAlarm({
            "id": Date.now().toString(36) + Math.random().toString(36).slice(2, 6),
            "label": newLabel.trim(),
            "time": timeStr,
            "enabled": true,
            "days": newDays,
            "lastFiredKey": ""
        });
        isAddingAlarm = false;
    }

    // ── 1. Alarms List View ──
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingSm
        visible: !root.isAddingAlarm

        // Header with Add Button
        RowLayout {
            Layout.fillWidth: true

            Text {
                Layout.fillWidth: true
                text: "Alarms"
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: Theming.fontAxesBold
                color: Theming.surfaceOn
            }

            Rectangle {
                implicitWidth: Math.round(90 * Theming.paddingMultiplier)
                implicitHeight: Math.round(32 * Theming.paddingMultiplier)
                radius: Math.round(16 * Theming.paddingMultiplier)
                color: Theming.primary

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 4

                    MatusIcon {
                        text: "add"
                        font.pixelSize: Theming.iconSizeSm
                        color: Theming.primaryOn
                    }

                    Text {
                        text: "Add"
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        font.variableAxes: Theming.fontAxesBold
                        color: Theming.primaryOn
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.openAddSheet()
                }
            }
        }

        // Empty state
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: MatusAlarmService.alarms.length === 0

            ColumnLayout {
                anchors.centerIn: parent
                spacing: Theming.spacingSm

                MatusIcon {
                    Layout.alignment: Qt.AlignHCenter
                    text: "access_alarms"
                    font.pixelSize: Math.round(44 * Theming.fontMultiplier)
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: "No alarms configured"
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    font.variableAxes: Theming.fontAxesMedium
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                }
            }
        }

        // Alarms ListView
        ListView {
            id: alarmListView

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Theming.spacingSm
            model: MatusAlarmService.alarms
            visible: MatusAlarmService.alarms.length > 0

            delegate: Rectangle {
                required property var modelData

                width: alarmListView.width
                height: Math.round(62 * Theming.paddingMultiplier)
                radius: Theming.radiusMd
                color: modelData.enabled ? Theming.withAlpha(Theming.primaryContainer, 0.4) : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Theming.panelPadding
                    anchors.rightMargin: Theming.panelPadding
                    spacing: Theming.spacingSm

                    // Time and info
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1

                        RowLayout {
                            spacing: Theming.spacingSm

                            Text {
                                text: modelData.time || "07:00"
                                font.family: Theming.fontFamily
                                font.pixelSize: Math.round(20 * Theming.fontMultiplier)
                                font.variableAxes: Theming.fontAxesBold
                                color: modelData.enabled ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityDisabled)
                            }

                            Text {
                                visible: !!modelData.label
                                text: modelData.label || ""
                                font.family: Theming.fontFamily
                                font.pixelSize: Theming.fontSizeSmall
                                font.variableAxes: Theming.fontAxesMedium
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                                elide: Text.ElideRight
                            }
                        }

                        Text {
                            text: MatusAlarmService.daysSummary(modelData.days)
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmallie
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        }
                    }

                    // Toggle Switch
                    MatusToggleSwitch {
                        checked: !!modelData.enabled
                        onToggled: MatusAlarmService.toggleAlarm(modelData.id)
                    }

                    // Delete Button
                    MatusIconButton {
                        iconName: "delete_outline"
                        buttonSize: Math.round(32 * Theming.paddingMultiplier)
                        iconSize: Theming.iconSizeSm
                        onClicked: MatusAlarmService.deleteAlarm(modelData.id)
                    }
                }
            }
        }
    }

    // ── 2. Add / Configure Alarm Sheet ──
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingSm
        visible: root.isAddingAlarm

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: "New Alarm"
            font.family: Theming.fontFamily
            font.pixelSize: Theming.fontSizeNormal
            font.variableAxes: Theming.fontAxesBold
            color: Theming.surfaceOn
        }

        // Time Steppers
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Theming.spacingMd

            // Hour
            ColumnLayout {
                spacing: 2

                MatusIconButton {
                    Layout.alignment: Qt.AlignHCenter
                    iconName: "keyboard_arrow_up"
                    buttonSize: Math.round(32 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    onClicked: root.newHour = (root.newHour + 1) % 24
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: String(root.newHour).padStart(2, "0")
                    font.family: Theming.fontFamily
                    font.pixelSize: Math.round(32 * Theming.fontMultiplier)
                    font.variableAxes: Theming.fontAxesBold
                    color: Theming.surfaceOn
                }

                MatusIconButton {
                    Layout.alignment: Qt.AlignHCenter
                    iconName: "keyboard_arrow_down"
                    buttonSize: Math.round(32 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    onClicked: root.newHour = (root.newHour - 1 + 24) % 24
                }
            }

            Text {
                text: ":"
                font.family: Theming.fontFamily
                font.pixelSize: Math.round(32 * Theming.fontMultiplier)
                font.variableAxes: Theming.fontAxesBold
                color: Theming.surfaceOn
            }

            // Minute
            ColumnLayout {
                spacing: 2

                MatusIconButton {
                    Layout.alignment: Qt.AlignHCenter
                    iconName: "keyboard_arrow_up"
                    buttonSize: Math.round(32 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    onClicked: root.newMinute = (root.newMinute + 5) % 60
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: String(root.newMinute).padStart(2, "0")
                    font.family: Theming.fontFamily
                    font.pixelSize: Math.round(32 * Theming.fontMultiplier)
                    font.variableAxes: Theming.fontAxesBold
                    color: Theming.surfaceOn
                }

                MatusIconButton {
                    Layout.alignment: Qt.AlignHCenter
                    iconName: "keyboard_arrow_down"
                    buttonSize: Math.round(32 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    onClicked: root.newMinute = (root.newMinute - 5 + 60) % 60
                }
            }
        }

        // Days of week selector
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 4

            Repeater {
                model: 7

                delegate: Rectangle {
                    required property int index

                    readonly property bool selected: root.newDays.includes(index)

                    implicitWidth: Math.round(32 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(32 * Theming.paddingMultiplier)
                    radius: Math.round(16 * Theming.paddingMultiplier)
                    color: selected ? Theming.primary : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

                    Text {
                        anchors.centerIn: parent
                        text: root.dayLetters[index]
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        font.variableAxes: Theming.fontAxesDemiBold
                        color: selected ? Theming.primaryOn : Theming.surfaceOn
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.toggleNewDay(index)
                    }
                }
            }
        }

        // Label Input
        StyledTextInput {
            id: labelInput

            Layout.fillWidth: true
            placeholderText: "Alarm label (optional)"
            text: root.newLabel
            onTextEdited: t => root.newLabel = t
        }

        Item {
            Layout.fillHeight: true
        }

        // Action Buttons: Cancel / Save
        RowLayout {
            Layout.fillWidth: true
            spacing: Theming.spacingSm

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(40 * Theming.paddingMultiplier)
                radius: Math.round(20 * Theming.paddingMultiplier)
                color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

                Text {
                    anchors.centerIn: parent
                    text: "Cancel"
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    font.variableAxes: Theming.fontAxesDemiBold
                    color: Theming.surfaceOn
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.isAddingAlarm = false
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: Math.round(40 * Theming.paddingMultiplier)
                radius: Math.round(20 * Theming.paddingMultiplier)
                color: Theming.primary

                Text {
                    anchors.centerIn: parent
                    text: "Save"
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                    font.variableAxes: Theming.fontAxesBold
                    color: Theming.primaryOn
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.saveNewAlarm()
                }
            }
        }
    }
}
