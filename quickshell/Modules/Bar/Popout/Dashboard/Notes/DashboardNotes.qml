pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Overlays
import qs.Components.Visual
import qs.Modules.Bar.Popout.Dashboard.Notes

// Combined notes + checklist dashboard view:
// - Left: Notes card with Grid (2-column) and List (1-column) modes, categorized Pinned and Other sections
// - Right: Redesigned checklist card with M3 morphing checkboxes, animated strikethrough drawing, and Categorized Trash
// - Inline NoteEditor with formatted Markdown preview and raw multiline editing (swaps to full width when editing)
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property var bar: null

    // --- Local State ---
    property string editingId: ""
    readonly property bool editing: root.editingId !== ""
    property bool noteIsNew: false

    readonly property string viewMode: MatusNotesService.viewMode || "grid"
    readonly property var pinnedNotes: MatusNotesService.notes.filter(n => n.pinned === true)
    readonly property var otherNotes: MatusNotesService.notes.filter(n => n.pinned !== true)

    // --- Layout & Geometry ---
    readonly property int viewHeight: Math.round(460 * Theming.paddingMultiplier)
    readonly property int notesWidth: Math.round(520 * Theming.paddingMultiplier)
    readonly property int todoWidth: Math.round(360 * Theming.paddingMultiplier)

    // Currently open note
    readonly property var currentNote: root.editingId === "" ? null : (MatusNotesService.notes.find(n => n.id === root.editingId) ?? null)

    implicitWidth: notesWidth + Theming.spacingMd + todoWidth
    implicitHeight: viewHeight

    RowLayout {
        anchors.fill: parent
        spacing: Theming.spacingMd

        // Notes card: header + view toggle + new-note action, note cards or inline editor
        Rectangle {
            id: notesCard

            Layout.preferredWidth: root.editing ? root.notesWidth + Theming.spacingMd + root.todoWidth : root.notesWidth
            Layout.fillHeight: true
            radius: Theming.radiusLg
            color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

            Behavior on Layout.preferredWidth {
                MatusAnim {
                    id: cardWidthAnim

                    type: MatusAnim.DefaultSpatial
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: Theming.spacingMd
                spacing: Theming.spacingMd

                // Notes header
                RowLayout {
                    id: notesHeader

                    Layout.fillWidth: true
                    spacing: Theming.spacing

                    transform: Translate {
                        id: headerSlide
                    }

                    RevealAnim {
                        target: notesHeader
                        trigger: root.isOpen
                        slide: headerSlide
                        offset: Math.round(24 * Theming.paddingMultiplier)
                        delayBase: 60
                    }

                    Rectangle {
                        Layout.preferredWidth: Theming.iconCircleSize
                        Layout.preferredHeight: Theming.iconCircleSize
                        radius: Theming.iconCircleSize / 2
                        color: Theming.primaryContainer

                        MatusIcon {
                            anchors.centerIn: parent
                            text: "edit_note"
                            color: Theming.primaryContainerOn
                            font.pixelSize: Theming.iconSizeMd
                        }
                    }

                    MatusText {
                        text: "Notes"
                        size: Theming.fontSizeLarge
                        weight: MatusText.Weight.Medium
                    }

                    // Count badge pill
                    Rectangle {
                        implicitWidth: countText.implicitWidth + 12
                        implicitHeight: Math.round(20 * Theming.paddingMultiplier)
                        radius: Theming.radiusPill
                        color: Theming.withAlpha(Theming.surfaceOn, 0.08)

                        MatusText {
                            id: countText

                            anchors.centerIn: parent
                            text: MatusNotesService.notes.length
                            size: Theming.fontSizeSmallest
                            weight: MatusText.Weight.Medium
                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        }
                    }

                    Item {
                        Layout.fillWidth: true
                    }

                    // Grid / List View Toggle Button
                    TintedIconButton {
                        iconName: root.viewMode === "grid" ? "grid_view" : "view_list"
                        active: root.viewMode === "grid"
                        onClicked: MatusNotesService.toggleViewMode()
                    }

                    MatusButton {
                        iconName: "add"
                        text: "New note"
                        size: MatusButton.Size.S
                        customColor: Theming.primaryContainer
                        customTextColor: Theming.primaryContainerOn
                        onClicked: {
                            root.noteIsNew = true;
                            root.editingId = MatusNotesService.addNote();
                        }
                    }
                }

                // View body
                Item {
                    id: viewBody

                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    transform: Translate {
                        id: bodySlide
                    }

                    RevealAnim {
                        target: viewBody
                        trigger: root.isOpen
                        slide: bodySlide
                        offset: -Math.round(32 * Theming.paddingMultiplier)
                        delayBase: 100
                    }

                    // Inline editor while a note is open
                    ViewStage {
                        anchors.fill: parent
                        active: root.currentNote !== null

                        NoteEditor {
                            anchors.fill: parent
                            note: root.currentNote
                            onSaved: (title, body, color) => {
                                MatusNotesService.updateNote(root.editingId, title, body, color);
                                root.noteIsNew = false;
                                root.editingId = "";
                            }
                            onCloseRequested: hasUnsaved => {
                                if (hasUnsaved) {
                                    discardPopup.show("Discard changes?", "", "Your changes haven't been saved yet.", "Discard");
                                } else if (root.noteIsNew && root.currentNote?.title === "" && root.currentNote?.body === "") {
                                    MatusNotesService.removeNote(root.editingId);
                                    root.editingId = "";
                                } else {
                                    root.editingId = "";
                                }
                            }
                            onPinRequested: id => MatusNotesService.togglePin(id)
                            onRemoveRequested: {
                                MatusNotesService.removeNote(root.editingId);
                                root.editingId = "";
                            }
                        }
                    }

                    // Note cards view (Grid or List with Pinned and Other sections)
                    ViewStage {
                        anchors.fill: parent
                        active: root.currentNote === null && MatusNotesService.notes.length > 0 && !cardWidthAnim.running

                        Flickable {
                            id: noteFlickable

                            anchors.fill: parent
                            clip: true
                            layer.enabled: !cardWidthAnim.running
                            layer.effect: MatusFadeEffect {
                                view: noteFlickable
                            }
                            contentWidth: width
                            contentHeight: notesListCol.implicitHeight

                            MouseArea {
                                anchors.fill: parent
                                onClicked: noteFlickable.forceActiveFocus()
                            }

                            Column {
                                id: notesListCol

                                width: noteFlickable.width
                                spacing: Theming.spacingMd

                                // PINNED SECTION
                                Column {
                                    width: parent.width
                                    spacing: Theming.spacingSm
                                    visible: root.pinnedNotes.length > 0

                                    RowLayout {
                                        spacing: 4
                                        visible: root.otherNotes.length > 0

                                        MatusIcon {
                                            text: "push_pin"
                                            color: Theming.primary
                                            font.pixelSize: Theming.iconSizeSm
                                        }

                                        MatusText {
                                            text: "PINNED"
                                            size: Theming.fontSizeSmallest
                                            weight: MatusText.Weight.DemiBold
                                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                                        }
                                    }

                                    Flow {
                                        width: parent.width
                                        spacing: Theming.spacing

                                        Repeater {
                                            model: ScriptModel {
                                                objectProp: "id"
                                                values: root.pinnedNotes
                                            }

                                            delegate: NoteCard {
                                                id: pinnedDelegate

                                                required property int index
                                                required property var modelData

                                                width: root.viewMode === "grid" ? Math.floor((noteFlickable.width - Theming.spacing) / 2) : noteFlickable.width
                                                viewMode: root.viewMode
                                                note: modelData
                                                onOpenRequested: id => root.editingId = id
                                                onPinRequested: id => MatusNotesService.togglePin(id)
                                                onCopyRequested: id => {}
                                                onRemoveRequested: id => MatusNotesService.removeNote(id)
                                                onMoveRequested: (id, offset) => MatusNotesService.moveNote(id, offset)

                                                RevealAnim {
                                                    target: pinnedDelegate
                                                    trigger: root.isOpen
                                                }
                                            }
                                        }
                                    }
                                }

                                // OTHERS SECTION
                                Column {
                                    width: parent.width
                                    spacing: Theming.spacingSm
                                    visible: root.otherNotes.length > 0

                                    RowLayout {
                                        spacing: 4
                                        visible: root.pinnedNotes.length > 0

                                        MatusIcon {
                                            text: "sticky_note_2"
                                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                                            font.pixelSize: Theming.iconSizeSm
                                        }

                                        MatusText {
                                            text: "OTHERS"
                                            size: Theming.fontSizeSmallest
                                            weight: MatusText.Weight.DemiBold
                                            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                                        }
                                    }

                                    Flow {
                                        width: parent.width
                                        spacing: Theming.spacing

                                        Repeater {
                                            model: ScriptModel {
                                                objectProp: "id"
                                                values: root.otherNotes
                                            }

                                            delegate: NoteCard {
                                                id: otherDelegate

                                                required property int index
                                                required property var modelData

                                                width: root.viewMode === "grid" ? Math.floor((noteFlickable.width - Theming.spacing) / 2) : noteFlickable.width
                                                viewMode: root.viewMode
                                                note: modelData
                                                onOpenRequested: id => root.editingId = id
                                                onPinRequested: id => MatusNotesService.togglePin(id)
                                                onCopyRequested: id => {}
                                                onRemoveRequested: id => MatusNotesService.removeNote(id)
                                                onMoveRequested: (id, offset) => MatusNotesService.moveNote(id, offset)

                                                RevealAnim {
                                                    target: otherDelegate
                                                    trigger: root.isOpen
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            ScrollBar.vertical: MatusScrollBar {
                                flickable: noteFlickable
                            }
                        }
                    }

                    // Empty state
                    ViewStage {
                        anchors.fill: parent
                        active: root.currentNote === null && MatusNotesService.notes.length === 0

                        Column {
                            anchors.centerIn: parent
                            spacing: Theming.spacingMd

                            MatusIcon {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "sticky_note_2"
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                font.pixelSize: Theming.iconSizeXXl
                            }

                            MatusText {
                                anchors.horizontalCenter: parent.horizontalCenter
                                text: "No notes yet"
                                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                                size: Theming.fontSizeNormal
                            }
                        }
                    }
                }
            }
        }

        // Checklist card
        TodoList {
            visible: !root.editing
            Layout.preferredWidth: root.todoWidth
            Layout.fillHeight: true
            isOpen: root.isOpen
        }
    }

    // Unsaved-edit discard prompt
    MatusConfirmPopup {
        id: discardPopup

        bar: root.bar
        confirmColor: Theming.error
        confirmTextColor: Theming.errorOn
        cancelLabel: "Keep editing"
        onConfirmed: {
            if (root.noteIsNew)
                MatusNotesService.removeNote(root.editingId);
            root.editingId = "";
        }
    }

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
