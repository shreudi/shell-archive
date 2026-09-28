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

// Combined notes + checklist dashboard view: sticky-note card flow on the
// left, to-do checklist card on the right. Publishes a fixed footprint (the
// popout resizes around view footprints); both columns scroll internally.
// A non-empty editingId swaps the note flow for the inline note editor,
// which claims the full view width (the checklist hides while editing).
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property var bar: null

    // --- Local State ---
    property string editingId: ""
    readonly property bool editing: root.editingId !== ""
    // True from New-note until the first save — discard then removes the
    // note instead of leaving empty stubs behind
    property bool noteIsNew: false

    // --- Layout & Geometry ---
    readonly property int viewHeight: Math.round(460 * Theming.paddingMultiplier)
    readonly property int notesWidth: Math.round(520 * Theming.paddingMultiplier)
    readonly property int todoWidth: Math.round(360 * Theming.paddingMultiplier)
    // Two note cards per flow row
    readonly property int noteCardWidth: Math.round((notesWidth - Theming.spacingMd * 2 - Theming.spacing) / 2)

    // Currently open note — same object reference while typing (mutations are
    // in-place), so the editor's text fields are never reset mid-edit
    readonly property var currentNote: root.editingId === "" ? null : (MatusNotesService.notes.find(n => n.id === root.editingId) ?? null)

    implicitWidth: notesWidth + Theming.spacingMd + todoWidth
    implicitHeight: viewHeight

    RowLayout {
        anchors.fill: parent
        spacing: Theming.spacingMd

        // Notes card: header + new-note action, flow of note cards or inline
        // editor. While editing it stretches over the checklist's half so the
        // editor gets the full view width.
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
                            color: Theming.primary
                            font.pixelSize: Theming.iconSizeMd
                        }
                    }

                    MatusText {
                        text: "Notes"
                        size: Theming.fontSizeLarge
                        weight: MatusText.Weight.Medium
                    }

                    Item {
                        Layout.fillWidth: true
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

                // View body — exactly one of editor / card flow / empty is
                // active; stages crossfade in place so the footprint never jumps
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
                                    // Untouched new note — nothing to keep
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

                    // Note card flow
                    ViewStage {
                        anchors.fill: parent
                        active: root.currentNote === null && MatusNotesService.notes.length > 0

                        Flickable {
                            id: noteFlickable

                            anchors.fill: parent
                            clip: true
                            layer.enabled: !cardWidthAnim.running
                            layer.effect: MatusFadeEffect {
                                view: noteFlickable
                            }
                            contentWidth: width
                            contentHeight: noteFlow.implicitHeight

                            // Focus catcher — clicks on empty card space drop input focus
                            // (Flickable grab blocks ancestor handlers, see components.md §4.2)
                            MouseArea {
                                anchors.fill: parent
                                onClicked: noteFlickable.forceActiveFocus()
                            }

                            Flow {
                                id: noteFlow

                                width: noteFlickable.width
                                spacing: Theming.spacing

                                // Reordered cards glide to their new slot; both
                                // axes animate — a Flow move can change row too
                                move: Transition {
                                    NumberAnimation {
                                        property: "x"
                                        duration: MatusMotion.durationMedium2
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: MatusMotion.curveStandard
                                    }

                                    NumberAnimation {
                                        property: "y"
                                        duration: MatusMotion.durationMedium2
                                        easing.type: Easing.BezierSpline
                                        easing.bezierCurve: MatusMotion.curveStandard
                                    }
                                }

                                Repeater {
                                    // ScriptModel diffs the array reassignment so
                                    // moves keep delegates alive for the transitions
                                    model: ScriptModel {
                                        objectProp: "id"
                                        values: MatusNotesService.notes
                                    }

                                    delegate: NoteCard {
                                        id: noteDelegate

                                        required property int index
                                        required property var modelData

                                        width: root.noteCardWidth
                                        note: modelData
                                        onOpenRequested: id => root.editingId = id
                                        onPinRequested: id => MatusNotesService.togglePin(id)
                                        onRemoveRequested: id => MatusNotesService.removeNote(id)
                                        onMoveRequested: (id, offset) => MatusNotesService.moveNote(id, offset)

                                        RevealAnim {
                                            target: noteDelegate
                                            trigger: root.isOpen
                                            delayBase: 140 + noteDelegate.index * 45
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

        // Checklist card — hidden while the editor owns the full width
        TodoList {
            visible: !root.editing
            Layout.preferredWidth: root.todoWidth
            Layout.fillHeight: true
            isOpen: root.isOpen
        }
    }

    // Unsaved-edit discard prompt (its own centered modal window)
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

    // Crossfade stage for the mutually exclusive view bodies: fades and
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
