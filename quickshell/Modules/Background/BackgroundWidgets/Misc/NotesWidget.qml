pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual

// Sticky notes widget, end4 NotesWidget port. Backed by MatusNotesService
// ({ id, title, body, color, pinned }); the single TextArea maps to title +
// body by first line. Raw sizes preserved — bgwidgets don't use tokens.
Item {
    id: root

    // --- Local State ---
    property string mode: "list"
    property var pendingNoteId: null
    property string editingText: ""

    // --- Functions ---

    function openNewNote() {
        root.pendingNoteId = null;
        root.editingText = "";
        root.mode = "edit";
    }

    function openNote(note) {
        root.pendingNoteId = note.id;
        root.editingText = note.title !== "" ? note.title + (note.body !== "" ? "\n" + note.body : "") : note.body;
        root.mode = "edit";
    }

    function saveAndBack() {
        const text = root.editingText.trim();
        if (text.length === 0) {
            if (root.pendingNoteId)
                MatusNotesService.removeNote(root.pendingNoteId);
        } else {
            const firstBreak = text.indexOf("\n");
            const title = firstBreak === -1 ? text : text.substring(0, firstBreak);
            const body = firstBreak === -1 ? "" : text.substring(firstBreak + 1).trim();
            if (root.pendingNoteId)
                MatusNotesService.updateNote(root.pendingNoteId, title, body);
            else
                MatusNotesService.updateNote(MatusNotesService.addNote(), title, body);
        }
        root.mode = "list";
    }

    function displayText(note) {
        if (note.title !== "")
            return note.title;
        if (note.body !== "")
            return note.body.split("\n")[0];
        return "Empty note";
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
                    text: "Notes"
                }

                Item {
                    Layout.fillWidth: true
                }

                MatusIconButton {
                    id: addButton

                    Layout.rightMargin: 4
                    Layout.alignment: Qt.AlignVCenter
                    buttonSize: 38
                    iconSize: Theming.iconSize
                    iconName: "add"
                    morphShape: MaterialShape.Shape.Cookie9Sided
                    customBgColor: Theming.primary
                    customIcon: Theming.primaryOn
                    iconColor: Theming.primaryOn
                    customRipple: Theming.primaryOn
                    onClicked: root.openNewNote()
                }
            }

            ListView {
                id: notesListView

                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                spacing: 6
                model: MatusNotesService.notes

                delegate: SwipeDelegate {
                    id: noteCard

                    required property var modelData
                    required property int index

                    property color bg: {
                        const cyclePos = index % 3;
                        if (cyclePos === 0)
                            return Theming.primary;
                        if (cyclePos === 1)
                            return Theming.secondary;
                        return Theming.tertiary;
                    }
                    property color fg: {
                        const cyclePos = index % 3;
                        if (cyclePos === 0)
                            return Theming.primaryOn;
                        if (cyclePos === 1)
                            return Theming.secondaryOn;
                        return Theming.tertiaryOn;
                    }

                    width: notesListView.width
                    implicitHeight: 55
                    padding: 0
                    background: null
                    clip: true
                    onClicked: root.openNote(noteCard.modelData)

                    contentItem: Rectangle {
                        radius: 12
                        color: noteCard.bg
                        width: parent.width - Math.abs(noteCard.swipe.position) * 6

                        RowLayout {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 4

                            MatusIcon {
                                visible: noteCard.modelData.pinned === true
                                text: "push_pin"
                                font.pixelSize: Theming.fontSizeSmall
                                color: noteCard.fg
                                Layout.alignment: Qt.AlignVCenter
                            }

                            MatusText {
                                Layout.fillWidth: true
                                color: noteCard.fg
                                text: root.displayText(noteCard.modelData)
                                elide: Text.ElideRight
                                maximumLineCount: 1
                            }
                        }
                    }

                    swipe.right: Rectangle {
                        width: 64
                        anchors.right: parent.right
                        height: parent.height
                        radius: 12
                        color: Theming.error

                        SwipeDelegate.onClicked: MatusNotesService.removeNote(noteCard.modelData.id)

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

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.mode = "list"
                    }

                    MatusIcon {
                        anchors.centerIn: parent
                        font.pixelSize: Theming.fontSizeNormal
                        text: "arrow_back"
                        color: Theming.primaryContainerOn
                    }
                }

                Item {
                    Layout.fillWidth: true
                }

                MatusIconButton {
                    Layout.alignment: Qt.AlignVCenter
                    buttonSize: 38
                    iconSize: Theming.iconSize
                    iconName: "delete"
                    visible: root.pendingNoteId !== null
                    customBgColor: Theming.error
                    customIcon: Theming.errorOn
                    active: true
                    onClicked: {
                        MatusNotesService.removeNote(root.pendingNoteId);
                        root.mode = "list";
                    }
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
                    placeholderText: "Type your note..."
                    color: Theming.surfaceOn
                    placeholderTextColor: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    background: null
                    onTextChanged: root.editingText = text
                }
            }
        }
    }
}
