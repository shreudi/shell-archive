pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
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

    // --- Functions ---
    function runAction(): void {
        const target = root.ch.action?.target
        if (target === "wallpaper") {
            root.hubState.openChapter(0, 0)
        } else if (target === "widgets_toggle") {
            MatusConfig.backgroundWidgets.enabled = !MatusConfig.backgroundWidgets.enabled
        } else if (target === "bar_look") {
            root.hubState.openChapter(2, 0)
        } else if (target === "dock_autohide") {
            MatusConfig.dock.pinned = !MatusConfig.dock.pinned
        } else if (target === "lockscreen") {
            MatusOverlays.requestOverlay("lockscreen")
        } else if (target === "nightlight_toggle") {
            MatusConfig.services.nightLight.enabled = !MatusConfig.services.nightLight.enabled
        }
    }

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

    // Primary Action Button
    MatusButton {
        id: actionBtn

        Layout.fillWidth: true
        size: MatusButton.Size.XL
        iconName: root.ch.action?.icon ?? "settings"
        text: root.ch.action?.text ?? ""
        customColor: root.tone.acc
        customTextColor: root.tone.accOn
        active: true
        onClicked: root.runAction()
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
    Flickable {
        id: subpagesFlickable

        readonly property real topItemsHeight: heroRow.implicitHeight + titleText.implicitHeight + descText.implicitHeight + actionBtn.implicitHeight + sectionLabel.implicitHeight + (root.spacing * 5)
        readonly property real availableHeight: root.height > 0 ? Math.max(0, root.height - topItemsHeight - root.spacing) : subpagesCol.implicitHeight

        Layout.fillWidth: true
        Layout.fillHeight: false
        Layout.preferredHeight: Math.min(subpagesCol.implicitHeight, availableHeight)
        Layout.maximumHeight: availableHeight
        contentHeight: subpagesCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        WheelHandler {
            target: subpagesFlickable
            property: "contentY"
            rotationScale: 40
        }

        Column {
            id: subpagesCol

            width: parent.width
            spacing: Math.round(6 * Theming.spacingMultiplier)
            bottomPadding: Math.round(8 * Theming.spacingMultiplier)

            // Overview pill
            Rectangle {
                id: overviewPill

                readonly property bool active: root.hubState.currentSubPageIdx === -1

                width: parent.width
                height: Math.round(40 * Theming.paddingMultiplier)
                radius: height / 2
                color: active ? root.tone.acc : (overviewArea.containsMouse ? Theming.withAlpha(root.tone.row, 0.8) : root.tone.row)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: Math.round(16 * Theming.paddingMultiplier)
                    anchors.rightMargin: Math.round(16 * Theming.paddingMultiplier)
                    spacing: Math.round(10 * Theming.spacingMultiplier)

                    MatusIcon {
                        text: root.ch.iconName ?? "dashboard"
                        font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                        color: overviewPill.active ? root.tone.accOn : root.tone.on
                    }

                    MatusText {
                        Layout.fillWidth: true
                        text: "Overview"
                        color: overviewPill.active ? root.tone.accOn : root.tone.on
                        size: Math.round(14 * Theming.fontMultiplier)
                        weight: overviewPill.active ? MatusText.Weight.DemiBold : MatusText.Weight.Medium
                        elide: Text.ElideRight
                    }
                }

                MouseArea {
                    id: overviewArea

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.hubState.openChapter(root.chapterIdx, -1)
                }
            }

            // Subpages list
            Repeater {
                model: root.ch.subpages ?? []

                delegate: Rectangle {
                    id: subPill

                    required property var modelData
                    required property int index

                    readonly property bool active: root.hubState.currentSubPageIdx === index

                    width: subpagesCol.width
                    height: Math.round(40 * Theming.paddingMultiplier)
                    radius: height / 2
                    color: active ? root.tone.acc : (subArea.containsMouse ? Theming.withAlpha(root.tone.row, 0.8) : root.tone.row)

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Math.round(16 * Theming.paddingMultiplier)
                        anchors.rightMargin: Math.round(16 * Theming.paddingMultiplier)
                        spacing: Math.round(10 * Theming.spacingMultiplier)

                        MatusIcon {
                            text: subPill.modelData.iconName ?? "folder"
                            font.pixelSize: Math.round(18 * Theming.fontMultiplier)
                            color: subPill.active ? root.tone.accOn : root.tone.on
                        }

                        MatusText {
                            Layout.fillWidth: true
                            text: subPill.modelData.title ?? ""
                            color: subPill.active ? root.tone.accOn : root.tone.on
                            size: Math.round(14 * Theming.fontMultiplier)
                            weight: subPill.active ? MatusText.Weight.DemiBold : MatusText.Weight.Medium
                            elide: Text.ElideRight
                        }
                    }

                    MouseArea {
                        id: subArea

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.hubState.openChapter(root.chapterIdx, subPill.index)
                    }
                }
            }
        }
    }

    // Bottom Spacer: absorbs remaining vertical space when subpages are few, keeping navigation top-aligned
    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
    }
}
