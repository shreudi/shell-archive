import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Overlays
import qs.Components.Visual

MatusConnectedRect {
    id: root

    property string title: ""
    property string iconName: ""
    property bool expanded: false
    default property alias innerContent: detailHost.sourceComponent
    property alias source: detailHost.source
    property alias sourceComponent: detailHost.sourceComponent

    readonly property real outerRadius: Theming.radiusLg
    readonly property real innerRadius: Theming.radiusTrack

    standaloneRadius: Theming.radiusLg

    isPressed: root.enabled && !root.expanded && headerMa.containsPress
    scale: (root.enabled && !root.expanded) ? (headerMa.containsPress ? 0.96 : (headerMa.containsMouse ? 1.01 : 1.0)) : 1.0
    z: (root.enabled && !root.expanded && (headerMa.containsMouse || headerMa.containsPress)) ? 1 : 0
    transformOrigin: Item.Center

    topLeftRadius: (root.isPressed || root._prevPressed) ? root.pressRadius : (!root.connected || (root.first && root.last) ? root.outerRadius : (root.first ? root.outerRadius : root.innerRadius))
    topRightRadius: (root.isPressed || root._prevPressed) ? root.pressRadius : (!root.connected || (root.first && root.last) ? root.outerRadius : (root.first ? root.outerRadius : root.innerRadius))
    bottomLeftRadius: (root.isPressed || root._nextPressed) ? root.pressRadius : (!root.connected || (root.first && root.last) ? root.outerRadius : (root.last ? root.outerRadius : root.innerRadius))
    bottomRightRadius: (root.isPressed || root._nextPressed) ? root.pressRadius : (!root.connected || (root.first && root.last) ? root.outerRadius : (root.last ? root.outerRadius : root.innerRadius))

    width: parent ? parent.width : 200
    height: implicitHeight
    implicitWidth: parent ? parent.width : 200
    implicitHeight: layoutCol.implicitHeight
    clip: true

    Layout.fillWidth: true

    Behavior on scale {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    Column {
        id: layoutCol

        width: parent.width
        spacing: 0

        // Header Item (clickable)
        Item {
            id: headerItem

            width: parent.width
            height: Theming.rowHeightTall

            // Hover overlay
            Rectangle {
                anchors.fill: parent
                topLeftRadius: root.topLeftRadius
                topRightRadius: root.topRightRadius
                bottomLeftRadius: root.expanded ? 0 : root.bottomLeftRadius
                bottomRightRadius: root.expanded ? 0 : root.bottomRightRadius
                color: headerMa.containsMouse ? Theming.withAlpha(root.effTone ? root.effTone.on : Theming.surfaceOn, Theming.opacityHover) : "transparent"

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            // Click ripple
            MatusRipple {
                id: ripple

                anchors.fill: parent
                topLeftRadius: root.topLeftRadius
                topRightRadius: root.topRightRadius
                bottomLeftRadius: root.expanded ? 0 : root.bottomLeftRadius
                bottomRightRadius: root.expanded ? 0 : root.bottomRightRadius
                clip: true
                rippleColor: root.effTone ? root.effTone.acc : Theming.primary
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theming.spacingLg
                anchors.rightMargin: Theming.spacingLg
                spacing: Theming.spacingMd

                MatusIcon {
                    visible: root.iconName !== ""
                    text: root.iconName
                    color: root.effTone ? root.effTone.acc : Theming.primary
                    font.pixelSize: Theming.iconSizeSm
                    Layout.alignment: Qt.AlignVCenter
                }

                MatusText {
                    text: root.title
                    color: root.effTone ? root.effTone.on : Theming.surfaceOn
                    size: Theming.fontSizeSmall
                    weight: MatusText.Weight.Medium
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                }

                MatusIcon {
                    text: "expand_more"
                    color: root.effTone ? Theming.withAlpha(root.effTone.on, Theming.opacitySecondary) : Theming.surfaceVariantOn
                    font.pixelSize: Theming.iconSizeSm
                    rotation: root.expanded ? 180 : 0
                    Layout.alignment: Qt.AlignVCenter

                    Behavior on rotation {
                        MatusAnim {
                            type: MatusAnim.StandardSmall
                        }
                    }
                }
            }

            // Header MouseArea
            MouseArea {
                id: headerMa

                anchors.fill: parent
                enabled: root.enabled
                hoverEnabled: true
                cursorShape: root.enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onPressed: function (mouse) {
                    ripple.triggerRipple(mouse.x, mouse.y)
                }
                onClicked: {
                    root.expanded = !root.expanded
                }
            }
        }

        // Detail Host
        MatusDetailHost {
            id: detailHost

            width: parent.width
            expanded: root.expanded
            detailHeight: -1
        }
    }
}
