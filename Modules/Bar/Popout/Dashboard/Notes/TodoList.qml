pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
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
                placeholderText: "Add a task…"
                onAccepted: root.addFromInput()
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
            visible: MatusTodoService.tasks.length > 0
            clip: true
            layer.enabled: true
            layer.effect: MatusFadeEffect {
                view: taskFlickable
            }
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

                // Glide remaining rows into place when a sibling leaves or reorders
                move: Transition {
                    NumberAnimation {
                        property: "y"
                        duration: MatusMotion.durationMedium2
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveStandard
                    }
                }

                Repeater {
                    model: ScriptModel {
                        values: MatusTodoService.tasks
                    }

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
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true
            visible: MatusTodoService.tasks.length === 0

            Column {
                anchors.centerIn: parent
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

        // Slide the row out before dropping it from the model — the Column's
        // move Transition then glides the remaining rows into place
        function remove() {
            if (exitAnim.running)
                return;
            exitAnim.start();
        }

        // Height grows with wrapped text; floor keeps short rows comfortable
        implicitHeight: Math.max(Math.round(36 * Theming.paddingMultiplier), rowLayout.implicitHeight + Theming.spacing)
        radius: Theming.radiusSm
        color: Theming.withAlpha(Theming.surfaceContainerHigh, rowHover.hovered ? MatusConfig.appearance.layerTransparency : 0)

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

            // Reorder rail — fixed left slot so rows never reflow
            RowLayout {
                spacing: Theming.spacingSm

                RowGlyph {
                    glyph: "keyboard_arrow_up"
                    onClicked: rowRoot.moveRequested(rowRoot.task.id, -1)
                }

                RowGlyph {
                    glyph: "keyboard_arrow_down"
                    onClicked: rowRoot.moveRequested(rowRoot.task.id, 1)
                }
            }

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

            // Remove — fixed right slot so the text width never changes
            RowGlyph {
                glyph: "close"
                hoverColor: Theming.error
                onClicked: rowRoot.remove()
            }
        }

        // Delayed removal — fires after the slide-out so the model drop is seamless
        ParallelAnimation {
            id: exitAnim

            onStopped: rowRoot.removeRequested(rowRoot.task.id)

            NumberAnimation {
                target: rowRoot
                property: "x"
                to: -rowRoot.width * 0.5
                duration: MatusMotion.durationMedium1
                easing.type: Easing.BezierSpline
                easing.bezierCurve: MatusMotion.curveStandardAccel
            }

            NumberAnimation {
                target: rowRoot
                property: "opacity"
                to: 0
                duration: MatusMotion.durationMedium1
            }
        }
    }

    component RowGlyph: Item {
        // --- Public API ---
        property string glyph
        property color hoverColor: Theming.surfaceOn

        signal clicked

        implicitWidth: Theming.iconSizeSm + Theming.spacingSm * 2
        implicitHeight: implicitWidth

        MouseArea {
            id: glyphHover

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: parent.clicked()
        }

        MatusIcon {
            anchors.centerIn: parent
            text: parent.glyph
            color: glyphHover.containsMouse ? hoverColor : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
            font.pixelSize: Theming.iconSizeSm

            Behavior on color {
                MatusBarColorAnimation {}
            }
        }
    }
}
