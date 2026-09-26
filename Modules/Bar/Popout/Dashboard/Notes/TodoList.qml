pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Inputs
import qs.Components.Visual
import qs.Modules.Bar.Components

// To-do checklist card: inline add input on top, scrollable list of
// check-off rows below. Tapping a row's box flips done; done rows dim with
// a strikethrough and a footer action clears them.
Rectangle {
    id: root

    // --- Public API ---
    property bool isOpen: false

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
        id: todoContent

        anchors.fill: parent
        anchors.margins: Theming.spacingMd
        spacing: Theming.spacingMd

        transform: Translate {
            id: contentSlide
        }

        RevealAnim {
            target: todoContent
            trigger: root.isOpen
            slide: contentSlide
            offset: Math.round(32 * Theming.paddingMultiplier)
            delayBase: 140
        }

        // Checklist header
        RowLayout {
            Layout.fillWidth: true
            spacing: Theming.spacing

            Rectangle {
                Layout.preferredWidth: Theming.iconCircleSize
                Layout.preferredHeight: Theming.iconCircleSize
                radius: Theming.iconCircleSize / 2
                color: Theming.primaryContainer

                MatusIcon {
                    anchors.centerIn: parent
                    text: "checklist"
                    color: Theming.primary
                    font.pixelSize: Theming.iconSizeMd
                }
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

            // Done count pill (same treatment as NoteCard's date pill)
            Rectangle {
                visible: MatusTodoService.tasks.length > 0
                implicitWidth: countText.implicitWidth + Theming.spacingMd
                implicitHeight: Theming.iconCircleSize
                radius: Theming.radiusPill
                color: Theming.withAlpha(Theming.surfaceOn, 0.07)

                Text {
                    id: countText

                    anchors.centerIn: parent
                    text: MatusTodoService.doneCount + "/" + MatusTodoService.tasks.length
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmallie
                    font.variableAxes: Theming.fontAxesMedium
                }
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

        // List body — exactly one of rows / empty state is active; stages
        // crossfade in place so the footprint never jumps
        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            // Checklist rows
            ViewStage {
                anchors.fill: parent
                active: MatusTodoService.tasks.length > 0

                Flickable {
                    id: taskFlickable

                    anchors.fill: parent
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
                                objectProp: "id"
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
            }

            // Empty state
            ViewStage {
                anchors.fill: parent
                active: MatusTodoService.tasks.length === 0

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
        }

        // Clear-done action — settles in only when there is something to clear
        MatusButton {
            Layout.fillWidth: true
            opacity: MatusTodoService.doneCount > 0 ? 1 : 0
            scale: MatusTodoService.doneCount > 0 ? 1 : 0.9
            visible: opacity > 0.01
            text: "Clear done (" + MatusTodoService.doneCount + ")"
            textAlignment: Text.AlignHCenter
            size: MatusButton.Size.S
            onClicked: MatusTodoService.clearDone()
            customColor: Theming.primaryContainer
            customTextColor: Theming.primaryContainerOn

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            Behavior on scale {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }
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
        implicitHeight: Math.max(Math.round(40 * Theming.paddingMultiplier), rowLayout.implicitHeight + Theming.spacingSm * 2)
        radius: Theming.radiusSm
        color: Theming.withAlpha(Theming.surfaceContainerHigh, rowHover.hovered ? MatusConfig.appearance.layerTransparency : (rowRoot.done ? 0.3 : 0.6))

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        HoverHandler {
            id: rowHover
        }

        // Whole row toggles done — declared first so the delete glyph above still wins the press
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
            spacing: Theming.spacingSm

            // Check box with springy animated checkmark
            Item {
                Layout.preferredWidth: rowRoot.checkBoxSize
                Layout.preferredHeight: rowRoot.checkBoxSize
                Layout.alignment: Qt.AlignVCenter

                Rectangle {
                    anchors.fill: parent
                    radius: Math.round(7 * Theming.radiusMultiplier)
                    color: rowRoot.done ? Theming.primary : Theming.surfaceContainerHighest

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        text: "check"
                        color: Theming.primaryOn
                        font.pixelSize: Math.round(rowRoot.checkBoxSize * 0.7)
                        scale: rowRoot.done ? 1.0 : 0.0
                        opacity: rowRoot.done ? 1.0 : 0.0
                        visible: opacity > 0

                        Behavior on scale {
                            MatusAnim {
                                type: MatusAnim.FastSpatial
                            }
                        }

                        Behavior on opacity {
                            MatusAnim {
                                type: MatusAnim.FastEffects
                            }
                        }
                    }
                }
            }

            // Task text with strikethrough transition
            Text {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                text: rowRoot.task.text
                color: Theming.withAlpha(Theming.surfaceOn, rowRoot.done ? Theming.opacityHint : 1)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                font.strikeout: rowRoot.done
                wrapMode: Text.Wrap

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            // Action icons cluster: Up, Down, Delete (smoothly reveals on row hover)
            RowLayout {
                spacing: 2
                opacity: rowHover.hovered ? 1.0 : 0.0
                visible: opacity > 0.01
                enabled: rowHover.hovered

                Behavior on opacity {
                    NumberAnimation {
                        duration: MatusMotion.durationFastEffects
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: MatusMotion.curveFastEffects
                    }
                }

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
                    hoverColor: Theming.error
                    onClicked: rowRoot.remove()
                }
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

        implicitWidth: Math.round(22 * Theming.paddingMultiplier)
        implicitHeight: implicitWidth

        Rectangle {
            anchors.fill: parent
            radius: Theming.radiusPill
            color: glyphHover.containsMouse ? Theming.withAlpha(Theming.surfaceOn, 0.12) : "transparent"

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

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
            font.pixelSize: Math.round(15 * Theming.fontMultiplier)

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }
    }

    // Crossfade stage for the mutually exclusive list bodies: fades and
    // settles in when active, releases rendering once faded out
    component ViewStage: Item {
        property bool active: false

        enabled: active
        opacity: active ? 1 : 0
        scale: active ? 1 : 0.97
        visible: opacity > 0.01

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.DefaultEffects
            }
        }

        Behavior on scale {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }
    }
}
