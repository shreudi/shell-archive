pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Components.Animations
import qs.Components.Visual
import qs.Modules.Bar.Popout.Dashboard.Notes

// Expressive sticky-note card supporting both Grid (2-column card) and List (compact row) modes:
// - Clean Markdown-stripped snippet preview
// - Pinned floating status with filled accent pin
// - Quick Copy, Pin toggle, and Delete actions with feedback
// - Tonal container tinted by note color with state layer & ripple
// - TintedIconButton used for all action buttons
Rectangle {
    id: root

    // --- Public API ---
    property var note: null
    property string viewMode: "grid"

    // --- Local State ---
    readonly property bool isList: viewMode === "list"
    readonly property bool hasBody: note !== null && note.body !== ""
    readonly property bool tinted: note !== null && note.color !== ""
    readonly property color tintColor: tinted ? Qt.color(note.color) : Theming.primary
    readonly property real stateOpacity: cardMa.containsPress ? Theming.opacityPress : hover.hovered ? Theming.opacityHover : 0
    property bool copied: false

    readonly property string cleanSnippet: {
        if (!note || !note.body)
            return "";
        return note.body.replace(/^#+\s+/gm, "").replace(/^[\*\-\+]\s*/gm, "• ").replace(/^\d+[\.\)]\s*/gm, "").replace(/\*\*([^*]+)\*\*/g, "$1").replace(/\*([^*]+)\*/g, "$1").replace(/~~([^~]+)~~/g, "$1").replace(/`([^`]+)`/g, "$1").replace(/\[([^\]]+)\]\([^)]+\)/g, "$1").trim();
    }

    signal openRequested(string id)
    signal pinRequested(string id)
    signal copyRequested(string id)
    signal removeRequested(string id)
    signal moveRequested(string id, int offset)

    function copyNoteContent() {
        if (!root.note)
            return;
        const title = (root.note.title && root.note.title !== "Untitled") ? root.note.title.trim() : "";
        const body = (root.note.body || "").trim();
        const full = title.length > 0 ? (body.length > 0 ? title + "\n\n" + body : title) : body;
        if (full.length > 0) {
            Quickshell.clipboardText = full;
            Quickshell.execDetached(["wl-copy", full]);
            root.copied = true;
            copyFeedbackTimer.restart();
        }
        root.copyRequested(root.note.id);
    }

    implicitHeight: root.isList ? Math.round(64 * Theming.paddingMultiplier) : (cardColumn.implicitHeight + Theming.panelPadding * 2)
    radius: Theming.radiusMd
    clip: true
    color: root.tinted ? Theming.withAlpha(root.tintColor, (root.note && root.note.pinned) ? 0.28 : 0.18) : Theming.withAlpha((root.note && root.note.pinned) ? Theming.surfaceContainerHighest : Theming.surfaceContainerHigh, MatusConfig.appearance.layerTransparency)

    Timer {
        id: copyFeedbackTimer

        interval: 1500
        onTriggered: root.copied = false
    }

    Behavior on color {
        MatusColorAnim {
            type: MatusAnim.FastEffects
        }
    }

    // Hover/press state layer
    Rectangle {
        anchors.fill: parent
        radius: parent.radius
        color: Theming.withAlpha(Theming.surfaceOn, root.stateOpacity)

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    MatusRipple {
        id: cardRipple

        anchors.fill: parent
        cornerRadius: root.radius
    }

    HoverHandler {
        id: hover
    }

    MouseArea {
        id: cardMa

        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onPressed: mouse => cardRipple.triggerRipple(mouse.x, mouse.y)
        onClicked: root.openRequested(root.note ? root.note.id : "")
    }

    // ==========================================
    // GRID MODE LAYOUT
    // ==========================================
    Column {
        id: cardColumn

        visible: !root.isList
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingSm

        // Header: title + pin toggle
        Item {
            width: parent.width
            height: Math.max(gridTitleText.implicitHeight, pinBtn.height)

            MatusText {
                id: gridTitleText

                anchors.left: parent.left
                anchors.right: pinBtn.left
                anchors.rightMargin: Theming.spacingSm
                anchors.verticalCenter: parent.verticalCenter
                text: (root.note && root.note.title && root.note.title.trim() !== "") ? root.note.title : "Untitled"
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.DemiBold
                renderType: Text.QtRendering
                elide: Text.ElideRight
            }

            TintedIconButton {
                id: pinBtn

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                buttonSize: Math.round(22 * Theming.paddingMultiplier)
                iconSize: Theming.iconSizeSm
                iconName: "push_pin"
                active: (root.note && root.note.pinned)
                iconFill: (root.note && root.note.pinned) ? 1 : 0
                flat: true
                onClicked: root.pinRequested(root.note ? root.note.id : "")
            }
        }

        // Body snippet preview
        MatusText {
            width: parent.width
            visible: root.hasBody
            text: root.cleanSnippet
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
            size: Theming.fontSizeSmallie
            renderType: Text.QtRendering
            elide: Text.ElideRight
            wrapMode: Text.Wrap
            maximumLineCount: 3
            lineHeight: 1.2
        }

        // Footer: date pill left, actions right
        Item {
            width: parent.width
            height: Math.round(22 * Theming.paddingMultiplier)

            // Date pill
            Rectangle {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                implicitWidth: dateRow.implicitWidth + Theming.spacingSm * 2
                implicitHeight: Math.round(20 * Theming.paddingMultiplier)
                radius: Theming.radiusPill
                color: Theming.withAlpha(Theming.surfaceOn, 0.07)

                Row {
                    id: dateRow

                    anchors.centerIn: parent
                    spacing: Theming.spacingXs

                    MatusIcon {
                        anchors.verticalCenter: parent.verticalCenter
                        text: "schedule"
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                    }

                    MatusText {
                        anchors.verticalCenter: parent.verticalCenter
                        text: root.note ? Qt.formatDateTime(new Date(root.note.updatedAt), "d MMM, hh:mm") : ""
                        color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                        size: Theming.fontSizeSmallest
                        weight: MatusText.Weight.Medium
                        renderType: Text.QtRendering
                    }
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2
                opacity: hover.hovered ? 1.0 : Theming.opacityHint

                Behavior on opacity {
                    MatusAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                TintedIconButton {
                    buttonSize: Math.round(22 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    iconName: root.copied ? "check" : "content_copy"
                    active: root.copied
                    flat: true
                    onClicked: root.copyNoteContent()
                }

                TintedIconButton {
                    buttonSize: Math.round(22 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    iconName: "chevron_left"
                    flat: true
                    onClicked: root.moveRequested(root.note ? root.note.id : "", -1)
                }

                TintedIconButton {
                    buttonSize: Math.round(22 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    iconName: "chevron_right"
                    flat: true
                    onClicked: root.moveRequested(root.note ? root.note.id : "", 1)
                }

                TintedIconButton {
                    buttonSize: Math.round(22 * Theming.paddingMultiplier)
                    iconSize: Theming.iconSizeSm
                    iconName: "delete"
                    flat: true
                    hoverColor: Theming.error
                    hoverIconColor: Theming.errorOn
                    onClicked: root.removeRequested(root.note ? root.note.id : "")
                }
            }
        }
    }

    // ==========================================
    // LIST MODE LAYOUT
    // ==========================================
    RowLayout {
        visible: root.isList
        anchors.fill: parent
        anchors.margins: Theming.panelPadding
        spacing: Theming.spacingSm

        TintedIconButton {
            Layout.alignment: Qt.AlignVCenter
            buttonSize: Math.round(22 * Theming.paddingMultiplier)
            iconSize: Theming.iconSizeSm
            iconName: "push_pin"
            active: (root.note && root.note.pinned)
            iconFill: (root.note && root.note.pinned) ? 1 : 0
            flat: true
            onClicked: root.pinRequested(root.note ? root.note.id : "")
        }

        ColumnLayout {
            Layout.fillWidth: true
            Layout.alignment: Qt.AlignVCenter
            spacing: 2

            MatusText {
                Layout.fillWidth: true
                text: (root.note && root.note.title && root.note.title.trim() !== "") ? root.note.title : "Untitled"
                size: Theming.fontSizeNormal
                weight: MatusText.Weight.DemiBold
                renderType: Text.QtRendering
                elide: Text.ElideRight
                maximumLineCount: 1
            }

            MatusText {
                Layout.fillWidth: true
                visible: root.hasBody
                text: root.cleanSnippet
                color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                size: Theming.fontSizeSmallie
                renderType: Text.QtRendering
                elide: Text.ElideRight
                maximumLineCount: 1
            }
        }

        // Date pill
        Rectangle {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: listDateRow.implicitWidth + Theming.spacingSm * 2
            implicitHeight: Math.round(20 * Theming.paddingMultiplier)
            radius: Theming.radiusPill
            color: Theming.withAlpha(Theming.surfaceOn, 0.07)

            Row {
                id: listDateRow

                anchors.centerIn: parent
                spacing: Theming.spacingXs

                MatusIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "schedule"
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    font.pixelSize: Math.round(12 * Theming.fontMultiplier)
                }

                MatusText {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.note ? Qt.formatDateTime(new Date(root.note.updatedAt), "d MMM") : ""
                    color: Theming.withAlpha(Theming.surfaceOn, Theming.opacitySecondary)
                    size: Theming.fontSizeSmallest
                    weight: MatusText.Weight.Medium
                    renderType: Text.QtRendering
                }
            }
        }

        Row {
            Layout.alignment: Qt.AlignVCenter
            spacing: 2
            opacity: hover.hovered ? 1.0 : Theming.opacityHint

            Behavior on opacity {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }

            TintedIconButton {
                buttonSize: Math.round(22 * Theming.paddingMultiplier)
                iconSize: Theming.iconSizeSm
                iconName: root.copied ? "check" : "content_copy"
                active: root.copied
                flat: true
                onClicked: root.copyNoteContent()
            }

            TintedIconButton {
                buttonSize: Math.round(22 * Theming.paddingMultiplier)
                iconSize: Theming.iconSizeSm
                iconName: "keyboard_arrow_up"
                flat: true
                onClicked: root.moveRequested(root.note ? root.note.id : "", -1)
            }

            TintedIconButton {
                buttonSize: Math.round(22 * Theming.paddingMultiplier)
                iconSize: Theming.iconSizeSm
                iconName: "keyboard_arrow_down"
                flat: true
                onClicked: root.moveRequested(root.note ? root.note.id : "", 1)
            }

            TintedIconButton {
                buttonSize: Math.round(22 * Theming.paddingMultiplier)
                iconSize: Theming.iconSizeSm
                iconName: "delete"
                flat: true
                hoverColor: Theming.error
                hoverIconColor: Theming.errorOn
                onClicked: root.removeRequested(root.note ? root.note.id : "")
            }
        }
    }
}
