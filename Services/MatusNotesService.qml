pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import qs.Core

// Persistent user notes ({ id, title, body, color, updatedAt }). This service is the
// sole writer of the backing file (no watchChanges — hot-reload parse-wipe
// gotcha); updateNote() mutates entries in place and the save timer coalesces
// keystroke bursts into a single disk write.
Item {
    id: root

    // --- Public API ---
    property var notes: []
    // Keep-style pastel tints (first entry = theme default). Fixed hexes so
    // colored cards read the same across wallpaper recolors — card text
    // stays theme-colored by design
    readonly property var notePalette: ["", "#ef9a9a", "#ffe082", "#a5d6a7", "#90caf9", "#ce93d8"]

    // --- Local State ---
    property int idCounter: 0
    // False until a clean load (or first-create) — blocks saves so a corrupt
    // file is never overwritten with empty defaults
    property bool canSave: false

    // --- Functions ---
    // Creates an empty note at the top of the list, persists it and returns
    // its id so the caller can jump straight into the editor.
    function addNote() {
        const note = {
            id: makeId(),
            title: "",
            body: "",
            color: "",
            updatedAt: new Date().toISOString()
        };
        root.notes = [note].concat(root.notes);
        save();
        return note.id;
    }

    function updateNote(id, title, body, color) {
        const note = root.notes.find(n => n.id === id);
        if (!note)
            return;
        note.title = title;
        note.body = body;
        if (color !== undefined)
            note.color = color;
        note.updatedAt = new Date().toISOString();
        // Slice — reassignment is what re-triggers bindings (card previews)
        root.notes = root.notes.slice();
        save();
    }

    function moveNote(id, offset) {
        const idx = root.notes.findIndex(n => n.id === id);
        const to = idx + offset;
        if (idx === -1 || to < 0 || to >= root.notes.length)
            return;
        const arr = root.notes.slice();
        arr.splice(to, 0, arr.splice(idx, 1)[0]);
        root.notes = arr;
        save();
    }

    function removeNote(id) {
        root.notes = root.notes.filter(n => n.id !== id);
        save();
    }

    function makeId() {
        root.idCounter++;
        return Date.now().toString(36) + "_" + root.idCounter.toString(36);
    }

    function save() {
        saveTimer.restart();
    }

    // Coalesces bursts of edits — a typing session = one disk write
    Timer {
        id: saveTimer

        interval: 300
        onTriggered: {
            if (!root.canSave) {
                MatusLogger.warn("Notes", "Skipping save — notes file failed to load");
                return;
            }
            notesAdapter.notes = root.notes;
            notesFileView.writeAdapter();
        }
    }

    FileView {
        id: notesFileView

        path: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation) + "/matushell/notes.json"
        // Merge defaults under every entry — notes written before the color
        // field existed load as undefined and would poison tint bindings
        onLoaded: {
            root.canSave = true;
            root.notes = (notesAdapter.notes || []).map(n => Object.assign({
                    title: "",
                    body: "",
                    color: ""
                }, n));
        }
        onLoadFailed: function (error) {
            if (error === FileViewError.FileNotFound) {
                notesFileView.writeAdapter();
                root.canSave = true;
            } else {
                // Corrupt file — keep it on disk for manual recovery instead
                // of letting the next save wipe it
                MatusLogger.error("Notes", "Failed to load notes file: " + error);
            }
        }

        JsonAdapter {
            id: notesAdapter

            property var notes: []
        }
    }
}
