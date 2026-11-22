pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual
import qs.Modules.Hub

// HubChapterSidebar — Left hero sidebar for the opened Chapter view.
// Shows giant chapter number, M3 shape badge, title, multi-line description,
// primary action button, and "In this chapter" subpage navigation pills.
ColumnLayout {
    id: root

    // --- Public API ---
    required property int chapterIdx
    required property HubState hubState

    // --- Local State ---
    readonly property var ch: HubChapters.chapters[root.chapterIdx] ?? ({})
    readonly property var tone: HubChapters.toneFor(root.chapterIdx)

    // --- Bindings ---
    Layout.fillHeight: true
    Layout.fillWidth: false
    spacing: Math.round(14 * Theming.spacingMultiplier)

    // --- Child Objects ---
    // Top Hero: Giant Number + Shape Icon Badge
    RowLayout {
        id: heroRow

        Layout.fillWidth: true
        spacing: Math.round(12 * Theming.spacingMultiplier)

        MatusText {
            text: root.ch.number ?? ""
            color: root.tone.acc
            size: Math.round(100 * Theming.fontMultiplier)
            weight: MatusText.Weight.Bold
        }

        Item {
            Layout.fillWidth: true
        }

        MaterialShapeIcon {
            shape: root.ch.shape ?? MaterialShape.Shape.Flower
            restShape: root.ch.shape ?? MaterialShape.Shape.Flower
            iconName: root.ch.iconName ?? "settings"
            iconSize: Math.round(30 * Theming.fontMultiplier)
            padding: Math.round(14 * Theming.paddingMultiplier)
            containerColor: root.tone.acc
            iconColor: root.tone.accOn
            Layout.alignment: Qt.AlignVCenter
        }
    }

    // Chapter Title
    MatusText {
        id: titleText

        Layout.fillWidth: true
        text: root.ch.name ?? ""
        color: root.tone.on
        size: Math.round(26 * Theming.fontMultiplier)
        weight: MatusText.Weight.Bold
        elide: Text.ElideRight
    }

    // Chapter Description
    MatusText {
        id: descText

        Layout.fillWidth: true
        text: root.ch.desc ?? ""
        color: root.tone.on
        opacity: 0.85
        size: Math.round(14 * Theming.fontMultiplier)
        wrapMode: Text.Wrap
        maximumLineCount: 3
        elide: Text.ElideRight
    }

    // "In this chapter" section label
    MatusText {
        id: sectionLabel

        text: "In this chapter"
        color: root.tone.on
        opacity: 0.75
        size: Math.round(13 * Theming.fontMultiplier)
        weight: MatusText.Weight.DemiBold
    }

    // Subpage Navigation Pills
    MatusFadeFlickable {
        id: subpagesFlickable

        readonly property real _topItemsHeight: heroRow.implicitHeight + titleText.implicitHeight + descText.implicitHeight + sectionLabel.implicitHeight + (root.spacing * 4)
        readonly property real _availableHeight: root.height > 0 ? Math.max(0, root.height - _topItemsHeight - root.spacing) : subpagesCol.implicitHeight

        Layout.fillWidth: true
        Layout.fillHeight: false
        Layout.preferredHeight: Math.min(subpagesCol.implicitHeight, _availableHeight)
        Layout.maximumHeight: _availableHeight
        contentWidth: width
        contentHeight: subpagesCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        Column {
            id: subpagesCol

            property int pressedVisualIndex: -1
            readonly property int totalCount: 1 + (root.ch.subpages ? root.ch.subpages.length : 0)
            readonly property int activeVisualIndex: root.hubState.currentSubPageIdx + 1

            x: Math.round(6 * Theming.paddingMultiplier)
            width: subpagesFlickable.width - (x * 2)
            spacing: Math.round(4 * Theming.spacingMultiplier)
            topPadding: Math.round(4 * Theming.paddingMultiplier)
            bottomPadding: Math.round(8 * Theming.paddingMultiplier)

            // Overview pill
            ChapterNavPill {
                visualIndex: 0
                isFirst: true
                isLast: subpagesCol.totalCount === 1
                isActive: subpagesCol.activeVisualIndex === 0
                prevIsActive: false
                nextIsActive: subpagesCol.activeVisualIndex === 1
                prevIsPressed: false
                nextIsPressed: subpagesCol.pressedVisualIndex === 1

                iconName: root.ch.iconName ?? "dashboard"
                title: "Overview"

                onIsPressedChanged: {
                    if (isPressed) {
                        subpagesCol.pressedVisualIndex = 0
                    } else if (subpagesCol.pressedVisualIndex === 0) {
                        subpagesCol.pressedVisualIndex = -1
                    }
                }
                onClicked: root.hubState.openChapter(root.chapterIdx, -1)
            }

            // Subpages list
            Repeater {
                id: subpageRepeater

                model: root.ch.subpages ?? []

                delegate: ChapterNavPill {
                    required property var modelData
                    required property int index

                    readonly property int vIdx: index + 1

                    visualIndex: vIdx
                    isFirst: false
                    isLast: index === (subpageRepeater.count - 1)
                    isActive: subpagesCol.activeVisualIndex === vIdx
                    prevIsActive: subpagesCol.activeVisualIndex === (vIdx - 1)
                    nextIsActive: subpagesCol.activeVisualIndex === (vIdx + 1)
                    prevIsPressed: subpagesCol.pressedVisualIndex === (vIdx - 1)
                    nextIsPressed: subpagesCol.pressedVisualIndex === (vIdx + 1)

                    iconName: modelData.iconName ?? "folder"
                    title: modelData.title ?? ""

                    onIsPressedChanged: {
                        if (isPressed) {
                            subpagesCol.pressedVisualIndex = vIdx
                        } else if (subpagesCol.pressedVisualIndex === vIdx) {
                            subpagesCol.pressedVisualIndex = -1
                        }
                    }
                    onClicked: root.hubState.openChapter(root.chapterIdx, index)
                }
            }
        }
    }

    // Bottom Spacer: absorbs remaining vertical space when subpages are few, keeping navigation top-aligned
    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
    }

    // --- Inline Components ---
    component ChapterNavPill: Item {
        id: pillRoot

        required property int visualIndex
        required property bool isFirst
        required property bool isLast
        required property bool isActive
        required property bool prevIsActive
        required property bool nextIsActive
        required property bool prevIsPressed
        required property bool nextIsPressed
        required property string iconName
        required property string title

        readonly property bool isPressed: pillMouse.pressed

        readonly property real _rFull: Math.round(pillRoot.height / 2)
        readonly property real _rLarge: Theming.radiusLg
        readonly property real _rSmall: Math.round(4 * Theming.radiusMultiplier)

        readonly property bool _roundTop: pillRoot.isActive || pillRoot.isPressed || pillRoot.prevIsActive || pillRoot.prevIsPressed
        readonly property bool _roundBottom: pillRoot.isActive || pillRoot.isPressed || pillRoot.nextIsActive || pillRoot.nextIsPressed

        readonly property real _topLeftRadius: _roundTop ? _rFull : (pillRoot.isFirst ? _rLarge : _rSmall)
        readonly property real _topRightRadius: _roundTop ? _rFull : (pillRoot.isFirst ? _rLarge : _rSmall)
        readonly property real _bottomLeftRadius: _roundBottom ? _rFull : (pillRoot.isLast ? _rLarge : _rSmall)
        readonly property real _bottomRightRadius: _roundBottom ? _rFull : (pillRoot.isLast ? _rLarge : _rSmall)

        signal clicked

        width: subpagesCol.width
        height: Theming.rowHeight
        implicitWidth: subpagesCol.width
        implicitHeight: Theming.rowHeight

        scale: pillRoot.isPressed ? 0.95 : (pillMouse.containsMouse ? 1.03 : 1.0)
        z: (pillMouse.containsMouse || pillRoot.isPressed) ? 1 : 0
        transformOrigin: Item.Center

        Behavior on scale {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }

        Rectangle {
            id: pillBg

            anchors.fill: parent
            antialiasing: true

            topLeftRadius: pillRoot._topLeftRadius
            topRightRadius: pillRoot._topRightRadius
            bottomLeftRadius: pillRoot._bottomLeftRadius
            bottomRightRadius: pillRoot._bottomRightRadius

            color: pillRoot.isActive ? root.tone.acc : root.tone.row

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }

            Behavior on topLeftRadius {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            Behavior on topRightRadius {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            Behavior on bottomLeftRadius {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            Behavior on bottomRightRadius {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }
        }

        // Neutral surfaceOn hover & press state layer
        Rectangle {
            id: stateLayer

            anchors.fill: parent
            antialiasing: true

            topLeftRadius: pillBg.topLeftRadius
            topRightRadius: pillBg.topRightRadius
            bottomLeftRadius: pillBg.bottomLeftRadius
            bottomRightRadius: pillBg.bottomRightRadius

            color: {
                if (pillRoot.isActive) {
                    return Theming.withAlpha(root.tone.accOn, pillMouse.pressed ? Theming.opacityPress : (pillMouse.containsMouse ? Theming.opacityHover : 0.0))
                } else {
                    return Theming.withAlpha(root.tone ? root.tone.on : Theming.surfaceOn, pillMouse.pressed ? Theming.opacityPress : (pillMouse.containsMouse ? Theming.opacityHover : 0.0))
                }
            }

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }

            Behavior on topLeftRadius {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            Behavior on topRightRadius {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            Behavior on bottomLeftRadius {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            Behavior on bottomRightRadius {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: Math.round(8 * Theming.paddingMultiplier)
            anchors.rightMargin: Math.round(14 * Theming.paddingMultiplier)
            spacing: Math.round(12 * Theming.spacingMultiplier)

            // 36px Circular icon badge
            Rectangle {
                id: iconBadge

                implicitWidth: Math.round(36 * Theming.paddingMultiplier)
                implicitHeight: implicitWidth
                radius: width / 2
                Layout.alignment: Qt.AlignVCenter

                color: pillRoot.isActive ? Theming.withAlpha(root.tone.accOn, 0.18) : Theming.withAlpha(root.tone.on, 0.10)

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                MatusIcon {
                    anchors.centerIn: parent
                    text: pillRoot.iconName
                    fill: pillRoot.isActive ? 1.0 : 0.0
                    font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                    color: pillRoot.isActive ? root.tone.accOn : root.tone.on

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }

                    Behavior on fill {
                        MatusAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }
            }

            MatusText {
                Layout.fillWidth: true
                text: pillRoot.title
                color: pillRoot.isActive ? root.tone.accOn : root.tone.on
                size: Math.round(14 * Theming.fontMultiplier)
                weight: pillRoot.isActive ? MatusText.Weight.DemiBold : MatusText.Weight.Medium
                elide: Text.ElideRight

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }
        }

        MouseArea {
            id: pillMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: pillRoot.clicked()
        }
    }
}
