pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Components.Animations
import qs.Components.Shapes
import qs.Components.Visual

// Bottom-center mode pill for the area picker: Region / Window / Fullscreen
// tabs, each with its shortcut key, dedicated Material shape, and trailing active indicator.
PanelWindow {
    id: root

    // --- Public API ---
    property bool shown: false
    property int currentMode: 0
    property string windowNamespace: "matushell:snippicker"

    // --- Local State ---
    property bool mapGate: false
    readonly property bool pillShown: root.mapGate && root.shown
    readonly property bool active: root.mapGate && (root.shown || slideAnim.running)

    // --- Hover & Trailing State ---
    property int hoveredIndex: -1
    readonly property real hoverTargetIndex: root.hoveredIndex >= 0 ? root.hoveredIndex : root.currentMode

    // Dual-speed animated trailing indices
    property real activeLead: root.currentMode
    property real activeFollow: root.currentMode
    property real hoverLead: root.hoverTargetIndex
    property real hoverFollow: root.hoverTargetIndex

    // --- Layout & Geometry ---
    readonly property int tabWidth: Math.round(136 * Theming.paddingMultiplier)
    readonly property int tabHeight: Math.round(38 * Theming.paddingMultiplier)
    readonly property int tabSpacing: Math.round(6 * Theming.spacingMultiplier)
    readonly property int pillPadding: Math.round(5 * Theming.paddingMultiplier)

    // --- Signals ---
    signal modeSelected(int mode)

    // Calculate trailing pill x position
    function pillX(lead, follow) {
        return root.pillPadding + Math.min(lead, follow) * (root.tabWidth + root.tabSpacing);
    }

    // Calculate trailing pill width
    function pillWidth(lead, follow) {
        return Math.abs(lead - follow) * (root.tabWidth + root.tabSpacing) + root.tabWidth;
    }

    // --- Window Settings ---
    visible: root.active
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    WlrLayershell.namespace: root.windowNamespace
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors.bottom: true

    implicitWidth: pill.implicitWidth + Theming.spacingLg * 2
    implicitHeight: pill.implicitHeight + Theming.spacingLg * 2

    mask: Region {
        item: pill
    }

    onCurrentModeChanged: {
        activeLead = root.currentMode;
        activeFollow = root.currentMode;
    }

    onHoverTargetIndexChanged: {
        hoverLead = root.hoverTargetIndex;
        hoverFollow = root.hoverTargetIndex;
    }

    onShownChanged: {
        if (root.shown)
            mapGateTimer.restart();
        else
            mapGateTimer.stop();
    }

    // Trailing index transitions (lead races ahead at 100ms, follow lags at 300ms)
    Behavior on activeLead {
        NumberAnimation {
            duration: 100
            easing.type: Easing.OutSine
        }
    }

    Behavior on activeFollow {
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutSine
        }
    }

    Behavior on hoverLead {
        NumberAnimation {
            duration: 100
            easing.type: Easing.OutSine
        }
    }

    Behavior on hoverFollow {
        NumberAnimation {
            duration: 300
            easing.type: Easing.OutSine
        }
    }

    Timer {
        id: mapGateTimer

        interval: 35
        onTriggered: root.mapGate = true
    }

    // Main Floating Pill
    Rectangle {
        id: pill

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Theming.spacingLg

        implicitWidth: tabsRow.implicitWidth + root.pillPadding * 2
        implicitHeight: root.tabHeight + root.pillPadding * 2
        radius: implicitHeight / 2

        color: Theming.withAlpha(Theming.surfaceContainer, Theming.opacitySurfaceHigh)
        border.color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityBorder)
        border.width: 1

        opacity: root.pillShown ? 1 : 0
        scale: root.pillShown ? 1 : 0.85
        // Slide animation on open/close
        transform: Translate {
            id: slideAnim

            y: root.pillShown ? 0 : 30

            Behavior on y {
                MatusAnim {
                    type: MatusAnim.DefaultSpatial
                }
            }
        }

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }

        Behavior on scale {
            MatusAnim {
                type: MatusAnim.FastSpatial
            }
        }

        // Trailing Hover Indicator
        Rectangle {
            visible: root.hoveredIndex >= 0 && root.hoveredIndex !== root.currentMode
            x: root.pillX(root.hoverLead, root.hoverFollow)
            y: root.pillPadding
            width: root.pillWidth(root.hoverLead, root.hoverFollow)
            height: root.tabHeight
            radius: height / 2
            color: Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover)

            Behavior on visible {
                MatusAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        // Trailing Active Indicator
        Rectangle {
            x: root.pillX(root.activeLead, root.activeFollow)
            y: root.pillPadding
            width: root.pillWidth(root.activeLead, root.activeFollow)
            height: root.tabHeight
            radius: height / 2
            color: Theming.primaryContainer

            Behavior on color {
                MatusColorAnim {}
            }
        }

        RowLayout {
            id: tabsRow

            anchors.centerIn: parent
            spacing: root.tabSpacing

            ModeTab {
                mode: 0
                iconName: "crop"
                label: "Region"
                key: "R"
                shape: MaterialShape.Shape.Cookie4Sided
                activeTab: root.currentMode === 0
                onActivated: root.modeSelected(mode)
                onHoverChanged: function (isHov) {
                    if (isHov)
                        root.hoveredIndex = 0;
                    else if (root.hoveredIndex === 0)
                        root.hoveredIndex = -1;
                }
            }

            ModeTab {
                mode: 1
                iconName: "select_window"
                label: "Window"
                key: "W"
                shape: MaterialShape.Shape.Arch
                activeTab: root.currentMode === 1
                onActivated: root.modeSelected(mode)
                onHoverChanged: function (isHov) {
                    if (isHov)
                        root.hoveredIndex = 1;
                    else if (root.hoveredIndex === 1)
                        root.hoveredIndex = -1;
                }
            }

            ModeTab {
                mode: 2
                iconName: "fullscreen"
                label: "Fullscreen"
                key: "F"
                shape: MaterialShape.Shape.VerySunny
                activeTab: root.currentMode === 2
                onActivated: root.modeSelected(mode)
                onHoverChanged: function (isHov) {
                    if (isHov)
                        root.hoveredIndex = 2;
                    else if (root.hoveredIndex === 2)
                        root.hoveredIndex = -1;
                }
            }
        }
    }

    component ModeTab: Item {
        id: tab

        property int mode: 0
        property string iconName: ""
        property string label: ""
        property string key: ""
        property int shape: MaterialShape.Shape.Circle
        property bool activeTab: false
        readonly property bool isHovered: tabMa.containsMouse

        signal activated
        signal hoverChanged(bool hovered)

        width: root.tabWidth
        height: root.tabHeight

        onIsHoveredChanged: tab.hoverChanged(tab.isHovered)

        RowLayout {
            anchors.centerIn: parent
            spacing: Theming.spacingSm

            Item {
                implicitWidth: Math.round(24 * Theming.paddingMultiplier)
                implicitHeight: Math.round(24 * Theming.paddingMultiplier)

                MaterialShape {
                    anchors.centerIn: parent
                    implicitSize: parent.width
                    shape: tab.shape
                    scale: tab.activeTab ? 1.0 : 0.0
                    color: Theming.primaryContainerOn
                    opacity: tab.activeTab ? 0.18 : 0.0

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
                    text: tab.iconName
                    font.pixelSize: Theming.iconSizeSm
                    color: tab.activeTab ? Theming.primaryContainerOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityMedium)

                    Behavior on color {
                        MatusColorAnim {}
                    }
                }
            }

            Text {
                text: tab.label
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeSmall
                font.weight: tab.activeTab ? Font.DemiBold : Font.Normal
                color: tab.activeTab ? Theming.primaryContainerOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityMedium)

                Behavior on color {
                    MatusColorAnim {}
                }
            }

            Rectangle {
                implicitWidth: Math.round(18 * Theming.paddingMultiplier)
                implicitHeight: Math.round(18 * Theming.paddingMultiplier)
                radius: Math.round(4 * Theming.radiusMultiplier)
                color: tab.activeTab ? Theming.withAlpha(Theming.primaryContainerOn, 0.15) : Theming.withAlpha(Theming.surfaceOn, 0.08)

                Text {
                    anchors.centerIn: parent
                    text: tab.key
                    font.family: Theming.fontFamilyMono
                    font.pixelSize: Theming.fontSizeSmallest
                    font.weight: Font.DemiBold
                    color: tab.activeTab ? Theming.primaryContainerOn : Theming.withAlpha(Theming.surfaceOn, Theming.opacityMedium)
                }
            }
        }

        MouseArea {
            id: tabMa

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: tab.activated()
        }
    }
}
