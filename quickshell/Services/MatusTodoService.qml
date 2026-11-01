pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import QtCore
import Quickshell
import Quickshell.Io
import qs.Core

// Persistent checklist tasks ({ id, text, done, due, createdAt, shapeIndex }) and trashed tasks.
// Sole writer of the backing file (no watchChanges); mutations rebuild the array and the save timer
// coalesces rapid interactions into a single disk write.
Item {
    id: root

    // --- Public API ---
    property var tasks: []
    property var trash: []
    readonly property int doneCount: tasks.filter(t => t.done).length
    readonly property int activeCount: tasks.filter(t => !t.done).length
    readonly property int trashCount: doneCount + trash.length

    // --- Local State ---
    property int idCounter: 0
    // False until a clean load (or first-create) — blocks saves so a corrupt
    // file is never overwritten with empty defaults
    property bool canSave: false

    // --- Functions ---
    // New tasks land on top so the freshest item is always visible first.
    function addTask(text, due) {
        const trimmed = (text || "").trim();
        if (trimmed === "")
            return;
        const str = trimmed + Date.now();
        let hash = 0;
        for (let i = 0; i < str.length; i++) {
            hash = ((hash << 5) - hash) + str.charCodeAt(i);
            hash |= 0;
        }
        root.tasks = [
            {
                id: makeId(),
                text: trimmed,
                done: false,
                due: due || "",
                createdAt: Date.now(),
                shapeIndex: Math.abs(hash)
            }
        ].concat(root.tasks);
        save();
    }

    function toggleTask(id) {
        const inTrash = root.trash.find(t => t.id === id);
        if (inTrash) {
            root.restoreTask(id);
            return;
        }
        root.tasks = root.tasks.map(t => t.id === id ? {
                id: t.id,
                text: t.text,
                done: !t.done,
                due: t.due || "",
                createdAt: t.createdAt || Date.now(),
                shapeIndex: t.shapeIndex !== undefined ? t.shapeIndex : 0
            } : t);
        save();
    }

    function editTask(id, text, due) {
        const trimmed = (text || "").trim();
        if (trimmed === "")
            return;
        root.tasks = root.tasks.map(t => t.id === id ? {
                id: t.id,
                text: trimmed,
                done: t.done,
                due: due !== undefined ? due : (t.due || ""),
                createdAt: t.createdAt || Date.now(),
                shapeIndex: t.shapeIndex !== undefined ? t.shapeIndex : 0
            } : t);
        save();
    }

    function removeTask(id) {
        const target = root.tasks.find(t => t.id === id);
        if (target) {
            const trashed = Object.assign({}, target, {
                deletedAt: Date.now()
            });
            root.trash = [trashed].concat(root.trash);
            root.tasks = root.tasks.filter(t => t.id !== id);
            save();
            return;
        }
        root.trash = root.trash.filter(t => t.id !== id);
        save();
    }

    function restoreTask(id) {
        const inTrash = root.trash.find(t => t.id === id);
        if (inTrash) {
            const restored = Object.assign({}, inTrash, {
                done: false
            });
            delete restored.deletedAt;
            root.trash = root.trash.filter(t => t.id !== id);
            root.tasks = [restored].concat(root.tasks);
            save();
            return;
        }
        const inTasks = root.tasks.find(t => t.id === id);
        if (inTasks) {
            root.tasks = root.tasks.map(t => t.id === id ? Object.assign({}, t, {
                    done: false
                }) : t);
            save();
        }
    }

    function permanentlyDeleteTask(id) {
        root.trash = root.trash.filter(t => t.id !== id);
        root.tasks = root.tasks.filter(t => t.id !== id);
        save();
    }

    function moveTask(id, offset) {
        const idx = root.tasks.findIndex(t => t.id === id);
        const to = idx + offset;
        if (idx === -1 || to < 0 || to >= root.tasks.length)
            return;
        const arr = root.tasks.slice();
        arr.splice(to, 0, arr.splice(idx, 1)[0]);
        root.tasks = arr;
        save();
    }

    function clearDone() {
        const completed = root.tasks.filter(t => t.done);
        if (completed.length === 0)
            return;
        const trashed = completed.map(t => Object.assign({}, t, {
                deletedAt: Date.now()
            }));
        root.trash = trashed.concat(root.trash);
        root.tasks = root.tasks.filter(t => !t.done);
        save();
    }

    function emptyAllTrash() {
        root.trash = [];
        root.tasks = root.tasks.filter(t => !t.done);
        save();
    }

    function makeId() {
        root.idCounter++;
        return Date.now().toString(36) + "_" + root.idCounter.toString(36);
    }

    function save() {
        saveTimer.restart();
    }

    // Coalesces rapid toggles — a burst of checks = one disk write
    Timer {
        id: saveTimer

        interval: 300
        onTriggered: {
            if (!root.canSave) {
                MatusLogger.warn("Todo", "Skipping save — todo file failed to load");
                return;
            }
            todoAdapter.tasks = root.tasks;
            todoAdapter.trash = root.trash;
            todoFileView.writeAdapter();
        }
    }

    FileView {
        id: todoFileView

        path: StandardPaths.writableLocation(StandardPaths.GenericCacheLocation) + "/matushell/todo.json"
        onLoaded: {
            root.canSave = true;
            // Merge defaults under every entry — fields added later load as
            // undefined and would poison bindings
            root.tasks = (todoAdapter.tasks || []).map(t => Object.assign({
                    text: "",
                    done: false,
                    due: "",
                    createdAt: Date.now(),
                    shapeIndex: 0
                }, t));
            root.trash = (todoAdapter.trash || []).map(t => Object.assign({
                    text: "",
                    done: false,
                    due: "",
                    createdAt: Date.now(),
                    shapeIndex: 0,
                    deletedAt: Date.now()
                }, t));
        }
        onLoadFailed: function (error) {
            if (error === FileViewError.FileNotFound) {
                todoFileView.writeAdapter();
                root.canSave = true;
            } else {
                // Corrupt file — keep it on disk for manual recovery instead
                // of letting the next save wipe it
                MatusLogger.error("Todo", "Failed to load todo file: " + error);
            }
        }

        JsonAdapter {
            id: todoAdapter

            property var tasks: []
            property var trash: []
        }
    }
}
