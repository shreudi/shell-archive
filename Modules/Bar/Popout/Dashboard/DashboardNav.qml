pragma ComponentBehavior: Bound

import QtQuick
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Vertical navigation rail for the dashboard: single-select icon list with a
// rounded-square highlight on the active destination. Emits navigate(index);
// the parent view owns the active-index state.
Rectangle {
    id: root

    // --- Public API ---
    property int activeIndex: 0

    // --- Layout & Geometry ---
    readonly property int itemSize: Math.round(40 * Theming.paddingMultiplier)
    // One icon per dashboard view, top to bottom
    readonly property var icons: ["calendar_month", "event", "edit_note", "menu_book", "translate"]

    signal navigate(int index)

    implicitWidth: itemSize + Math.round(12 * Theming.paddingMultiplier) * 2
    implicitHeight: icons.length * itemSize + (icons.length - 1) * Theming.spacingMd
    radius: Theming.radiusLg
    color: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency)

    // Destination icons
    Column {
        anchors.centerIn: parent
        spacing: Theming.spacingMd

        Repeater {
            model: root.icons

            delegate: Item {
                id: navItem

                required property int index
                required property string modelData

                readonly property bool isActive: root.activeIndex === index
                readonly property real stateOpacity: itemMa.containsPress ? Theming.opacityPress : itemMa.containsMouse ? Theming.opacityHover : 0

                width: root.itemSize
                height: root.itemSize

                // Selection / hover highlight
                Rectangle {
                    anchors.fill: parent
                    radius: Theming.radiusMd
                    color: navItem.isActive ? Theming.primaryContainer : Theming.withAlpha(Theming.surfaceOn, navItem.stateOpacity)

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }

                MatusIcon {
                    anchors.fill: parent
                    horizontalAlignment: Text.AlignHCenter
                    verticalAlignment: Text.AlignVCenter
                    text: navItem.modelData
                    color: navItem.isActive ? Theming.primaryContainerOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityHint)
                    font.pixelSize: Theming.iconSizeLg

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }

                MouseArea {
                    id: itemMa

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.navigate(navItem.index)
                }
            }
        }
    }
}
