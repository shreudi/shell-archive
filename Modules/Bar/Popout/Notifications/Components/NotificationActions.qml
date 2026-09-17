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

        Item {
            id: actionChip

            required property var modelData

            // Pure-text Android action: feedback is a slight press-scale and
            // color dim, no pill background; the trailing filler keeps chips
            // left-aligned and over-long labels elide at the cap
            Layout.maximumWidth: root.parent ? Math.max(0, root.parent.width - Theming.spacingSm) : 0
            implicitWidth: actionLabel.implicitWidth + Theming.spacingMd
            implicitHeight: actionLabel.implicitHeight + Theming.spacingSm * 2
            scale: actionArea.containsPress ? 0.94 : 1.0

            Behavior on scale {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            Text {
                id: actionLabel

                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                elide: Text.ElideRight
                text: actionChip.modelData ? actionChip.modelData.text : ""
                color: actionArea.containsPress ? Theming.withAlpha(root.actionColor, Theming.opacitySecondary) : actionArea.containsMouse ? Theming.withAlpha(root.actionColor, Theming.opacityNearFull) : root.actionColor
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                font.variableAxes: Theming.fontAxesDemiBold

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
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

    // Trailing spacer: keeps chips left-aligned within the full-width row
    Item {
        Layout.fillWidth: true
    }
}
