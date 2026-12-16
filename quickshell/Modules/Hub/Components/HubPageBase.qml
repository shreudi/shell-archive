pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Hub

// Layout skeleton for Hub chapter pages: optional subpage title, optional pinned header, and scrollable body.
ColumnLayout {
    id: root

    required property string title
    property bool isSubPage: false
    // Embedded hosts (edit-mode panel) already title the page; hide the
    // opening section header that would repeat it
    property bool hideFirstSectionHeader: false
    property Item pinnedHeader: null
    readonly property alias flickable: bodyFlickable
    default property alias contentData: contentCol.data

    readonly property var hubWindow: QsWindow.window

    // Resolved from the window scope instead of push initial properties —
    // required properties on StackView-pushed components fail to apply.
    readonly property HubState hubState: hubWindow?.hubState ?? null
    property var tone: HubChapters.cardTone(root.hubState?.currentChapterIdx ?? 0)
    readonly property bool revealActive: _completed && root.visible && Boolean(hubWindow?.isOpen ?? hubWindow?.visible ?? false)
    property bool _completed: false
    property var _edgeHooked: new Map()
    property var _scrollHooked: new WeakMap()

    // Connected-group edges are derived, not declared: every visible connected
    // row/illustrator in the content column gets first/last from its run; a
    // visible non-connected child (section header, standalone card) ends the
    // run. Pages must not set first/last on direct content children anymore.
    function _updateEdges() {
        // Teardown-queued callLater runs after contentCol is destroyed
        const col = contentCol
        if (!col)
            return
        const kids = col.children
        let run = []
        const flush = () => {
            for (let i = 0; i < run.length; i++) {
                run[i].first = i === 0
                run[i].last = i === run.length - 1
            }
            run = []
        }
        for (let i = 0; i < kids.length; i++) {
            const c = kids[i]
            if ((root.hideFirstSectionHeader || root.hubState === null) && c.objectName === "hubSectionHeader" && c.first === true && c.visible)
                c.visible = false
            if (c.connected !== undefined) {
                if (c.visible && c.connected !== false)
                    run.push(c)
                else if (c.visible)
                    flush()
            } else if (c.visible && c.height > 0) {
                flush()
            }
        }
        flush()
    }

    function _hookEdges() {
        const col = contentCol
        if (!col)
            return
        const kids = col.children
        for (let i = 0; i < kids.length; i++) {
            const c = kids[i]
            if (!root._edgeHooked.get(c)) {
                root._edgeHooked.set(c, true)
                c.visibleChanged.connect(root._updateEdges)
            }
        }
    }

    function _hookScrollAnimate(): void {
        const col = contentCol
        if (!col)
            return
        const kids = col.children
        for (let i = 0; i < kids.length; i++) {
            const c = kids[i]
            if (!c || root._scrollHooked.get(c))
                continue
            if (c.model !== undefined && c.delegate !== undefined)
                continue
            root._scrollHooked.set(c, true)
            scrollAnimatorComp.createObject(c, {
                targetItem: c,
                flickable: bodyFlickable,
                contentContainer: col,
                pageRoot: root
            })
        }
    }

    width: parent ? parent.width : 0
    height: parent ? parent.height : 0
    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: Math.round(8 * Theming.spacingMultiplier)

    onHideFirstSectionHeaderChanged: Qt.callLater(root._updateEdges)

    onPinnedHeaderChanged: {
        if (root.pinnedHeader && pinnedSlot) {
            root.pinnedHeader.parent = pinnedSlot
            root.pinnedHeader.anchors.fill = pinnedSlot
        }
    }

    Component.onCompleted: {
        if (root.pinnedHeader && pinnedSlot) {
            root.pinnedHeader.parent = pinnedSlot
            root.pinnedHeader.anchors.fill = pinnedSlot
        }
        Qt.callLater(() => {
            root._hookEdges()
            root._updateEdges()
            root._hookScrollAnimate()
            _completed = true
        })
    }

    // Subpage title header. Gated on hubState too: embedded hosts (edit
    // panel) have no Hub window, so the title never flashes before the
    // loader's onLoaded cleanup runs.
    MatusText {
        visible: root.isSubPage && root.hubState !== null
        Layout.fillWidth: true
        Layout.leftMargin: Theming.spacingMd + contentCol._hPad
        Layout.rightMargin: Theming.spacingMd + contentCol._hPad
        text: root.title
        color: root.tone ? root.tone.on : Theming.surfaceOn
        size: Math.round(28 * Theming.fontMultiplier)
        weight: MatusText.Weight.DemiBold
    }

    // Scrollable body viewport
    Item {
        id: bodyBg

        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true

        // Optional pinned container at top of body
        Item {
            id: pinnedContainer

            visible: root.pinnedHeader !== null
            z: 10
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            implicitHeight: root.pinnedHeader ? (root.pinnedHeader.implicitHeight + Math.round(16 * Theming.paddingMultiplier)) : 0
            height: implicitHeight

            // Pinned background card
            Rectangle {
                id: pinnedBg

                anchors.fill: parent
                color: root.tone ? root.tone.bg : "transparent"

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.DefaultEffects
                    }
                }
            }

            // Pinned content slot with padding
            Item {
                id: pinnedSlot

                anchors.fill: parent
                anchors.topMargin: Math.round(8 * Theming.paddingMultiplier)
                anchors.bottomMargin: Math.round(8 * Theming.paddingMultiplier)
                anchors.leftMargin: Math.round(16 * Theming.paddingMultiplier)
                anchors.rightMargin: Math.round(16 * Theming.paddingMultiplier)
            }
        }

        Item {
            id: bodyArea

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.top: pinnedContainer.visible ? pinnedContainer.bottom : parent.top
            anchors.topMargin: pinnedContainer.visible ? Theming.spacingSm : Theming.spacingMd
            anchors.leftMargin: Theming.spacingMd
            anchors.rightMargin: Theming.spacingMd
            anchors.bottomMargin: Theming.spacingMd

            // Scrollable content with top/bottom edge fading
            MatusFadeFlickable {
                id: bodyFlickable

                anchors.fill: parent
                contentWidth: width
                contentHeight: contentCol.implicitHeight + contentCol._topPad + contentCol._bottomPad
                boundsBehavior: Flickable.StopAtBounds

                // Focus-stealer: click on empty body area blurs active text inputs
                MouseArea {
                    x: contentCol.x
                    y: contentCol.y
                    width: contentCol.width
                    height: contentCol.implicitHeight
                    onClicked: bodyFlickable.forceActiveFocus()
                }

                ColumnLayout {
                    id: contentCol

                    readonly property real _hPad: Math.round(6 * Theming.paddingMultiplier)
                    readonly property real _topPad: Math.round(4 * Theming.paddingMultiplier)
                    readonly property real _bottomPad: Math.round(8 * Theming.paddingMultiplier)

                    x: _hPad
                    y: _topPad
                    width: Math.max(0, bodyFlickable.width - (_hPad * 2))
                    spacing: Math.round(2 * Theming.spacingMultiplier)
                    onChildrenChanged: {
                        root._hookEdges()
                        root._hookScrollAnimate()
                        Qt.callLater(root._updateEdges)
                    }
                }

                ScrollBar.vertical: MatusScrollBar {
                    thickness: Theming.spacingMd
                    flickable: bodyFlickable
                }
            }
        }
    }

    // Per-child scroll-reveal animator (ii-p3drovfx ScrollAnimate pattern):
    // appends centered Scale (0.92 -> 1.0) + Translate (20px -> 0) without touching opacity.
    Component {
        id: scrollAnimatorComp

        QtObject {
            id: anim

            required property Item targetItem
            required property Flickable flickable
            required property Item contentContainer
            required property Item pageRoot

            property bool _armed: false
            readonly property real _restOffset: Math.round(20 * Theming.paddingMultiplier)
            readonly property real _topBuffer: Math.round(60 * Theming.paddingMultiplier)
            readonly property real _bottomBuffer: Math.round(100 * Theming.paddingMultiplier)
            readonly property bool _inView: {
                if (!anim._armed || !anim.pageRoot || !anim.pageRoot.revealActive)
                    return false
                if (!anim.targetItem || !anim.flickable || !anim.contentContainer)
                    return false
                if (!anim.targetItem.visible || anim.targetItem.height <= 0 || anim.flickable.height <= 0)
                    return false
                const relY = anim.contentContainer.y + anim.targetItem.y - anim.flickable.contentY
                return (relY + anim.targetItem.height) >= -anim._topBuffer && relY <= (anim.flickable.height + anim._bottomBuffer)
            }
            property real _scaleVal: anim._inView ? 1.0 : 0.92
            property real _translateYVal: anim._inView ? 0.0 : anim._restOffset

            readonly property Scale _scaleTx: Scale {
                origin.x: anim.targetItem ? anim.targetItem.width / 2 : 0
                origin.y: anim.targetItem ? anim.targetItem.height / 2 : 0
                xScale: anim._scaleVal
                yScale: anim._scaleVal
            }

            readonly property Translate _translateTx: Translate {
                y: anim._translateYVal
            }

            Component.onCompleted: {
                if (anim.targetItem) {
                    const list = []
                    for (let i = 0; i < anim.targetItem.transform.length; i++)
                        list.push(anim.targetItem.transform[i])
                    list.push(anim._scaleTx)
                    list.push(anim._translateTx)
                    anim.targetItem.transform = list
                }
                Qt.callLater(() => anim._armed = true)
            }

            Behavior on _scaleVal {
                MatusAnim {
                    type: MatusAnim.DefaultSpatial
                }
            }

            Behavior on _translateYVal {
                MatusAnim {
                    type: MatusAnim.DefaultSpatial
                }
            }
        }
    }
}
