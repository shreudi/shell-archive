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
    // Cover mode: scale to height and bleed off the right edge (home category cards)
    property bool bleed: false

    property var _item: null

    readonly property real _pw: root._item ? (root._item.implicitWidth > 0 ? root._item.implicitWidth : root._item.width) : 0
    readonly property real _ph: root._item ? (root._item.implicitHeight > 0 ? root._item.implicitHeight : root._item.height) : 0
    readonly property real _scale: {
        if (root._pw <= 0 || root._ph <= 0 || root.width <= 0 || root.height <= 0)
            return 1.0
        if (root.bleed)
            return Math.max(0.1, Math.min(1.55, root.height * 1.35 / root._ph))
        return Math.min(1.0, root.width / root._pw, root.height / root._ph)
    }

    function _rebuild() {
        if (root._item) {
            root._item.destroy()
            root._item = null
        }
        if (!root.previewActive || !root.catalog)
            return
        var win = root.Window.window
        if (win && !win.visible)
            return
        var item = null
        if (root.shapeName !== "")
            item = root.catalog.buildShapePreview(root.shapeName, scaler)
        else if (root.entry)
            item = root.catalog.buildPreview(root.entry, scaler)
        root._item = item
        if (item) {
            item.x = 0
            item.y = 0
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
        x: root.bleed ? root.width + Math.round(root.width * 0.06) - width * root._scale / 2 - width / 2 : (root.width - width) / 2
        y: root.bleed ? root.height * 0.78 - height / 2 : (root.height - height) / 2
    }

    // Icon fallback for entries without a tile preview (audio visualiser)
    MatusIcon {
        anchors.centerIn: parent
        visible: root.previewActive && root._item === null && root.entry !== null && root.shapeName === "" && (root.Window.window ? root.Window.window.visible : true)
        text: root.entry && root.entry.icon ? root.entry.icon : "widgets"
        font.pixelSize: Theming.iconSizeLg
        color: Theming.surfaceVariantOn
    }
}
