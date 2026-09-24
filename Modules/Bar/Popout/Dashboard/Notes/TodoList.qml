pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Buttons
import qs.Components.Inputs
import qs.Components.Visual
import qs.Modules.Bar.Components

// To-do checklist card: inline add input on top, scrollable list of
// check-off rows below. Tapping a row's box flips done; done rows dim with
// a strikethrough and a footer action clears them.
Rectangle {
    id: root

    // --- Layout & Geometry ---
    readonly property int checkBoxSize: Math.round(20 * Theming.paddingMultiplier)

    // --- Functions ---
    function addFromInput() {
        MatusTodoService.addTask(taskInput.text);
        taskInput.text = "";
        taskInput.forceActiveFocus();
    }

    radius: Theming.radiusLg
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingMd

        // Checklist header
        RowLayout {
            Layout.fillWidth: true
            spacing: Theming.spacing

            MatusIcon {
                text: "checklist"
                color: Theming.primary
                font.pixelSize: Theming.iconSizeLg
            }

            Text {
                text: "To-do"
                color: Theming.surfaceOn
                font.family: Theming.fontFamily
                font.variableAxes: Theming.fontAxesMedium
                font.pixelSize: Theming.fontSizeLarge
            }

            Item {
                Layout.fillWidth: true
            }

            Text {
                visible: MatusTodoService.tasks.length > 0
                text: MatusTodoService.doneCount + "/" + MatusTodoService.tasks.length
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmallie
            }
        }

        // Add-task row
        RowLayout {
            Layout.fillWidth: true
            spacing: Theming.spacing

            StyledTextInput {
                id: taskInput

                Layout.fillWidth: true
                onAccepted: root.addFromInput()

                Text {
                    anchors.left: parent.left
                    anchors.leftMargin: Theming.spacingMd
                    anchors.verticalCenter: parent.verticalCenter
                    visible: taskInput.text === "" && !taskInput.textInput.activeFocus
                    text: "Add a task…"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                }
            }

            TintedIconButton {
                iconName: "add"
                onClicked: root.addFromInput()
            }
        }

        // Checklist rows
        Flickable {
            id: taskFlickable

            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            contentWidth: width
            contentHeight: taskColumn.implicitHeight

            // Focus catcher — clicks on empty list space drop input focus
            MouseArea {
                anchors.fill: parent
                onClicked: taskFlickable.forceActiveFocus()
            }

            Column {
                id: taskColumn

                width: taskFlickable.width
                spacing: Theming.spacingSm

                Repeater {
                    model: MatusTodoService.tasks

                    delegate: TaskRow {
                        required property var modelData

                        width: parent.width
                        task: modelData
                        checkBoxSize: root.checkBoxSize
                        onToggled: id => MatusTodoService.toggleTask(id)
                        onRemoveRequested: id => MatusTodoService.removeTask(id)
                        onMoveRequested: (id, offset) => MatusTodoService.moveTask(id, offset)
                    }
                }
            }

            ScrollBar.vertical: MatusScrollBar {
                flickable: taskFlickable
            }
        }

        // Empty state
        Column {
            Layout.alignment: Qt.AlignHCenter | Qt.AlignVCenter
            visible: MatusTodoService.tasks.length === 0
            spacing: Theming.spacingMd

            MatusIcon {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "task_alt"
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                font.pixelSize: Theming.iconSizeXXl
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Nothing to do"
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
            }
        }

        // Clear-done action, only when there is something to clear
        MatusButton {
            Layout.fillWidth: true
            visible: MatusTodoService.doneCount > 0
            text: "Clear done (" + MatusTodoService.doneCount + ")"
            textAlignment: Text.AlignHCenter
            size: MatusButton.Size.S
            onClicked: MatusTodoService.clearDone()
            customColor: Theming.primaryContainer
            customTextColor: Theming.primaryContainerOn
        }
    }

    component TaskRow: Rectangle {
        id: rowRoot

        // --- Public API ---
        property var task: null
        property int checkBoxSize: 0

        // --- Local State ---
        readonly property bool done: task !== null && task.done

        signal toggled(string id)
        signal removeRequested(string id)
        signal moveRequested(string id, int offset)

        // Height grows with wrapped text; floor keeps short rows comfortable
        implicitHeight: Math.max(Math.round(36 * Theming.paddingMultiplier), rowLayout.implicitHeight + Theming.spacing)
        radius: Theming.radiusSm
        color: rowHover.hovered ? Theming.withAlpha(Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency) : "transparent"

        Behavior on color {
            MatusBarColorAnimation {}
        }

        HoverHandler {
            id: rowHover
        }

        // Whole row toggles done — declared first so the delete glyph above
        // still wins the press
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: rowRoot.toggled(rowRoot.task.id)
        }

        RowLayout {
            id: rowLayout

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: Theming.spacing
            anchors.rightMargin: Theming.spacing
            spacing: Theming.spacing

            // Check box (visual — the row click does the toggling)
            Item {
                Layout.preferredWidth: rowRoot.checkBoxSize
                Layout.preferredHeight: rowRoot.checkBoxSize

                Rectangle {
                    anchors.fill: parent
                    radius: Math.round(6 * Theming.radiusMultiplier)
                    color: rowRoot.done ? Theming.primary : Theming.surfaceContainerHighest

                    Behavior on color {
                        MatusBarColorAnimation {}
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "check"
                        color: Theming.primaryOn
                        font.pixelSize: rowRoot.checkBoxSize * 0.7
                        visible: rowRoot.done
                    }
                }
            }

            Text {
                Layout.fillWidth: true
                text: rowRoot.task.text
                color: Theming.withAlpha(Theming.surfaceOn, rowRoot.done ? Theming.opacityHint : 1)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                font.strikeout: rowRoot.done
                wrapMode: Text.Wrap

                Behavior on color {
                    MatusBarColorAnimation {}
                }
            }

            // Hover-reveal reorder + delete cluster
            RowLayout {
                spacing: Theming.spacingSm
                visible: rowHover.hovered

                RowGlyph {
                    glyph: "keyboard_arrow_up"
                    onClicked: rowRoot.moveRequested(rowRoot.task.id, -1)
                }

                RowGlyph {
                    glyph: "keyboard_arrow_down"
                    onClicked: rowRoot.moveRequested(rowRoot.task.id, 1)
                }

                RowGlyph {
                    glyph: "close"
                    onClicked: rowRoot.removeRequested(rowRoot.task.id)
                }
            }
        }
    }

    component RowGlyph: Item {
        // --- Public API ---
        property string glyph

        signal clicked

        implicitWidth: Theming.iconSizeSm + Theming.spacingSm * 2
        implicitHeight: implicitWidth

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }

        MatusIcon {
            anchors.centerIn: parent
            text: parent.glyph
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            font.pixelSize: Theming.iconSizeSm
        }
    }
}
