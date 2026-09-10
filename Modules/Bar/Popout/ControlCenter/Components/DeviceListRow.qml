pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Shared base for CC detail device-list rows (network, bluetooth, audio).
// Owns the connected-group geometry (active pill top / last pill bottom),
// the 3-state row color (active / hover / default), the active-hover
// overlay, and the row-level MouseArea which sits BEHIND the content (z: -1)
// so nested action icons receive their own hover/click events.
Rectangle {
    id: root

    // --- Public API ---
    property bool active: false
    property bool last: false
    property bool busy: false
    property bool interactable: true
    property string iconText: ""
    property string title: ""
    property string subtitle: ""
    // Extra inline spans rendered after the built-in subtitle text
    default property alias subtitleSpans: subtitleRow.data
    property alias trailingChildren: trailingSlot.data

    signal clicked

    // --- Layout & Geometry ---
    width: parent ? parent.width : 0
    height: 50 * Theming.paddingMultiplier
    radius: root.active ? height / 2 : Theming.radiusSm
    bottomLeftRadius: root.last ? height / 2 : radius
    bottomRightRadius: root.last ? height / 2 : radius
    color: root.active ? Theming.primaryContainer : Theming.withAlpha(Theming.surface, MatusConfig.appearance.layerTransparency)

    // Hover overlay (primary on inactive, primaryContainerOn on active)
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        bottomLeftRadius: root.bottomLeftRadius
        bottomRightRadius: root.bottomRightRadius
        visible: rowArea.containsMouse
        color: Theming.withAlpha(root.active ? Theming.primaryContainerOn : Theming.primary, Theming.opacityHover)

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theming.spacingMd
        anchors.rightMargin: Theming.spacingMd
        spacing: Theming.spacingSm

        MatusIcon {
            visible: root.iconText !== ""
            text: root.iconText
            color: root.active ? Theming.primaryContainerOn : Theming.surfaceOn
            font.pixelSize: Theming.iconSize
            Layout.alignment: Qt.AlignVCenter
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0

            Text {
                visible: root.title !== ""
                text: root.title
                color: root.active ? Theming.primaryContainerOn : Theming.surfaceOn
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.variableAxes: root.active ? Theming.fontAxesMedium : Theming.fontAxesRegular
                Layout.fillWidth: true
                elide: Text.ElideRight
            }

            Row {
                id: subtitleRow

                spacing: Theming.spacing

                Text {
                    visible: root.subtitle !== ""
                    text: root.subtitle
                    color: root.busy ? Theming.primary : (root.active ? Theming.primaryContainerOn : Theming.surfaceVariantOn)
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeSmall
                }
            }
        }

        RowLayout {
            id: trailingSlot

            Layout.alignment: Qt.AlignVCenter
            spacing: Theming.spacingSm

            MaterialLoadingIndicator {
                visible: root.busy
                loading: root.busy
                implicitSize: 26
                Layout.alignment: Qt.AlignVCenter
            }

            MatusIcon {
                visible: root.active && !root.busy
                text: "check_circle"
                color: Theming.primaryContainerOn
                font.pixelSize: Theming.iconSizeSm
                Layout.alignment: Qt.AlignVCenter
            }
        }
    }

    // Row click handling sits behind the content (z: -1)
    MouseArea {
        id: rowArea

        z: -1
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.interactable ? Qt.PointingHandCursor : Qt.ArrowCursor
        enabled: root.interactable
        onClicked: function (mouse) {
            mouse.accepted = true;
            root.clicked();
        }
    }
}
