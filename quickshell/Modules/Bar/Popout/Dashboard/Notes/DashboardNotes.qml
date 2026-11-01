pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Visual
import qs.Modules.Bar.Popout.Dashboard.Notes

// Combined notes + checklist dashboard view:
// - Left: Notes card with Grid (2-column) and List (1-column) modes, categorized Pinned and Other sections
// - Drag-to-reorder via grip handle (same interaction as TodoList): the dragged card follows the cursor
//   while slot neighbours glide out of the way (MatusAnim-shifted Translates), committed once on release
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

    // Active drag-to-reorder state (shared across delegates, mirrors TodoList)
    property string draggingNoteId: ""
    property int draggingFromIndex: -1
    property int draggingTargetIndex: -1
    property var draggingSection: null
    property var draggingDelegate: null
    property real lastDragSceneX: 0
    property real lastDragSceneY: 0

    readonly property string viewMode: MatusNotesService.viewMode || "grid"
    readonly property var pinnedNotes: MatusNotesService.notes.filter(n => n.pinned === true)
    readonly property var otherNotes: MatusNotesService.notes.filter(n => n.pinned !== true)

    // --- Layout & Geometry ---
    readonly property int viewHeight: Math.round(460 * Theming.paddingMultiplier)
    readonly property int notesWidth: Math.round(520 * Theming.paddingMultiplier)
    readonly property int todoWidth: Math.round(360 * Theming.paddingMultiplier)

    // Currently open note
    readonly property var currentNote: root.editingId === "" ? null : (MatusNotesService.notes.find(n => n.id === root.editingId) ?? null)

    function beginNoteDrag(section, index, id, sceneX, sceneY, grabX, grabY, delegateItem) {
        root.draggingSection = section;
        root.draggingNoteId = id;
        root.draggingFromIndex = index;
        root.draggingTargetIndex = index;
        root.draggingDelegate = delegateItem;
        delegateItem.grabX = grabX;
        delegateItem.grabY = grabY;
        root.updateNoteDrag(sceneX, sceneY);
    }

    // Glues the dragged card to the cursor and re-solves the drop slot
    function updateNoteDrag(sceneX, sceneY) {
        const del = root.draggingDelegate;
        const sec = root.draggingSection;
        if (!del || !sec)
            return;
        root.lastDragSceneX = sceneX;
        root.lastDragSceneY = sceneY;
        const p = sec.mapToFlow(sceneX, sceneY);
        del.dragX = p.x - del.grabX - del.x;
        del.dragY = p.y - del.grabY - del.y;
        root.draggingTargetIndex = sec.targetIndexAt(p.x - del.grabX, p.y - del.grabY);
    }

    function clearNoteDrag() {
        root.draggingNoteId = "";
        root.draggingFromIndex = -1;
        root.draggingTargetIndex = -1;
        root.draggingSection = null;
        root.draggingDelegate = null;
    }

    function endNoteDrag() {
        const del = root.draggingDelegate;
        const id = root.draggingNoteId;
        const offset = root.draggingTargetIndex - root.draggingFromIndex;
        root.clearNoteDrag();
        if (del) {
            del.dragX = 0;
            del.dragY = 0;
        }
        if (id !== "" && offset !== 0) {
            MatusNotesService.moveNote(id, offset);
            MatusLogger.log("Notes", "Reordered note by " + offset + " slot(s)");
        }
    }

    function cancelNoteDrag() {
        const del = root.draggingDelegate;
        root.clearNoteDrag();
        if (del) {
            del.dragX = 0;
            del.dragY = 0;
        }
    }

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
                            onCloseRequested: hasUnsaved => {
                                if (root.noteIsNew && root.currentNote?.title === "" && root.currentNote?.body === "")
                                    MatusNotesService.removeNote(root.editingId);
                                root.noteIsNew = false;
                                root.editingId = "";
                            }
                            onPinRequested: id => MatusNotesService.togglePin(id)
                            onRemoveRequested: {
                                MatusNotesService.removeNote(root.editingId);
                                root.noteIsNew = false;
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

                                NotesSection {
                                    sectionKey: "pinned"
                                    title: "PINNED"
                                    titleIcon: "push_pin"
                                    sectionNotes: root.pinnedNotes
                                }

                                NotesSection {
                                    sectionKey: "others"
                                    title: "OTHERS"
                                    titleIcon: "sticky_note_2"
                                    sectionNotes: root.otherNotes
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

    // Categorized note section: label header + card Flow with drag-to-reorder.
    // Cards keep uniform heights per view mode so slot positions are computable;
    // neighbours glide out of the way via animated slot-shift Translates while a
    // drag is active, and the reorder itself is committed once on release.
    component NotesSection: Column {
        id: section

        // --- Public API ---
        required property string sectionKey
        required property string title
        required property string titleIcon
        required property var sectionNotes

        // --- Layout & Geometry ---
        readonly property bool isList: root.viewMode === "list"
        readonly property real cardWidth: isList ? cardFlow.width : Math.floor((cardFlow.width - Theming.spacing) / 2)
        readonly property real cardHeight: Math.round((isList ? 72 : 132) * Theming.paddingMultiplier)
        readonly property real colStep: cardWidth + Theming.spacing
        readonly property real rowStep: cardHeight + Theming.spacing

        // Grid/list slot position of card at index i (row-major, 2 columns in grid)
        function slotPos(i) {
            if (section.isList)
                return Qt.point(0, i * section.rowStep);
            return Qt.point((i % 2) * section.colStep, Math.floor(i / 2) * section.rowStep);
        }

        // Map a scene point into flow coordinates (drag glue + slot solving)
        function mapToFlow(sceneX, sceneY) {
            return cardFlow.mapFromItem(null, sceneX, sceneY);
        }

        // Drop slot for a card whose desired top-left sits at (x, y) in flow coordinates
        function targetIndexAt(x, y) {
            const count = section.sectionNotes.length;
            let idx;
            if (section.isList) {
                idx = Math.round(y / section.rowStep);
            } else {
                const col = Math.max(0, Math.min(1, Math.round(x / section.colStep)));
                const row = Math.max(0, Math.round(y / section.rowStep));
                idx = row * 2 + col;
            }
            return Math.max(0, Math.min(count - 1, idx));
        }

        width: parent.width
        spacing: Theming.spacingSm
        visible: sectionNotes.length > 0

        RowLayout {
            spacing: Theming.spacingXs

            MatusIcon {
                text: section.titleIcon
                color: section.sectionKey === "pinned" ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                font.pixelSize: Theming.iconSizeSm
            }

            MatusText {
                text: section.title
                size: Theming.fontSizeSmallest
                weight: MatusText.Weight.DemiBold
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            }
        }

        Flow {
            id: cardFlow

            width: parent.width
            spacing: Theming.spacing

            Repeater {
                model: ScriptModel {
                    objectProp: "id"
                    values: section.sectionNotes
                }

                delegate: Item {
                    id: noteDelegate

                    required property int index
                    required property var modelData

                    readonly property bool isDragging: root.draggingNoteId !== "" && root.draggingSection === section && root.draggingNoteId === (modelData ? modelData.id : "")
                    // Slot-shift while another card drags across this one (animated; mirrors TodoList visualOffset)
                    property real shiftX: {
                        if (root.draggingSection !== section || noteDelegate.index === root.draggingFromIndex || root.draggingTargetIndex === -1)
                            return 0;
                        const from = root.draggingFromIndex;
                        const target = root.draggingTargetIndex;
                        let source = -1;
                        if (from < target && noteDelegate.index > from && noteDelegate.index <= target)
                            source = noteDelegate.index - 1;
                        else if (from > target && noteDelegate.index >= target && noteDelegate.index < from)
                            source = noteDelegate.index + 1;
                        if (source === -1)
                            return 0;
                        const dest = section.slotPos(noteDelegate.index);
                        const src = section.slotPos(source);
                        return src.x - dest.x;
                    }
                    property real shiftY: {
                        if (root.draggingSection !== section || noteDelegate.index === root.draggingFromIndex || root.draggingTargetIndex === -1)
                            return 0;
                        const from = root.draggingFromIndex;
                        const target = root.draggingTargetIndex;
                        let source = -1;
                        if (from < target && noteDelegate.index > from && noteDelegate.index <= target)
                            source = noteDelegate.index - 1;
                        else if (from > target && noteDelegate.index >= target && noteDelegate.index < from)
                            source = noteDelegate.index + 1;
                        if (source === -1)
                            return 0;
                        const dest = section.slotPos(noteDelegate.index);
                        const src = section.slotPos(source);
                        return src.y - dest.y;
                    }

                    // Cursor-follow offsets while this card is dragged (unanimated, TodoList parity)
                    property real dragX: 0
                    property real dragY: 0
                    property real grabX: 0
                    property real grabY: 0

                    width: section.cardWidth
                    height: section.cardHeight
                    z: isDragging ? 100 : 1

                    transform: Translate {
                        x: noteDelegate.isDragging ? noteDelegate.dragX : noteDelegate.shiftX
                        y: noteDelegate.isDragging ? noteDelegate.dragY : noteDelegate.shiftY
                    }

                    Behavior on shiftX {
                        MatusAnim {
                            type: MatusAnim.FastSpatial
                        }
                    }

                    Behavior on shiftY {
                        MatusAnim {
                            type: MatusAnim.FastSpatial
                        }
                    }

                    // Keep the dragged card glued to the cursor while the view scrolls
                    Connections {
                        function onContentYChanged() {
                            if (noteDelegate.isDragging)
                                root.updateNoteDrag(root.lastDragSceneX, root.lastDragSceneY);
                        }

                        target: noteDelegate.isDragging ? noteFlickable : null
                    }

                    NoteCard {
                        anchors.fill: parent
                        viewMode: root.viewMode
                        dragging: noteDelegate.isDragging
                        note: noteDelegate.modelData
                        onOpenRequested: id => {
                            root.noteIsNew = false;
                            root.editingId = id;
                        }
                        onPinRequested: id => MatusNotesService.togglePin(id)
                        onRemoveRequested: id => MatusNotesService.removeNote(id)
                        onGripPressed: (sceneX, sceneY, grabX, grabY) => root.beginNoteDrag(section, noteDelegate.index, noteDelegate.modelData.id, sceneX, sceneY, grabX, grabY, noteDelegate)
                        onGripMoved: (sceneX, sceneY) => root.updateNoteDrag(sceneX, sceneY)
                        onGripReleased: root.endNoteDrag()
                        onGripCanceled: root.cancelNoteDrag()

                        RevealAnim {
                            target: noteDelegate
                            trigger: root.isOpen
                        }
                    }
                }
            }
        }
    }
}
