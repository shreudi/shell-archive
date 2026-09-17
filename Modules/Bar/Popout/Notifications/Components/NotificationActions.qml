pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons

// Notification action row: Pixel-style emphasized text links with a ghost dismiss button
RowLayout {
    id: root

    // --- Public API ---
    property var notifData: null
    property bool showDismiss: false
    readonly property bool hovered: actionHoverHandler.hovered || dismissButton.hovered

    // !!: history snapshots carry no isCritical (undefined must not hit the bool property)
    readonly property bool isCritical: !!(root.notifData && root.notifData.isCritical)
    readonly property color actionColor: root.isCritical ? Theming.error : Theming.primary

    signal invoked
    signal dismissRequested

    visible: (notifData && notifData.actions && notifData.actions.length > 0) || showDismiss
    spacing: Theming.spacingSm

    HoverHandler {
        id: actionHoverHandler
    }

    // Emphasized text actions
    Repeater {
        id: actionRepeater

        model: root.notifData && root.notifData.actions ? root.notifData.actions : null

        Rectangle {
            id: actionChip

            required property var modelData

            implicitWidth: actionLabel.implicitWidth + Theming.spacingMd * 2
            implicitHeight: actionLabel.implicitHeight + Theming.spacingSm * 2
            radius: height / 2
            color: actionArea.containsPress ? Theming.withAlpha(root.actionColor, Theming.opacityPress) : actionArea.containsMouse ? Theming.withAlpha(root.actionColor, Theming.opacityHover) : "transparent"

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }

            Text {
                id: actionLabel

                anchors.centerIn: parent
                text: actionChip.modelData ? actionChip.modelData.text : ""
                color: root.actionColor
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                font.variableAxes: Theming.fontAxesDemiBold
            }

            MouseArea {
                id: actionArea

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    if (actionChip.modelData) {
                        actionChip.modelData.invoke();
                        root.invoked();
                    }
                }
            }
        }
    }

    // Dismiss button, ghost style (hover/press tint only)
    MatusButton {
        id: dismissButton

        visible: root.showDismiss
        Layout.preferredWidth: implicitWidth
        size: MatusButton.Size.XXS
        showText: false
        iconName: "close"
        customColor: "transparent"
        customTextColor: Theming.surfaceVariantOn
        onClicked: root.dismissRequested()
    }
}
