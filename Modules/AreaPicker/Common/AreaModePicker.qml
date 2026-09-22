pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Components.Animations
import qs.Components.Buttons
import qs.Components.Shapes
import qs.Components.Visual

// Bottom-center mode pill for the area picker: Region / Window / Fullscreen
// tabs, each with its shortcut key, dedicated Material shape, and trailing active indicator.
PanelWindow {
    id: root

    // --- Public API ---
    property bool shown: false
    property int currentMode: 0
    // 0 = Screenshot (ScreenSnip), 1 = Screen Recording (ScreenRecorder), 2 = Color Picker (ColorPicker)
    property int activeTool: 0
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
    // A different tool was picked in the FAB menu; the host overlay owns the
    // close-then-deferred-reopen handoff
    signal switchRequested(int targetTool, int mode)

    function pillX(lead, follow) {
        return root.pillPadding + Math.min(lead, follow) * (root.tabWidth + root.tabSpacing);
    }

    function pillWidth(lead, follow) {
        return Math.abs(lead - follow) * (root.tabWidth + root.tabSpacing) + root.tabWidth;
    }

    // Unmap immediately, skipping the slide-out — used on tool switch so the
    // closing picker (and its fading FAB menu) never bakes into the other
    // tool's capture
    function closeInstant() {
        root.mapGate = false;
        fabMenu.expanded = false;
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

    // Expand implicit bounds to ensure the Wayland surface has enough room
    implicitWidth: mainContent.implicitWidth + Theming.spacingLg * 2
    implicitHeight: mainContent.implicitHeight + Theming.spacingLg * 2

    // Pass the single unified wrapper item to the mask
    mask: Region {
        item: mainContent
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
        else {
            mapGateTimer.stop();
            fabMenu.expanded = false; // Auto-close menu when hiding
        }
    }

    // Menu is transient: picking a mode tab dismisses it
    onModeSelected: fabMenu.expanded = false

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

        interval: 20
        onTriggered: root.mapGate = true
    }

    // --- Unified Content Wrapper ---
    Item {
        id: mainContent

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        // Animate the entire wrapper up and down
        anchors.bottomMargin: root.pillShown ? Theming.spacingLg : -implicitHeight - Theming.spacingLg

        // Pill row + FAB next to it. The FAB menu floats as an overlay pinned
        // to the FAB's right edge (fab-sized component), so the picker reserves
        // the stack's height above the row; the stack grows leftward over the
        // pill, staying inside the mask
        // Width also covers the grown menu (right-pinned at the FAB, growing
        // leftward over the pill) for extreme padding/font multiplier ratios
        implicitWidth: Math.max(pill.implicitWidth + Theming.spacingLg + fabMenu.implicitWidth, fabMenu.menuWidth)
        implicitHeight: fabMenu.implicitHeight + Theming.spacingLg + fabMenu.menuHeight

        Behavior on anchors.bottomMargin {
            MatusAnim {
                id: slideAnim

                type: MatusAnim.FastSpatial
                onRunningChanged: {
                    if (!running && !root.shown)
                        root.mapGate = false;
                }
            }
        }

        // --- Main Layout (Mode Pill + FAB Menu) ---
        // Row sizes to the tallest child; pill and FAB center against it
        Item {
            id: layoutContainer

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            implicitHeight: Math.max(pill.implicitHeight, fabMenu.implicitHeight)

            // Picker Mode Pill
            Item {
                id: pill

                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: implicitWidth
                height: implicitHeight
                implicitWidth: root.pillPadding * 2 + root.tabWidth * 3 + root.tabSpacing * 2
                implicitHeight: root.pillPadding * 2 + root.tabHeight

                Rectangle {
                    anchors.fill: parent
                    radius: Theming.radiusPill
                    color: Theming.surfaceContainer
                    opacity: MatusConfig.appearance.baseTransparency
                }

                Rectangle {
                    id: hoverPill

                    x: Math.round(root.pillX(root.hoverLead, root.hoverFollow))
                    y: root.pillPadding
                    width: Math.round(root.pillWidth(root.hoverLead, root.hoverFollow))
                    height: root.tabHeight
                    radius: height / 2
                    color: Theming.withAlpha(Theming.primary, 0.12)
                    opacity: root.hoveredIndex >= 0 ? 1 : 0

                    Behavior on opacity {
                        MatusAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }

                Rectangle {
                    id: activePill

                    x: Math.round(root.pillX(root.activeLead, root.activeFollow))
                    y: root.pillPadding
                    width: Math.round(root.pillWidth(root.activeLead, root.activeFollow))
                    height: root.tabHeight
                    radius: height / 2
                    color: Theming.primaryContainer
                }

                Row {
                    id: tabRow

                    x: root.pillPadding
                    y: root.pillPadding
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
                            root.hoveredIndex = isHov ? 0 : (root.hoveredIndex === 0 ? -1 : root.hoveredIndex);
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
                            root.hoveredIndex = isHov ? 1 : (root.hoveredIndex === 1 ? -1 : root.hoveredIndex);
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
                            root.hoveredIndex = isHov ? 2 : (root.hoveredIndex === 2 ? -1 : root.hoveredIndex);
                        }
                    }
                }
            }

            // Screenshot / Recording tool switcher (menu floats above,
            // right-pinned to the FAB's right edge; FAB sits directly next to
            // the mode pill)
            MatusFabMenu {
                id: fabMenu

                anchors.left: pill.right
                anchors.leftMargin: Theming.spacingLg
                anchors.verticalCenter: parent.verticalCenter
                fabSize: Math.round(56 * Theming.paddingMultiplier)
                itemHeight: Math.round(46 * Theming.paddingMultiplier)
                buttonSize: MatusButton.Size.L
                restShape: MaterialShape.Shape.Circle // rest on circle to fit pill more
                morphShape: MaterialShape.Shape.Square

                model: [
                    {
                        icon: "photo_camera",
                        label: "Screenshot"
                    },
                    {
                        icon: "videocam",
                        label: "Screen Recording"
                    },
                    {
                        icon: "colorize",
                        label: "Color Picker"
                    }
                ]

                onSelected: function (index) {
                    // Session already open in this tool: switching is a no-op
                    if (index !== root.activeTool)
                        root.switchRequested(index, root.currentMode);
                }
            }
        }
    }

    // --- Components ---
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
                    color: tab.activeTab ? Theming.primaryContainerOn : (tab.isHovered ? Theming.surfaceOn : Theming.surfaceVariantOn)
                    font.pixelSize: Theming.iconSizeMd

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }
            }

            Text {
                text: tab.label
                color: tab.activeTab ? Theming.primaryContainerOn : (tab.isHovered ? Theming.surfaceOn : Theming.surfaceVariantOn)
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.weight: tab.activeTab ? Font.DemiBold : Font.Medium
                font.variableAxes: tab.activeTab ? Theming.fontAxesDemiBold : Theming.fontAxesMedium

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }
            }

            Rectangle {
                Layout.leftMargin: Math.round(2 * Theming.spacingMultiplier)
                implicitWidth: Math.round(20 * Theming.paddingMultiplier)
                implicitHeight: Math.round(20 * Theming.paddingMultiplier)
                radius: Theming.radiusSm
                color: tab.activeTab ? Theming.mix(Theming.primaryContainerOn, Theming.primaryContainer, 0.82) : Theming.surfaceContainerHighest

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: tab.key
                    color: tab.activeTab ? Theming.primaryContainer : Theming.surfaceVariantOn
                    font.family: Theming.fontFamilyMono
                    font.pixelSize: Theming.fontSizeSmaller
                    font.weight: Font.Bold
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
