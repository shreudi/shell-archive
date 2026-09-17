pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations

// Notification action row: Pixel-style emphasized text links
RowLayout {
    id: root

    // --- Public API ---
    property var notifData: null

    // !!: history snapshots carry no isCritical (undefined must not hit the bool property)
    readonly property bool isCritical: !!(root.notifData && root.notifData.isCritical)
    readonly property color actionColor: root.isCritical ? Theming.error : Theming.primary

    signal invoked

    visible: notifData && notifData.actions && notifData.actions.length > 0
    spacing: Theming.spacingSm

    // Emphasized text actions
    Repeater {
        id: actionRepeater

        model: root.notifData && root.notifData.actions ? root.notifData.actions : null

        Rectangle {
            id: actionChip

            required property var modelData

            // Android-style: chips share the row width equally and ellipsize
            // when the labels are too long to fit
            Layout.fillWidth: true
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

                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: Theming.spacingMd
                anchors.rightMargin: Theming.spacingMd
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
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
}
