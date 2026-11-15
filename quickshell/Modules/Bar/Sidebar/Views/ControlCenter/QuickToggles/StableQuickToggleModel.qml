import QtQuick
import qs.Core

// Keyed adapter between immutable JS records and QML delegates. ScriptModel
// updates equal-key JS clones with dataChanged and removes only the trailing
// row, which is unsafe for delegate reuse. This model emits exact insert,
// remove and move operations and never changes the type attached to an id.
// Ported from ii-p3drovfx's StableQuickToggleModel.
ListModel {
    id: root

    // A ListModel fixes each role's type on first use, and a nested JS object is inferred
    // as a nested list — so the `modelData` role became a List, and every later
    // setProperty() of the payload was refused with "Can't assign to existing role
    // 'modelData' of different type [List -> VariantMap]" and silently dropped. That is
    // not just log noise: it meant a payload change (a tile moved to new layoutX/layoutY)
    // never reached the delegate. Dynamic roles hold arbitrary JS values without inferring
    // a type, which is exactly what a keyed adapter over immutable records needs.

    // --- Public API ---
    property var sourceValues: []

    property bool syncing: false

    // --- Functions ---
    function toArray(values) {
        if (!values)
            return []
        if (Array.isArray(values))
            return values
        var result = []
        for (var index = 0; index < values.length; index++)
            result.push(values[index])
        return result
    }

    function normalizedRecord(value) {
        if (!value || typeof value.id !== "string" || value.id.length === 0 || typeof value.type !== "string" || value.type.length === 0)
            return null

        var rawW = Number(value.sizeW)
        var sizeW = isFinite(rawW) ? Math.max(0, Math.floor(rawW)) : 1
        var rawH = Number(value.sizeH)
        var sizeH = isFinite(rawH) ? Math.max(1, Math.floor(rawH)) : 1
        // Payload roles live flat on the row. A role named `modelData` collides
        // with the delegate model's reserved implicit `modelData` property, which
        // aborts required-property initialization and kills delegate creation.
        // Delegates read the row through the `model` accessor instead.
        var record = {
            "itemId": value.id,
            "toggleType": value.type,
            "id": value.id,
            "type": value.type,
            "sizeW": sizeW,
            "sizeH": sizeH
        }
        if (value.pixelWidth !== undefined)
            record.pixelWidth = Number(value.pixelWidth)
        if (value.layoutX !== undefined && value.layoutY !== undefined) {
            record.layoutX = Number(value.layoutX)
            record.layoutY = Number(value.layoutY)
        }
        return record
    }

    function indexOfId(itemId) {
        for (var index = 0; index < root.count; index++) {
            if (root.get(index).itemId === itemId)
                return index
        }
        return -1
    }

    function sameOptionalNumber(left, right) {
        if (left === undefined || right === undefined)
            return left === undefined && right === undefined
        return Number(left) === Number(right)
    }

    // Records are flat (see normalizedRecord), so updates land one setProperty
    // per changed role — there is no nested payload role to reassign.
    function syncRow(index, wanted) {
        var current = root.get(index)
        var roles = ["id", "type", "sizeW", "sizeH", "pixelWidth", "layoutX", "layoutY"]
        for (var i = 0; i < roles.length; i++) {
            var role = roles[i]
            var a = current[role]
            var b = wanted[role]
            if (role === "id" || role === "type") {
                if (a !== b)
                    root.setProperty(index, role, b)
                continue
            }
            if (!root.sameOptionalNumber(a, b))
                root.setProperty(index, role, b)
        }
    }

    function sync() {
        if (root.syncing)
            return
        root.syncing = true

        var desired = []
        var desiredIds = Object.create(null)
        var source = root.toArray(root.sourceValues)
        for (var sourceIndex = 0; sourceIndex < source.length; sourceIndex++) {
            var record = root.normalizedRecord(source[sourceIndex])
            if (!record) {
                MatusLogger.warn("QSG", "Ignoring invalid toggle record at index " + sourceIndex)
                continue
            }
            if (desiredIds[record.itemId]) {
                MatusLogger.warn("QSG", "Ignoring duplicate toggle id: " + record.itemId)
                continue
            }
            desiredIds[record.itemId] = true
            desired.push(record)
        }

        // Remove by stable id, never by the new list length.
        for (var oldIndex = root.count - 1; oldIndex >= 0; oldIndex--) {
            if (!desiredIds[root.get(oldIndex).itemId])
                root.remove(oldIndex, 1)
        }

        for (var desiredIndex = 0; desiredIndex < desired.length; desiredIndex++) {
            var wanted = desired[desiredIndex]
            var existingIndex = root.indexOfId(wanted.itemId)
            if (existingIndex < 0) {
                root.insert(desiredIndex, wanted)
                continue
            }

            // An id is permanently bound to one functional component. If
            // malformed input violates that contract, rebuild only this row.
            if (root.get(existingIndex).toggleType !== wanted.toggleType) {
                root.remove(existingIndex, 1)
                root.insert(desiredIndex, wanted)
                continue
            }

            if (existingIndex !== desiredIndex)
                root.move(existingIndex, desiredIndex, 1)
            root.syncRow(desiredIndex, wanted)
        }

        root.syncing = false
    }

    // --- Bindings ---
    dynamicRoles: true

    onSourceValuesChanged: root.sync()
    Component.onCompleted: root.sync()
}
