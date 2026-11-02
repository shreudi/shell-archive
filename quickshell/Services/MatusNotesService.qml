pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import qs.Core

// Persistent user notes ({ id, title, body, color, pinned, updatedAt }). This service is the
// sole writer of the backing file (no watchChanges — hot-reload parse-wipe
// gotcha); updateNote() mutates entries in place and the save timer coalesces
// keystroke bursts into a single disk write.
Item {
    id: root

    // --- Public API ---
    property var notes: []
    property string viewMode: "grid"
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
    function setViewMode(mode) {
        if (mode === "grid" || mode === "list") {
            root.viewMode = mode;
            save();
        }
    }

    function toggleViewMode() {
        root.setViewMode(root.viewMode === "grid" ? "list" : "grid");
    }

    // Creates an empty note at the top of the unpinned group, persists it and
    // returns its id so the caller can jump straight into the editor.
    function addNote() {
        const note = {
            id: makeId(),
            title: "",
            body: "",
            color: "",
            pinned: false,
            updatedAt: new Date().toISOString()
        };
        const firstFree = root.notes.findIndex(n => n.pinned !== true);
        const at = firstFree === -1 ? root.notes.length : firstFree;
        const arr = root.notes.slice();
        arr.splice(at, 0, note);
        root.notes = arr;
        save();
        return note.id;
    }

    function updateNote(id, title, body, color, pinned) {
        root.notes = root.notes.map(n => {
            if (n.id !== id)
                return n;
            return {
                id: n.id,
                title: title !== undefined ? title : n.title,
                body: body !== undefined ? body : n.body,
                color: color !== undefined ? color : n.color,
                pinned: pinned !== undefined ? (pinned === true) : (n.pinned === true),
                updatedAt: new Date().toISOString()
            };
        });
        if (pinned !== undefined)
            root.notes = root.notes.slice().sort((a, b) => (b.pinned === true) - (a.pinned === true));
        save();
    }

    function moveNote(id, offset) {
        const idx = root.notes.findIndex(n => n.id === id);
        const to = idx + offset;
        if (idx === -1 || to < 0 || to >= root.notes.length)
            return;
        // Pin groups are hard boundaries — a move may reorder within its own
        // group but never cross it (togglePin owns the pinned-float layout)
        const pinnedCount = root.notes.filter(n => n.pinned === true).length;
        const lo = root.notes[idx].pinned === true ? 0 : pinnedCount;
        const hi = root.notes[idx].pinned === true ? pinnedCount - 1 : root.notes.length - 1;
        const at = Math.min(Math.max(to, lo), hi);
        if (at === idx)
            return;
        const arr = root.notes.slice();
        arr.splice(at, 0, arr.splice(idx, 1)[0]);
        root.notes = arr;
        save();
    }

    function removeNote(id) {
        root.notes = root.notes.filter(n => n.id !== id);
        save();
    }

    // Flips the pin and floats pinned notes above unpinned ones (stable sort —
    // relative order inside each group is kept).
    // Two reassignments, deliberately: quickshell's ScriptModel diff drops
    // value updates that land together with a row move (it moves the stale
    // object and never emits dataChanged — scriptmodel.cpp updateValuesUnique).
    // Flip first (aligned index → dataChanged), then reorder refs (pure move).
    function togglePin(id) {
        root.notes = root.notes.map(n => n.id === id ? Object.assign({}, n, {
                pinned: !n.pinned
            }) : n);
        root.notes = root.notes.slice().sort((a, b) => (b.pinned === true) - (a.pinned === true));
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
            notesAdapter.viewMode = root.viewMode;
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
            if (notesAdapter.viewMode)
                root.viewMode = notesAdapter.viewMode;
            root.notes = (notesAdapter.notes || []).map(n => Object.assign({
                    title: "",
                    body: "",
                    color: "",
                    pinned: false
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
            property string viewMode: "grid"
        }
    }
}
