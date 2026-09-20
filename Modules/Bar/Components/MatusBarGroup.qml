import QtQuick
import qs.Core

// Group container wrapping every bar widget slot — end4 BarGroup port. Owns
// the slot's group chrome: full-radius pill in the default "pills" mode,
// seam-merged radii in "grouped", boxed segments + 1px border in "segmented",
// nothing in "none". Widgets keep their own input; the group never handles
// events (end4's BarGroup is equally input-free).
Item {
    id: root

    // --- Public API ---
    // Styling intent: "auto" follows MatusConfig.bar.groupStyle, "pill" always
    // paints (widgets that hand their chrome over), "none" never paints
    // (widgets with bespoke chrome). Fed from the widget file's root
    // `widgetStyle` property by the hosting section.
    property string widgetStyle: "auto"
    // Slot position within its row — drives the seam radius algorithm.
    property int positionIndex: 0
    property int positionCount: 1
    // The widget lands here via the content alias.
    default property alias content: contentHost.data

    // --- Local State ---
    readonly property string groupStyle: MatusConfig.bar.groupStyle
    readonly property bool merged: groupStyle === "grouped" || groupStyle === "segmented"
    readonly property bool isSegmented: groupStyle === "segmented"
    readonly property bool chromeActive: root.widgetStyle === "pill" ? true : root.widgetStyle === "none" ? false : root.merged

    // end4 seam algorithm: outer edges keep the full pill radius, inner seams
    // collapse to midRadius (0 when segmented); unmerged modes are all-full.
    readonly property real fullRadius: height / 2
    readonly property real midRadius: isSegmented ? 0 : Math.round(Theming.radiusSm * Theming.radiusMultiplier)
    readonly property real startRadius: !merged || positionCount <= 1 || positionIndex === 0 ? fullRadius : midRadius
    readonly property real endRadius: !merged || positionCount <= 1 || positionIndex === positionCount - 1 ? fullRadius : midRadius

    implicitWidth: contentHost.childrenRect.width
    implicitHeight: contentHost.childrenRect.height
    width: implicitWidth
    height: implicitHeight

    MatusBarChrome {
        anchors.fill: parent
        visible: root.chromeActive
        rippleEnabled: false
        topLeftRadius: root.startRadius
        bottomLeftRadius: root.startRadius
        topRightRadius: root.endRadius
        bottomRightRadius: root.endRadius
        borderColor: Theming.outlineVariant
        borderWidth: root.isSegmented ? 1 : 0
    }

    // Widget content host — children land here via the content alias
    Item {
        id: contentHost

        anchors.fill: parent
    }
}
