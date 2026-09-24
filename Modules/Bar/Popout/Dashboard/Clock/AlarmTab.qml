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
    property string editingAlarmId: ""
    property int newHour: 7
    property int newMinute: 0
    property string newLabel: ""
    property var newDays: [] // 0=Mon..6=Sun

    readonly property var dayLetters: ["M", "T", "W", "T", "F", "S", "S"]
    readonly property var dayNames: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]

    function openAddSheet() {
        editingAlarmId = "";
        const now = new Date();
        newHour = now.getHours();
        newMinute = (Math.floor(now.getMinutes() / 5) * 5 + 5) % 60;
        newLabel = "";
        newDays = [];
        isAddingAlarm = true;
    }

    function openEditSheet(alarm) {
        if (!alarm)
            return;
        editingAlarmId = alarm.id;
        const parts = String(alarm.time || "07:00").split(":").map(Number);
        newHour = parts[0] || 0;
        newMinute = parts[1] || 0;
        newLabel = alarm.label || "";
        newDays = alarm.days ? [...alarm.days] : [];
        isAddingAlarm = true;
    }

    function toggleNewDay(d) {
        if (newDays.includes(d)) {
            newDays = newDays.filter(x => x !== d);
        } else {
            newDays = [...newDays, d].sort((a, b) => a - b);
        }
    }

    function saveAlarm() {
        const timeStr = String(newHour).padStart(2, "0") + ":" + String(newMinute).padStart(2, "0");
        if (editingAlarmId !== "") {
            MatusAlarmService.updateAlarm(editingAlarmId, {
                "label": newLabel.trim(),
                "time": timeStr,
                "days": newDays
            });
        } else {
            MatusAlarmService.addAlarm({
                "id": Date.now().toString(36) + Math.random().toString(36).slice(2, 6),
                "label": newLabel.trim(),
                "time": timeStr,
                "enabled": true,
                "days": newDays,
                "lastFiredKey": ""
            });
        }
        isAddingAlarm = false;
        editingAlarmId = "";
    }

    onIsOpenChanged: {
        if (!isOpen) {
            isAddingAlarm = false;
            editingAlarmId = "";
        }
    }

    // ── 1. Alarms List View ──
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingMd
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

            MatusButton {
                size: MatusButton.Size.XS
                iconName: "add"
                text: "Add"
                customColor: Theming.primary
                customTextColor: Theming.primaryOn
                onClicked: root.openAddSheet()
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
            spacing: Theming.spacingMd
            bottomMargin: Theming.spacingSm
            model: MatusAlarmService.alarms
            visible: MatusAlarmService.alarms.length > 0

            delegate: Rectangle {
                id: alarmCard

                required property var modelData

                readonly property bool hasLabel: !!modelData.label && modelData.label.length > 0

                width: alarmListView.width
                height: cardCol.implicitHeight + Theming.panelPadding * 2
                radius: Theming.radiusMd
                color: modelData.enabled ? Theming.withAlpha(Theming.primaryContainer, 0.4) : Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

                ColumnLayout {
                    id: cardCol

                    anchors.fill: parent
                    anchors.margins: Theming.panelPadding
                    spacing: alarmCard.hasLabel ? Theming.spacingSm : Math.round(10 * Theming.spacingMultiplier)

                    // 1. Top row: Clock time (left) + Toggle switch (right)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theming.spacingSm

                        Text {
                            text: modelData.time || "07:00"
                            font.family: Theming.fontFamily
                            font.pixelSize: Math.round(22 * Theming.fontMultiplier)
                            font.variableAxes: Theming.fontAxesBold
                            color: modelData.enabled ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityDisabled)
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        MatusToggleSwitch {
                            checked: !!modelData.enabled
                            onToggled: MatusAlarmService.toggleAlarm(modelData.id)
                        }
                    }

                    // 2. Middle row: Alarm label (name)
                    Text {
                        Layout.fillWidth: true
                        visible: alarmCard.hasLabel
                        text: modelData.label || ""
                        font.family: Theming.fontFamily
                        font.pixelSize: Theming.fontSizeSmall
                        font.variableAxes: Theming.fontAxesMedium
                        color: modelData.enabled ? Theming.surfaceOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        elide: Text.ElideRight
                    }

                    // 3. Bottom row: Days summary (left) + Controls (right)
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: Theming.spacingSm

                        Text {
                            text: MatusAlarmService.daysSummary(modelData.days)
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmallie
                            font.variableAxes: Theming.fontAxesDemiBold
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        }

                        Item {
                            Layout.fillWidth: true
                        }

                        MatusButton {
                            size: MatusButton.Size.XXS
                            showText: false
                            iconName: "edit"
                            customColor: modelData.enabled ? Theming.withAlpha(Theming.primary, 0.15) : Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)
                            customTextColor: modelData.enabled ? Theming.primary : Theming.surfaceOn
                            onClicked: root.openEditSheet(modelData)
                        }

                        MatusButton {
                            size: MatusButton.Size.XXS
                            showText: false
                            iconName: "delete_outline"
                            customColor: modelData.enabled ? Theming.withAlpha(Theming.error, 0.15) : Theming.withAlpha(Theming.surfaceContainerHighest, MatusConfig.appearance.layerTransparency)
                            customTextColor: modelData.enabled ? Theming.error : Theming.withAlpha(Theming.surfaceOn, 0.7)
                            onClicked: MatusAlarmService.deleteAlarm(modelData.id)
                        }
                    }
                }
            }
        }
    }

    // ── 2. Add / Configure Alarm Sheet ──
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingMd
        visible: root.isAddingAlarm

        // Header: Back button + Title + Save button
        RowLayout {
            Layout.fillWidth: true
            spacing: Theming.spacingSm

            MatusButton {
                size: MatusButton.Size.XS
                showText: false
                iconName: "arrow_back"
                onClicked: {
                    root.isAddingAlarm = false;
                    root.editingAlarmId = "";
                }
            }

            Text {
                Layout.fillWidth: true
                text: root.editingAlarmId !== "" ? "Edit Alarm" : "New Alarm"
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: Theming.fontAxesBold
                color: Theming.surfaceOn
            }

            MatusButton {
                size: MatusButton.Size.XS
                iconName: "check"
                text: "Save"
                customColor: Theming.primary
                customTextColor: Theming.primaryOn
                onClicked: root.saveAlarm()
            }
        }

        // Hero Time Input Card (interactive hour & minute display with scroll & click)
        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: Math.round(90 * Theming.paddingMultiplier)
            radius: Theming.radiusLg
            color: Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

            RowLayout {
                anchors.centerIn: parent
                spacing: Theming.spacingMd

                // Hour Box
                Rectangle {
                    implicitWidth: Math.round(72 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(70 * Theming.paddingMultiplier)
                    radius: Theming.radiusMd
                    color: Theming.primaryContainer

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 0

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: String(root.newHour).padStart(2, "0")
                            font.family: Theming.fontFamily
                            font.pixelSize: Math.round(36 * Theming.fontMultiplier)
                            font.variableAxes: Theming.fontAxesBold
                            color: Theming.primaryContainerOn
                            renderType: Text.NativeRendering
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onWheel: wheel => {
                            if (wheel.angleDelta.y > 0)
                                root.newHour = (root.newHour + 1) % 24;
                            else
                                root.newHour = (root.newHour - 1 + 24) % 24;
                        }
                        onClicked: root.newHour = (root.newHour + 1) % 24
                    }
                }

                Text {
                    text: ":"
                    font.family: Theming.fontFamily
                    font.pixelSize: Math.round(36 * Theming.fontMultiplier)
                    font.variableAxes: Theming.fontAxesBold
                    color: Theming.surfaceOn
                }

                // Minute Box
                Rectangle {
                    implicitWidth: Math.round(72 * Theming.paddingMultiplier)
                    implicitHeight: Math.round(70 * Theming.paddingMultiplier)
                    radius: Theming.radiusMd
                    color: Theming.primaryContainer

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 0

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: String(root.newMinute).padStart(2, "0")
                            font.family: Theming.fontFamily
                            font.pixelSize: Math.round(36 * Theming.fontMultiplier)
                            font.variableAxes: Theming.fontAxesBold
                            color: Theming.primaryContainerOn
                            renderType: Text.NativeRendering
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onWheel: wheel => {
                            if (wheel.angleDelta.y > 0)
                                root.newMinute = (root.newMinute + 5) % 60;
                            else
                                root.newMinute = (root.newMinute - 5 + 60) % 60;
                        }
                        onClicked: root.newMinute = (root.newMinute + 5) % 60
                    }
                }
            }
        }

        // Repeat Days Row
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theming.spacingSm

            Text {
                text: "Repeat"
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                font.variableAxes: Theming.fontAxesDemiBold
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            }

            RowLayout {
                Layout.alignment: Qt.AlignHCenter
                spacing: Theming.spacingSm

                Repeater {
                    model: 7

                    delegate: MatusButton {
                        required property int index

                        readonly property bool selected: root.newDays.includes(index)

                        size: MatusButton.Size.XS
                        showIcon: false
                        text: root.dayLetters[index]
                        active: selected
                        onClicked: root.toggleNewDay(index)
                    }
                }
            }
        }

        // Label Section
        ColumnLayout {
            Layout.fillWidth: true
            spacing: Theming.spacingSm

            Text {
                text: "Label"
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                font.variableAxes: Theming.fontAxesDemiBold
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            }

            StyledTextInput {
                id: labelInput

                Layout.fillWidth: true
                placeholderText: "Alarm name (optional)"
                text: root.newLabel
                onTextEdited: t => root.newLabel = t
            }
        }

        Item {
            Layout.fillHeight: true
        }
    }
}
