pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Visual

// Checklist widget, end4 TodoWidget port. Backed by MatusTodoService
// ({ id, text, done }) instead of end4's index-based Todo store. Raw sizes
// preserved — bgwidgets don't use design tokens.
Item {
    id: root

    // --- Local State ---
    property string mode: "list"
    property string editingText: ""

    // --- Functions ---

    function openNewTask() {
        root.editingText = "";
        root.mode = "edit";
    }

    function saveAndBack() {
        if (root.editingText.trim().length > 0)
            MatusTodoService.addTask(root.editingText.trim());
        root.mode = "list";
    }

    onModeChanged: {
        MatusState.desktopWidgetEditing = root.mode === "edit";
        if (root.mode === "edit")
            Qt.callLater(() => editTextArea.forceActiveFocus());
    }

    // --- Layout & Geometry ---

    implicitWidth: 276
    implicitHeight: 252
    width: implicitWidth
    height: implicitHeight

    Component.onDestruction: {
        if (root.mode === "edit")
            MatusState.desktopWidgetEditing = false;
    }

    // Card body
    Rectangle {
        id: card

        anchors.fill: parent
        radius: 30
        color: Theming.primaryContainer

        // List page
        ColumnLayout {
            id: listPage

            anchors.fill: parent
            anchors.margins: 12
            spacing: 10
            visible: root.mode === "list"
            opacity: root.mode === "list" ? 1 : 0

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                MatusText {
                    Layout.topMargin: -4
                    Layout.leftMargin: 8
                    size: Theming.fontSizeHuge
                    weight: MatusText.Weight.Medium
                    color: Theming.primaryContainerOn
                    text: "To-Do"
                }

                Item {
                    Layout.fillWidth: true
                }

                MatusIconButton {
                    Layout.rightMargin: 4
                    Layout.alignment: Qt.AlignVCenter
                    buttonSize: 38
                    iconSize: Theming.iconSize
                    iconName: "add"
                    active: true
                    customBgColor: Theming.primary
                    customIcon: Theming.primaryOn
                    onClicked: root.openNewTask()
                }
            }

            ListView {
                id: todoListView

                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 6
                model: MatusTodoService.tasks

                delegate: SwipeDelegate {
                    id: taskCard

                    required property var modelData
                    required property int index

                    property color bg: {
                        const cyclePos = index % 3;
                        if (cyclePos === 0)
                            return Theming.tertiary;
                        if (cyclePos === 1)
                            return Theming.secondary;
                        return Theming.primary;
                    }
                    property color fg: {
                        const cyclePos = index % 3;
                        if (cyclePos === 0)
                            return Theming.tertiaryOn;
                        if (cyclePos === 1)
                            return Theming.secondaryOn;
                        return Theming.primaryOn;
                    }

                    width: todoListView.width
                    implicitHeight: 55
                    padding: 0
                    background: null
                    clip: true

                    contentItem: Rectangle {
                        radius: 12
                        color: taskCard.bg
                        width: parent.width - Math.abs(taskCard.swipe.position) * 6
                        opacity: taskCard.modelData.done ? 0.6 : 1

                        RowLayout {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 4
                            anchors.rightMargin: 12
                            spacing: 4

                            Rectangle {
                                Layout.leftMargin: 8
                                Layout.preferredWidth: 26
                                Layout.preferredHeight: 26
                                radius: 999
                                color: taskCard.modelData.done ? Theming.withAlpha(taskCard.fg, 0.2) : "transparent"
                                border.width: 2
                                border.color: taskCard.fg

                                MatusIcon {
                                    anchors.centerIn: parent
                                    visible: taskCard.modelData.done
                                    text: "check"
                                    font.pixelSize: Theming.fontSizeNormal
                                    color: taskCard.fg
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: MatusTodoService.toggleTask(taskCard.modelData.id)
                                }
                            }

                            MatusText {
                                Layout.fillWidth: true
                                color: taskCard.fg
                                text: taskCard.modelData.text
                                elide: Text.ElideRight
                                maximumLineCount: 1
                                font.strikeout: taskCard.modelData.done
                            }
                        }
                    }

                    swipe.right: Rectangle {
                        width: 64
                        anchors.right: parent.right
                        height: parent.height
                        radius: 12
                        color: Theming.error

                        SwipeDelegate.onClicked: MatusTodoService.removeTask(taskCard.modelData.id)

                        MatusIcon {
                            anchors.centerIn: parent
                            text: "delete"
                            font.pixelSize: Theming.fontSizeLarger
                            color: Theming.errorOn
                        }
                    }
                }
            }
        }

        // Edit page
        ColumnLayout {
            id: editPage

            anchors.fill: parent
            anchors.margins: 12
            spacing: 10
            visible: root.mode === "edit"
            opacity: root.mode === "edit" ? 1 : 0

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 4

                Rectangle {
                    radius: 999
                    color: "transparent"
                    implicitWidth: 28
                    implicitHeight: 28

                    MatusIcon {
                        anchors.centerIn: parent
                        font.pixelSize: Theming.fontSizeNormal
                        text: "arrow_back"
                        color: Theming.primaryContainerOn
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.mode = "list"
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                MatusIconButton {
                    Layout.rightMargin: 4
                    Layout.alignment: Qt.AlignVCenter
                    buttonSize: 38
                    iconSize: Theming.iconSize
                    iconName: "save"
                    active: true
                    customBgColor: Theming.primary
                    customIcon: Theming.primaryOn
                    onClicked: root.saveAndBack()
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 12
                color: Theming.surfaceContainerLow

                TextArea {
                    id: editTextArea

                    anchors.fill: parent
                    anchors.margins: 8
                    text: root.editingText
                    wrapMode: TextArea.Wrap
                    placeholderText: "Type your task..."
                    color: Theming.surfaceOn
                    placeholderTextColor: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    background: null
                    onTextChanged: root.editingText = text
                }
            }
        }
    }
}
