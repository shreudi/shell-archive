pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Window
import qs.Core
import qs.Components.Visual

// Scale-to-fit holder for one live widget preview (Nebula WidgetStudio tile pattern):
// builds the bare widget via the catalog only while active, caps upscale at 1.0 in
// fit mode, never forwards input to the preview tree.
Item {
    id: root

    property var catalog: null
    // Registry entry to preview (widget mode)
    property var entry: null
    // Material shape value to preview as a silhouette (shape mode, wins over entry)
    property string shapeName: ""
    property bool previewActive: false

    property var _item: null
    property var _incubator: null
    property int _gen: 0
    property bool _incubating: false

    readonly property real _pw: root._item ? (root._item.implicitWidth > 0 ? root._item.implicitWidth : root._item.width) : 0
    readonly property real _ph: root._item ? (root._item.implicitHeight > 0 ? root._item.implicitHeight : root._item.height) : 0
    readonly property real _scale: {
        if (root._pw <= 0 || root._ph <= 0 || root.width <= 0 || root.height <= 0)
            return 1.0
        return Math.min(1.0, root.width / root._pw, root.height / root._ph)
    }

    function _rebuild() {
        root._gen++
        root._incubating = false
        if (root._incubator) {
            root._incubator.onStatusChanged = null
            root._incubator = null
        }
        if (root._item) {
            root._item.destroy()
            root._item = null
        }
        if (!root.previewActive || !root.catalog)
            return
        var win = root.Window.window
        if (win && !win.visible)
            return
        var gen = root._gen
        var inc = null
        if (root.shapeName !== "")
            inc = root.catalog.incubateShapePreview(root.shapeName, scaler)
        else if (root.entry)
            inc = root.catalog.incubatePreview(root.entry, scaler)
        if (!inc)
            return
        if (inc.status === Component.Ready) {
            var readyItem = inc.object
            if (readyItem) {
                readyItem.x = 0
                readyItem.y = 0
                root._item = readyItem
            }
            return
        }
        root._incubating = true
        root._incubator = inc
        inc.onStatusChanged = status => {
            if (!root) {
                if (status === Component.Ready && inc.object)
                    inc.object.destroy()
                return
            }
            if (status === Component.Ready) {
                var obj = inc.object
                if (gen !== root._gen) {
                    if (obj)
                        obj.destroy()
                    return
                }
                root._incubating = false
                root._incubator = null
                if (obj) {
                    obj.x = 0
                    obj.y = 0
                    root._item = obj
                }
            } else if (status === Component.Error) {
                if (gen === root._gen) {
                    root._incubating = false
                    root._incubator = null
                }
            }
        }
    }

    Component.onDestruction: {
        root._gen++
        if (root._incubator) {
            root._incubator.onStatusChanged = null
            root._incubator = null
        }
    }

    onCatalogChanged: root._rebuild()
    onEntryChanged: root._rebuild()
    onShapeNameChanged: root._rebuild()
    onPreviewActiveChanged: root._rebuild()

    enabled: false

    Connections {
        function onVisibleChanged() {
            root._rebuild()
        }

        target: root.Window.window
    }

    Item {
        id: scaler

        width: root._pw
        height: root._ph
        scale: root._scale
        x: (root.width - width) / 2
        y: (root.height - height) / 2
    }

    // Icon fallback for entries without a tile preview
    MatusIcon {
        anchors.centerIn: parent
        visible: root.previewActive && !root._incubating && root._item === null && root.entry !== null && root.shapeName === "" && (root.Window.window ? root.Window.window.visible : true)
        text: root.entry && root.entry.icon ? root.entry.icon : "widgets"
        font.pixelSize: Theming.iconSizeLg
        color: Theming.surfaceVariantOn
    }
}
