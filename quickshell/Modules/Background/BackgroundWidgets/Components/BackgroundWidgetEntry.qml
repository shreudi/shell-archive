import QtQuick
import qs.Core

// Adapter binding one backgroundWidgets config node to its wrapper: position/scale/mode persistence and defaults live here
BackgroundWidgetWrapper {
    id: entryRoot

    // Config node driving this widget (x/y/scale, optional sizeMode) — array entries use posXKey/posYKey
    required property var cfg
    property string logTag: ""
    property real defaultX: 100
    property real defaultY: 100
    property string posXKey: "x"
    property string posYKey: "y"
    property string modeKey: "sizeMode"
    property string defaultMode: ""

    widgetScale: entryRoot.cfg && entryRoot.cfg.scale > 0 ? entryRoot.cfg.scale : 1.0
    initialX: entryRoot.cfg && entryRoot.cfg[posXKey] >= 0 ? entryRoot.cfg[posXKey] : entryRoot.defaultX
    initialY: entryRoot.cfg && entryRoot.cfg[posYKey] >= 0 ? entryRoot.cfg[posYKey] : entryRoot.defaultY
    currentMode: entryRoot.defaultMode !== "" ? (entryRoot.cfg[entryRoot.modeKey] || entryRoot.defaultMode) : ""

    onPositionCommitted: (newX, newY) => {
        if (MatusWidgetRegistry.itemId(entryRoot.registryId) !== "")
            return
        entryRoot.cfg[entryRoot.posXKey] = newX
        entryRoot.cfg[entryRoot.posYKey] = newY
        if (MatusEditMode.active && entryRoot.registryId !== "")
            MatusEditMode.patchWidget(entryRoot.registryId, {
                [entryRoot.posXKey]: newX,
                [entryRoot.posYKey]: newY
            }, {
                [entryRoot.posXKey]: entryRoot.dragStartX,
                [entryRoot.posYKey]: entryRoot.dragStartY
            })
        MatusLogger.log("BgW", entryRoot.logTag + " position committed: " + newX + ", " + newY)
    }

    // Non-resizable widgets (lyrics) never persist scale — matches their previous no-handler behaviour
    onScaleCommitted: newScale => {
        if (!entryRoot.resizable || MatusWidgetRegistry.itemId(entryRoot.registryId) !== "")
            return
        entryRoot.cfg.scale = newScale
        if (MatusEditMode.active && entryRoot.registryId !== "")
            MatusEditMode.patchWidget(entryRoot.registryId, {
                scale: newScale
            }, {
                scale: entryRoot.resizeStartScale
            })
        MatusLogger.log("BgW", entryRoot.logTag + " scale committed: " + newScale)
    }

    onModeChanged: newMode => {
        entryRoot.cfg[entryRoot.modeKey] = newMode
        MatusLogger.log("BgW", entryRoot.logTag + " mode changed: " + newMode)
    }

    // Edit-mode catalog drawer drop
    onRemoveRequested: {
        if (entryRoot.registryId !== "")
            MatusEditMode.removeWidget(entryRoot.registryId)
    }
}
