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
            _completed = true
            root._hookEdges()
            root._updateEdges()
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
}
