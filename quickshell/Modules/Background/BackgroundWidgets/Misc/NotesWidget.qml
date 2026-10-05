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
import qs.Components.Shapes
import qs.Components.Visual

// Material 3 Expressive sticky notes widget. Backed by MatusNotesService
// ({ id, title, body, color, pinned, updatedAt }). Supports rich note cards,
// pastel color palettes, pushpin status, smooth spatial transitions, and
// Wayland focus-editing integration.
Item {
    id: root

    // --- Local State ---
    property string mode: "list"
    property string editingId: ""
    property string editingTitle: ""
    property string editingBody: ""
    property string editingColor: ""
    property bool isPinned: false
    property bool isNewNote: false

    // --- Functions ---
    function openNewNote() {
        root.editingId = "";
        root.editingTitle = "";
        root.editingBody = "";
        root.editingColor = "";
        root.isPinned = false;
        root.isNewNote = true;
        root.mode = "edit";
    }

    function openNote(note) {
        root.editingId = note.id;
        root.editingTitle = note.title;
        root.editingBody = note.body;
        root.editingColor = note.color || "";
        root.isPinned = note.pinned === true;
        root.isNewNote = false;
        root.mode = "edit";
    }

    function saveAndBack() {
        const title = root.editingTitle.trim();
        const body = root.editingBody.trim();
        if (title.length === 0 && body.length === 0) {
            if (!root.isNewNote && root.editingId !== "")
                MatusNotesService.removeNote(root.editingId);
        } else {
            if (root.isNewNote) {
                const newId = MatusNotesService.addNote();
                MatusNotesService.updateNote(newId, title, body, root.editingColor);
                if (root.isPinned)
                    MatusNotesService.togglePin(newId);
            } else {
                MatusNotesService.updateNote(root.editingId, title, body, root.editingColor);
                const current = MatusNotesService.notes.find(n => n.id === root.editingId);
                if (current && (current.pinned === true) !== root.isPinned)
                    MatusNotesService.togglePin(root.editingId);
            }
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

    // --- Layout & Geometry ---
    implicitWidth: 280
    implicitHeight: 260
    width: implicitWidth
    height: implicitHeight

    onModeChanged: {
        MatusState.desktopWidgetEditing = root.mode === "edit";
        if (root.mode === "edit")
            Qt.callLater(() => titleInput.forceActiveFocus());
    }

    Component.onDestruction: {
        if (root.mode === "edit")
            MatusState.desktopWidgetEditing = false;
    }

    // Outer card container
    Rectangle {
        id: card

        anchors.fill: parent
        radius: 28
        color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

        // List Stage
        Item {
            id: listStage

            anchors.fill: parent
            anchors.margins: 14
            x: root.mode === "list" ? 0 : -24
            opacity: root.mode === "list" ? 1.0 : 0.0
            scale: root.mode === "list" ? 1.0 : 0.95
            visible: opacity > 0.01
            enabled: root.mode === "list"

            Behavior on x {
                MatusAnim {
                    type: MatusAnim.DefaultSpatial
                }
            }

            Behavior on scale {
                MatusAnim {
                    type: MatusAnim.DefaultSpatial
                }
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.DefaultEffects
                }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 10

                // Header Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        radius: 10
                        color: Theming.primaryContainer

                        MatusIcon {
                            anchors.centerIn: parent
                            text: "sticky_note_2"
                            color: Theming.primaryContainerOn
                            font.pixelSize: 18
                        }
                    }

                    MatusText {
                        text: "Notes"
                        size: Theming.fontSizeLarge
                        weight: MatusText.Weight.DemiBold
                        color: Theming.surfaceOn
                    }

                    Rectangle {
                        visible: MatusNotesService.notes.length > 0
                        Layout.preferredHeight: 18
                        Layout.preferredWidth: countText.implicitWidth + 10
                        radius: 9
                        color: Theming.surfaceContainerHighest

                        MatusText {
                            id: countText

                            anchors.centerIn: parent
                            text: MatusNotesService.notes.length.toString()
                            size: Theming.fontSizeSmallest
                            weight: MatusText.Weight.Medium
                            color: Theming.surfaceVariantOn
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    MatusIconButton {
                        id: addButton

                        buttonSize: 34
                        iconSize: Theming.iconSize
                        iconName: "add"
                        morphShape: MaterialShape.Shape.Cookie9Sided
                        customBgColor: Theming.primary
                        iconColor: Theming.primaryOn
                        customIcon: Theming.primaryOn
                        customRipple: Theming.primaryOn
                        onClicked: root.openNewNote()
                    }
                }

                // Cards List View
                ListView {
                    id: notesListView

                    visible: MatusNotesService.notes.length > 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 8
                    model: ScriptModel {
                        objectProp: "id"
                        values: MatusNotesService.notes
                    }

                    delegate: SwipeDelegate {
                        id: noteCardDelegate

                        required property var modelData
                        required property int index

                        readonly property bool tinted: modelData.color !== undefined && modelData.color !== ""
                        readonly property color cardTint: tinted ? Qt.color(modelData.color) : Theming.primary
                        readonly property color cardBg: tinted ? Theming.withAlpha(cardTint, modelData.pinned ? 0.28 : 0.18) : Theming.withAlpha(modelData.pinned ? Theming.surfaceContainerHighest : Theming.surfaceContainerHigh, 0.85)

                        width: notesListView.width
                        implicitHeight: cardContentCol.implicitHeight + 16
                        padding: 0
                        background: null
                        clip: true
                        onClicked: root.openNote(noteCardDelegate.modelData)

                        contentItem: Rectangle {
                            radius: 14
                            color: noteCardDelegate.cardBg
                            width: parent.width - Math.abs(noteCardDelegate.swipe.position) * 6

                            Behavior on color {
                                MatusColorAnim {
                                    type: MatusAnim.FastEffects
                                }
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: parent.radius
                                color: Theming.withAlpha(Theming.surfaceOn, cardHover.hovered ? Theming.opacityHover : 0)

                                Behavior on color {
                                    MatusColorAnim {
                                        type: MatusAnim.FastEffects
                                    }
                                }
                            }

                            HoverHandler {
                                id: cardHover
                            }

                            MatusRipple {
                                id: cardRipple

                                anchors.fill: parent
                                cornerRadius: 14
                            }

                            ColumnLayout {
                                id: cardContentCol

                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 4

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    MatusText {
                                        Layout.fillWidth: true
                                        text: root.displayText(noteCardDelegate.modelData)
                                        size: Theming.fontSizeNormal
                                        weight: MatusText.Weight.DemiBold
                                        color: Theming.surfaceOn
                                        elide: Text.ElideRight
                                        maximumLineCount: 1
                                    }

                                    Item {
                                        Layout.preferredWidth: 20
                                        Layout.preferredHeight: 20

                                        MatusIcon {
                                            anchors.centerIn: parent
                                            text: "push_pin"
                                            fill: noteCardDelegate.modelData.pinned ? 1 : 0
                                            color: noteCardDelegate.modelData.pinned ? (noteCardDelegate.tinted ? noteCardDelegate.cardTint : Theming.primary) : Theming.withAlpha(Theming.surfaceOn, 0.35)
                                            font.pixelSize: 14

                                            Behavior on color {
                                                MatusColorAnim {
                                                    type: MatusAnim.FastEffects
                                                }
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: mouse => {
                                                mouse.accepted = true;
                                                MatusNotesService.togglePin(noteCardDelegate.modelData.id);
                                            }
                                        }
                                    }
                                }

                                MatusText {
                                    visible: noteCardDelegate.modelData.body !== "" && noteCardDelegate.modelData.body !== noteCardDelegate.modelData.title
                                    Layout.fillWidth: true
                                    text: noteCardDelegate.modelData.body
                                    size: Theming.fontSizeSmallie
                                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                                    elide: Text.ElideRight
                                    maximumLineCount: 2
                                    wrapMode: Text.Wrap
                                    lineHeight: 1.15
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 4

                                    Rectangle {
                                        Layout.preferredHeight: 18
                                        Layout.preferredWidth: dateRow.implicitWidth + 10
                                        radius: Theming.radiusPill
                                        color: Theming.withAlpha(Theming.surfaceOn, 0.08)

                                        Row {
                                            id: dateRow

                                            anchors.centerIn: parent
                                            spacing: 3

                                            MatusIcon {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: "schedule"
                                                font.pixelSize: 10
                                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                                            }

                                            MatusText {
                                                anchors.verticalCenter: parent.verticalCenter
                                                text: Qt.formatDateTime(new Date(noteCardDelegate.modelData.updatedAt || Date.now()), "d MMM, hh:mm")
                                                size: Theming.fontSizeSmallest
                                                weight: MatusText.Weight.Medium
                                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                                            }
                                        }
                                    }

                                    Item {
                                        Layout.fillWidth: true
                                    }
                                }
                            }
                        }

                        swipe.right: Rectangle {
                            width: 58
                            anchors.right: parent.right
                            height: parent.height
                            radius: 14
                            color: Theming.error

                            SwipeDelegate.onClicked: MatusNotesService.removeNote(noteCardDelegate.modelData.id)

                            MatusIcon {
                                anchors.centerIn: parent
                                text: "delete"
                                font.pixelSize: Theming.fontSizeLarger
                                color: Theming.errorOn
                            }
                        }
                    }

                    ScrollBar.vertical: MatusScrollBar {
                        flickable: notesListView
                    }
                }

                // Empty State
                ColumnLayout {
                    visible: MatusNotesService.notes.length === 0
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.alignment: Qt.AlignCenter
                    spacing: 6

                    MatusIcon {
                        Layout.alignment: Qt.AlignHCenter
                        text: "sticky_note_2"
                        font.pixelSize: 38
                        color: Theming.withAlpha(Theming.surfaceOn, 0.25)
                    }

                    MatusText {
                        Layout.alignment: Qt.AlignHCenter
                        text: "No notes yet"
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.Medium
                        color: Theming.withAlpha(Theming.surfaceOn, 0.5)
                    }

                    MatusText {
                        Layout.alignment: Qt.AlignHCenter
                        text: "Tap + to create a note"
                        size: Theming.fontSizeSmallie
                        color: Theming.withAlpha(Theming.surfaceOn, 0.35)
                    }
                }
            }
        }

        // Edit Stage
        Item {
            id: editStage

            anchors.fill: parent
            anchors.margins: 14
            x: root.mode === "edit" ? 0 : 24
            opacity: root.mode === "edit" ? 1.0 : 0.0
            scale: root.mode === "edit" ? 1.0 : 0.95
            visible: opacity > 0.01
            enabled: root.mode === "edit"

            Behavior on x {
                MatusAnim {
                    type: MatusAnim.DefaultSpatial
                }
            }

            Behavior on scale {
                MatusAnim {
                    type: MatusAnim.DefaultSpatial
                }
            }

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.DefaultEffects
                }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 8

                // Header Bar
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    MatusIconButton {
                        buttonSize: 32
                        iconSize: Theming.iconSizeSm
                        iconName: "arrow_back"
                        customBgColor: Theming.surfaceContainerHighest
                        iconColor: Theming.surfaceOn
                        customIcon: Theming.surfaceOn
                        onClicked: root.saveAndBack()
                    }

                    MatusText {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        text: root.isNewNote ? "New Note" : "Edit Note"
                        size: Theming.fontSizeNormal
                        weight: MatusText.Weight.DemiBold
                        color: Theming.surfaceOn
                    }

                    MatusIconButton {
                        buttonSize: 32
                        iconSize: Theming.iconSizeSm
                        iconName: "push_pin"
                        active: root.isPinned
                        iconFill: root.isPinned ? 1 : 0
                        customBgColor: root.isPinned ? Theming.primaryContainer : Theming.surfaceContainerHighest
                        iconColor: root.isPinned ? Theming.primaryContainerOn : Theming.surfaceOn
                        customIcon: root.isPinned ? Theming.primaryContainerOn : Theming.surfaceOn
                        onClicked: root.isPinned = !root.isPinned
                    }

                    MatusIconButton {
                        visible: !root.isNewNote
                        buttonSize: 32
                        iconSize: Theming.iconSizeSm
                        iconName: "delete"
                        customBgColor: Theming.errorContainer
                        iconColor: Theming.errorContainerOn
                        customIcon: Theming.errorContainerOn
                        onClicked: {
                            if (root.editingId !== "")
                                MatusNotesService.removeNote(root.editingId);
                            root.mode = "list";
                        }
                    }

                    MatusIconButton {
                        buttonSize: 32
                        iconSize: Theming.iconSizeSm
                        iconName: "check"
                        morphShape: MaterialShape.Shape.Cookie9Sided
                        customBgColor: Theming.primary
                        iconColor: Theming.primaryOn
                        customIcon: Theming.primaryOn
                        onClicked: root.saveAndBack()
                    }
                }

                // Title Input Field
                StyledTextInput {
                    id: titleInput

                    Layout.fillWidth: true
                    text: root.editingTitle
                    placeholderText: "Title..."
                    fontAxes: Theming.fontAxesMedium
                    onTextEdited: t => root.editingTitle = t
                    onAccepted: bodyTextEdit.forceActiveFocus()
                    onTabPressed: event => bodyTextEdit.forceActiveFocus()
                }

                // Body Input Area
                Rectangle {
                    id: bodyContainer

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 12
                    color: Theming.surfaceContainerLow
                    border.color: bodyTextEdit.activeFocus ? Theming.primary : Theming.outlineVariant
                    border.width: bodyTextEdit.activeFocus ? 2 : 1

                    Behavior on border.color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }

                    TapHandler {
                        cursorShape: Qt.IBeamCursor
                        onTapped: bodyTextEdit.forceActiveFocus()
                    }

                    Flickable {
                        id: bodyScroll

                        function ensureCursorVisible() {
                            const cursor = bodyTextEdit.cursorRectangle;
                            if (contentY >= cursor.y)
                                contentY = cursor.y;
                            else if (contentY + height <= cursor.y + cursor.height)
                                contentY = cursor.y + cursor.height - height;
                        }

                        anchors.fill: parent
                        anchors.margins: 8
                        contentWidth: width
                        contentHeight: Math.max(height, bodyTextEdit.implicitHeight)
                        clip: true

                        TextEdit {
                            id: bodyTextEdit

                            width: bodyScroll.width
                            height: Math.max(bodyScroll.height, implicitHeight)
                            text: root.editingBody
                            color: Theming.surfaceOn
                            selectionColor: Theming.withAlpha(Theming.primary, 0.4)
                            selectedTextColor: Theming.surfaceOn
                            font.family: Theming.fontFamily
                            font.pixelSize: Theming.fontSizeSmall
                            font.variableAxes: Theming.fontAxesRegular
                            wrapMode: TextEdit.Wrap
                            textFormat: TextEdit.PlainText
                            onCursorRectangleChanged: bodyScroll.ensureCursorVisible()
                            onTextChanged: root.editingBody = text
                            cursorDelegate: Rectangle {
                                visible: bodyTextEdit.cursorVisible
                                color: Theming.primary
                                radius: Theming.radiusTrack
                                width: 2
                            }

                            Keys.onTabPressed: event => titleInput.forceActiveFocus()
                            Keys.onBacktabPressed: event => titleInput.forceActiveFocus()

                            MatusText {
                                anchors.top: parent.top
                                anchors.left: parent.left
                                visible: bodyTextEdit.text === "" && !bodyTextEdit.activeFocus
                                text: "Note content..."
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                size: Theming.fontSizeSmall
                            }
                        }

                        ScrollBar.vertical: MatusScrollBar {
                            flickable: bodyScroll
                        }
                    }
                }

                // Footer Toolbar (Color Swatches Palette)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    MatusText {
                        text: "Color:"
                        size: Theming.fontSizeSmallest
                        weight: MatusText.Weight.Medium
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    }

                    Row {
                        spacing: 6

                        Repeater {
                            model: MatusNotesService.notePalette

                            delegate: Item {
                                id: swatchItem

                                required property string modelData
                                required property int index

                                readonly property bool isSelected: root.editingColor === modelData

                                width: 22
                                height: 22

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 11
                                    color: swatchItem.modelData === "" ? Theming.surfaceContainerHighest : swatchItem.modelData
                                    border.width: swatchItem.isSelected ? 2 : 0
                                    border.color: Theming.primary

                                    MatusIcon {
                                        anchors.centerIn: parent
                                        text: swatchItem.isSelected ? "check" : (swatchItem.modelData === "" ? "block" : "")
                                        color: swatchItem.modelData === "" ? Theming.surfaceOn : Qt.rgba(0, 0, 0, 0.6)
                                        font.pixelSize: 11
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.editingColor = swatchItem.modelData
                                }
                            }
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    MatusIcon {
                        text: "schedule"
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        font.pixelSize: 12
                    }

                    MatusText {
                        text: Qt.formatDateTime(new Date(), "hh:mm")
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                        size: Theming.fontSizeSmallest
                    }
                }
            }
        }
    }
}
