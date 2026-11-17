pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Notification action buttons row Google Android style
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

            Layout.maximumWidth: root.parent ? Math.max(0, root.parent.width - Theming.spacingSm) : 0
            implicitWidth: actionLabel.implicitWidth + Theming.spacingMd
            implicitHeight: actionLabel.implicitHeight + Theming.spacingSm * 2
            scale: actionArea.containsPress ? 0.94 : (actionArea.containsMouse ? 1.05 : 1.0)
            transformOrigin: Item.Center

            transform: Translate {
                y: actionArea.containsPress ? Math.round(0.8 * Theming.paddingMultiplier) : (actionArea.containsMouse ? Math.round(-1 * Theming.paddingMultiplier) : 0)

                Behavior on y {
                    MatusAnim {
                        type: MatusAnim.FastSpatial
                    }
                }
            }

            Behavior on scale {
                MatusAnim {
                    type: MatusAnim.FastSpatial
                }
            }

            MatusRipple {
                id: chipRipple

                anchors.fill: parent
                cornerRadius: Math.round(4 * Theming.radiusMultiplier)
                rippleColor: root.actionColor
            }

            MatusText {
                id: actionLabel

                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: Math.round(Theming.spacingMd / 2)
                anchors.rightMargin: Math.round(Theming.spacingMd / 2)
                horizontalAlignment: Text.AlignHCenter
                elide: Text.ElideRight
                text: actionChip.modelData ? actionChip.modelData.text : ""
                color: actionArea.containsPress ? Theming.withAlpha(root.actionColor, Theming.opacitySecondary) : actionArea.containsMouse ? root.actionColor : Theming.withAlpha(root.actionColor, Theming.opacityNearFull)
                size: Theming.fontSizeSmall
                weight: MatusText.Weight.DemiBold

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
                onPressed: mouse => chipRipple.triggerRipple(mouse.x, mouse.y)
                onClicked: {
                    if (actionChip.modelData) {
                        actionChip.modelData.invoke()
                        root.invoked()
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
