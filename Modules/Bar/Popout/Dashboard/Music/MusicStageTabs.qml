pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Segmented stage header tabs for the Dashboard music view: Visualiser /
// Lyrics / Settings with dual-speed trailing pill indicators (shared
// curveGlide token, same motion as DashboardNav) and M3 shape-backed tab
// icons. Lives outside the stage card as its own pill strip.
Item {
    id: root

    // --- Public API ---
    property bool isOpen: false
    property int activeTab: 0

    // --- Local State ---
    readonly property var tabs: [
        {
            "icon": "graphic_eq",
            "title": "Visualiser",
            "shape": MaterialShape.Shape.Cookie4Sided
        },
        {
            "icon": "lyrics",
            "title": "Lyrics",
            "shape": MaterialShape.Shape.Cookie6Sided
        },
        {
            "icon": "settings",
            "title": "Settings",
            "shape": MaterialShape.Shape.Gem
        }
    ]
    readonly property int pillPadding: Math.round(4 * Theming.paddingMultiplier)
    readonly property int tabHeight: Math.round(36 * Theming.paddingMultiplier)
    readonly property int tabSpacing: Math.round(4 * Theming.spacingMultiplier)
    readonly property real tabWidth: Math.max(1, (root.width - root.pillPadding * 2 - root.tabSpacing * (root.tabs.length - 1)) / root.tabs.length)

    // --- Hover & Trailing State ---
    property int hoveredIndex: -1
    readonly property real hoverTargetIndex: root.hoveredIndex >= 0 ? root.hoveredIndex : root.activeTab

    property real activeLead: root.activeTab
    property real activeFollow: root.activeTab
    property real hoverLead: root.hoverTargetIndex
    property real hoverFollow: root.hoverTargetIndex

    // --- Signals ---
    signal tabSelected(int tab)

    // --- Functions ---
    function pillX(lead, follow) {
        return root.pillPadding + Math.min(lead, follow) * (root.tabWidth + root.tabSpacing);
    }

    function pillWidth(lead, follow) {
        return Math.abs(lead - follow) * (root.tabWidth + root.tabSpacing) + root.tabWidth;
    }

    implicitHeight: root.tabHeight + root.pillPadding * 2

    onActiveTabChanged: {
        activeLead = root.activeTab;
        activeFollow = root.activeTab;
    }

    onHoverTargetIndexChanged: {
        hoverLead = root.hoverTargetIndex;
        hoverFollow = root.hoverTargetIndex;
    }

    // Slide-in from the bottom on open (strip sits under the stage card)
    transform: Translate {
        id: headerSlide
    }

    // Dual-speed trailing glide: shared curveGlide token, same indicator
    // motion as DashboardNav
    Behavior on activeLead {
        NumberAnimation {
            duration: MatusMotion.durationShort2
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveGlide
        }
    }

    Behavior on activeFollow {
        NumberAnimation {
            duration: MatusMotion.durationMedium2
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveGlide
        }
    }

    Behavior on hoverLead {
        NumberAnimation {
            duration: MatusMotion.durationShort2
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveGlide
        }
    }

    Behavior on hoverFollow {
        NumberAnimation {
            duration: MatusMotion.durationMedium2
            easing.type: Easing.BezierSpline
            easing.bezierCurve: MatusMotion.curveGlide
        }
    }

    RevealAnim {
        target: root
        trigger: root.isOpen
        slide: headerSlide
        vertical: true
        offset: Math.round(18 * Theming.paddingMultiplier)
        delayBase: 40
    }

    Rectangle {
        anchors.fill: parent
        radius: Theming.radiusPill
        color: Theming.primaryContainer
    }

    // Hover trailing pill
    Rectangle {
        id: hoverPill

        x: Math.round(root.pillX(root.hoverLead, root.hoverFollow))
        y: root.pillPadding
        width: Math.round(root.pillWidth(root.hoverLead, root.hoverFollow))
        height: root.tabHeight
        radius: height / 2
        color: Theming.withAlpha(Theming.primary, Theming.opacityPress)
        opacity: root.hoveredIndex >= 0 ? 1 : 0

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    // Active trailing pill
    Rectangle {
        id: activePill

        x: Math.round(root.pillX(root.activeLead, root.activeFollow))
        y: root.pillPadding
        width: Math.round(root.pillWidth(root.activeLead, root.activeFollow))
        height: root.tabHeight
        radius: height / 2
        color: Theming.primary
    }

    // Tabs Row
    Row {
        x: root.pillPadding
        y: root.pillPadding
        spacing: root.tabSpacing

        Repeater {
            model: root.tabs

            Item {
                id: tabItem

                required property int index
                required property var modelData
                readonly property bool isActive: root.activeTab === tabItem.index
                readonly property bool isHovered: tabMa.containsMouse

                width: root.tabWidth
                height: root.tabHeight

                RowLayout {
                    anchors.centerIn: parent
                    spacing: Math.round(6 * Theming.spacingMultiplier)

                    // Icon container with animated Material shape backdrop
                    Item {
                        implicitWidth: Math.round(24 * Theming.paddingMultiplier)
                        implicitHeight: Math.round(24 * Theming.paddingMultiplier)

                        MaterialShape {
                            anchors.centerIn: parent
                            implicitSize: parent.width
                            shape: tabItem.modelData.shape
                            scale: tabItem.isActive ? 1.0 : 0.0
                            color: Theming.primaryOn
                            opacity: tabItem.isActive ? 0.22 : 0.0

                            Behavior on scale {
                                MatusAnim {
                                    type: MatusAnim.FastSpatial
                                }
                            }

                            Behavior on opacity {
                                MatusAnim {
                                    type: MatusAnim.FastEffects
                                }
                            }
                        }

                        MatusIcon {
                            anchors.centerIn: parent
                            text: tabItem.modelData.icon
                            color: tabItem.isActive ? Theming.primaryOn : (tabItem.isHovered ? Theming.surfaceOn : Theming.surfaceVariantOn)
                            font.pixelSize: Theming.iconSizeSm

                            Behavior on color {
                                MatusColorAnim {
                                    type: MatusAnim.FastEffects
                                }
                            }
                        }
                    }

                    MatusText {
                        text: tabItem.modelData.title
                        color: tabItem.isActive ? Theming.primaryOn : (tabItem.isHovered ? Theming.surfaceOn : Theming.primaryContainerOn)
                        size: Theming.fontSizeSmall
                        weight: tabItem.isActive ? MatusText.Weight.DemiBold : MatusText.Weight.Medium

                        Behavior on color {
                            MatusColorAnim {
                                type: MatusAnim.FastEffects
                            }
                        }
                    }
                }

                MouseArea {
                    id: tabMa

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: root.hoveredIndex = tabItem.index
                    onExited: {
                        if (root.hoveredIndex === tabItem.index)
                            root.hoveredIndex = -1;
                    }
                    onClicked: root.tabSelected(tabItem.index)
                }
            }
        }
    }
}
