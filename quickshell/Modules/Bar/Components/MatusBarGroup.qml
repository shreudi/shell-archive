import QtQuick
import qs.Core
import qs.Modules.Bar

// Group container wrapping every bar widget slot. Owns the slot's group chrome,
// derived from its groupStyle (master bar.groupStyle by default; MatusBarSection
// pushes the per-section resolved style when bar.unifyGroupStyle is off) —
// widgets are content-only and never paint their own pill (the group is equally
// input-free, end4 BarGroup port):
//   "pills"   — every slot renders as its own full-radius floating pill
//   "segmented" — ChromeOS-style fusion: inner seam corners flatten toward the
//               neighbour, outer corners keep the full pill radius (height/2)
//   "none"    — zero chrome, zero backgrounds
Item {
    id: root

    // --- Public API ---
    property color groupColor: Theming.barGroupColor
    property color groupOnColor: root.groupStyle === "none" ? Theming.surfaceOn : Theming.resolveBarGroupOnColor(MatusConfig.bar.groupColor)
    // Grouping mode "pills" | "segmented" | "none". Defaults to the master
    // bar.groupStyle; MatusBarSection overrides with the per-section resolved
    // style when bar.unifyGroupStyle is off.
    property string groupStyle: MatusConfig.bar.groupStyle
    // Duck-typed by MatusBarSection off the loaded widget: true when the widget
    // paints its own chrome (icon-widget cookies) and should only receive the
    // group pill in the fused "segmented" mode.
    property bool selfChrome: false
    // True when the widget should never receive any group chrome (e.g. spacers/dots).
    property bool noChrome: false
    // Slot position within its row — drives the seam radius algorithm.
    property int positionIndex: 0
    property int positionCount: 1
    property int orientation: 0
    default property alias content: contentHost.data

    // --- Local State ---
    readonly property bool merged: groupStyle === "segmented"
    // Self-chrome widgets (standalone cookies) only take the group pill when fused.
    readonly property bool chromeActive: !root.noChrome && (root.selfChrome ? root.merged : root.groupStyle !== "none")

    // Seam algorithm: outer edges keep the full pill radius, inner
    // seams collapse to midRadius; unmerged modes are all-full.
    // Widgets mirror this across-half formula; BarGeometry is instance-only, not a singleton.
    readonly property real fullRadius: orientation === BarGeometry.Orientation.Vertical ? (width / 2) : (height / 2)
    readonly property real midRadius: Theming.radiusSm
    readonly property real startRadius: !merged || positionCount <= 1 || positionIndex === 0 ? fullRadius : midRadius
    readonly property real endRadius: !merged || positionCount <= 1 || positionIndex === positionCount - 1 ? fullRadius : midRadius

    // Duck-typed chrome contract shared by MatusBarSection and IslandIdle.
    function bindWidget(item, logTag, widgetName) {
        if (!item) {
            root.selfChrome = false
            root.noChrome = false
            return
        }
        if ("selfChrome" in item)
            root.selfChrome = Qt.binding(() => item.selfChrome)
        else
            root.selfChrome = false
        if ("noChrome" in item)
            root.noChrome = Qt.binding(() => item.noChrome)
        else
            root.noChrome = false
        if ("groupColor" in item)
            item.groupColor = Qt.binding(() => root.groupColor)
        if ("groupOnColor" in item)
            item.groupOnColor = Qt.binding(() => root.groupOnColor)
        if ("groupStyle" in item)
            item.groupStyle = Qt.binding(() => root.groupStyle)
        if ("orientation" in item)
            item.orientation = Qt.binding(() => root.orientation)
        // Seam-aware slot corners so the widget's press ripple clips to the chrome shape.
        if (("slotStartRadius" in item) && ("slotEndRadius" in item)) {
            item.slotStartRadius = Qt.binding(() => root.startRadius)
            item.slotEndRadius = Qt.binding(() => root.endRadius)
        } else if (("slotStartRadius" in item) !== ("slotEndRadius" in item)) {
            MatusLogger.warn(logTag || "Bar", (widgetName || "Widget") + " declares only one of slotStartRadius/slotEndRadius")
        }
    }

    implicitWidth: contentHost.childrenRect.width
    implicitHeight: contentHost.childrenRect.height
    width: implicitWidth
    height: implicitHeight

    MatusBarChrome {
        anchors.fill: parent
        visible: root.chromeActive
        bgColor: root.groupColor
        hovered: slotHover.hovered
        rippleEnabled: false
        topLeftRadius: root.startRadius
        bottomLeftRadius: root.orientation === BarGeometry.Orientation.Vertical ? root.endRadius : root.startRadius
        topRightRadius: root.orientation === BarGeometry.Orientation.Vertical ? root.startRadius : root.endRadius
        bottomRightRadius: root.endRadius
    }

    // Slot hover tint — lives on the low-z chrome, so it never shadows the
    // widget's own MouseAreas (gotchas §10); press feedback stays with widgets.
    HoverHandler {
        id: slotHover
    }

    // Widget content host — children land here via the content alias
    Item {
        id: contentHost

        anchors.fill: parent
    }
}
