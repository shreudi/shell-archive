pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

// Nexus PageBase equivalent: the layout skeleton every Hub page builds on.
// Header card (back button when sub-page) + scrollable body card with
// top/bottom edge-fading. Content declared inside is injected into the
// body's scroll column via the default property.
ColumnLayout {
    id: root

    required property string title
    property string titleIconName: ""
    property bool isSubPage: false
    property bool useScrollView: true
    property Item pinnedHeader: null
    readonly property alias flickable: bodyFlickable
    property alias bodyChildren: bodyArea.data
    default property alias contentData: contentCol.data

    // Reach the enclosing Hub window (WindowInterface) for window controls.
    readonly property var hubWindow: QsWindow.window

    // Resolved from the window scope instead of push initial properties —
    // required properties on StackView-pushed components fail to apply.
    readonly property HubState hubState: hubWindow?.hubState ?? null
    readonly property bool inChapterMode: root.hubState?.viewMode === HubState.ViewMode.Chapter
    readonly property var tone: HubChapters.cardTone(root.inChapterMode ? (root.hubState?.currentChapterIdx ?? 0) : 0)
    readonly property bool revealActive: completed && root.visible && Boolean(hubWindow?.isOpen ?? hubWindow?.visible ?? false)
    property bool completed: false

    signal backClicked

    width: parent ? parent.width : 0
    height: parent ? parent.height : 0
    Layout.fillWidth: true
    Layout.fillHeight: true
    spacing: inChapterMode ? Math.round(8 * Theming.spacingMultiplier) : Theming.spacingLg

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
            completed = true
        })
    }

    // Header card
    Rectangle {
        id: headerBg

        visible: !root.inChapterMode || root.isSubPage
        Layout.fillWidth: true
        implicitHeight: headerRow.implicitHeight + (root.inChapterMode ? 0 : Theming.spacingMd * 2)
        radius: Theming.radius
        color: root.inChapterMode ? "transparent" : Theming.withAlpha(Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)

        // Title-bar drag: any drag on the header card moves the window.
        // DragHandler (not MouseArea) so the header buttons keep their clicks
        // and only activate the move once the drag threshold is exceeded.
        DragHandler {
            target: null
            grabPermissions: PointerHandler.CanTakeOverFromItems | PointerHandler.CanTakeOverFromHandlersOfDifferentType
            onActiveChanged: {
                if (active && root.hubWindow)
                    root.hubWindow.startSystemMove()
            }
        }

        RowLayout {
            id: headerRow

            anchors.fill: parent
            anchors.margins: root.inChapterMode ? 0 : Theming.spacingMd
            spacing: Theming.spacingSm

            RowLayout {
                spacing: Theming.spacingMd

                // Back button (sub-pages only, hidden in chapter mode since chapter header has back)
                MatusIconButton {
                    visible: root.isSubPage && !root.inChapterMode
                    iconName: "arrow_back"
                    Layout.alignment: Qt.AlignVCenter
                    restShape: MaterialShape.Shape.Circle
                    morphShape: MaterialShape.Shape.Circle
                    engage: MatusIconButton.Engage.Morph
                    onClicked: {
                        root.backClicked()
                        root.hubState.closeSubPage()
                    }
                }

                // Icon + title with spinning morphing M3 shape
                MaterialShapeIcon {
                    visible: !root.isSubPage && root.titleIconName !== "" && !root.inChapterMode
                    iconName: root.titleIconName
                    iconSize: Theming.iconSizeMd
                    padding: Math.round(8 * Theming.paddingMultiplier)
                    restShape: MaterialShape.Shape.Cookie9Sided
                    morphShape: MaterialShape.Shape.Cookie12Sided
                    containerColor: Theming.withAlpha(Theming.primaryContainer, MatusConfig.appearance.baseTransparency)
                    iconColor: Theming.primary
                    iconFill: 1
                    leapOnHover: true
                    Layout.alignment: Qt.AlignVCenter
                }

                MatusText {
                    text: root.title
                    color: root.inChapterMode ? root.tone.on : Theming.primary
                    size: root.inChapterMode ? Math.round(28 * Theming.fontMultiplier) : Theming.fontSizeHuge
                    weight: MatusText.Weight.DemiBold
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                }
            }

            // Window controls (floating window only, hidden in chapter mode since chapter header manages surface)
            MatusIconButton {
                visible: root.hubWindow !== null && !root.inChapterMode
                iconName: root.hubWindow?.isFloating ? "fullscreen" : "close_fullscreen"
                Layout.alignment: Qt.AlignVCenter
                onClicked: {
                    if (root.hubWindow)
                        Hyprland.dispatch("hl.dsp.window.float({ action = 'toggle' })")
                }
            }

            MatusIconButton {
                visible: root.hubWindow !== null && !root.inChapterMode
                iconName: "close"
                Layout.alignment: Qt.AlignVCenter
                onClicked: {
                    if (root.hubWindow)
                        root.hubWindow.closeRequested()
                }
            }
        }
    }

    // Body card
    Rectangle {
        id: bodyBg

        Layout.fillWidth: true
        Layout.fillHeight: true
        radius: root.inChapterMode ? 0 : Theming.radius
        color: root.inChapterMode ? "transparent" : Theming.withAlpha(Theming.surfaceContainerLow, MatusConfig.appearance.layerTransparency)
        clip: true

        // Optional pinned container at top of body card
        Item {
            id: pinnedContainer

            visible: root.pinnedHeader !== null
            z: 10
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            implicitHeight: root.pinnedHeader ? (root.pinnedHeader.implicitHeight + Math.round(16 * Theming.paddingMultiplier)) : 0
            height: implicitHeight

            // Concaved background shape with bottom-left (TopLeft) and bottom-right (TopRight) fillets
            MatusConcavedRect {
                id: pinnedBg

                anchors.fill: parent
                color: root.tone ? root.tone.bg : Theming.primaryContainer
                connectTop: true
                connectLeft: true
                connectRight: true
                topLeftRadius: root.inChapterMode ? 0 : Theming.radius
                topRightRadius: root.inChapterMode ? 0 : Theming.radius
                fillets: [
                    {
                        "x": 0,
                        "y": pinnedContainer.height,
                        "size": Theming.bulgeSize,
                        "corner": MatusConcavedRect.CornerEnum.TopLeft
                    },
                    {
                        "x": Math.max(0, pinnedContainer.width - Theming.bulgeSize),
                        "y": pinnedContainer.height,
                        "size": Theming.bulgeSize,
                        "corner": MatusConcavedRect.CornerEnum.TopRight
                    }
                ]

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.DefaultEffects
                    }
                }
            }

            // Pinned content slot with padding inside the concaved shape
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
            anchors.topMargin: pinnedContainer.visible ? (Theming.spacingSm + Theming.bulgeSize / 2) : Theming.spacingMd
            anchors.leftMargin: Theming.spacingMd
            anchors.rightMargin: Theming.spacingMd
            anchors.bottomMargin: Theming.spacingMd

            // Scrollable content with top/bottom edge fading
            MatusFadeFlickable {
                id: bodyFlickable

                anchors.fill: parent
                visible: root.useScrollView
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
                }

                ScrollBar.vertical: MatusScrollBar {
                    flickable: bodyFlickable
                }
            }
        }
    }
}
