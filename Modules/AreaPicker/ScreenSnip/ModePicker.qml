pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Core
import qs.Components.Shapes
import qs.Components.Visual

// Bottom-center mode pill for the snip overlay: Region / Window / Fullscreen
// tabs, each with its key letter, dedicated shape, and trailing active indicator.
// Its own Overlay-layer window (one per screen, hosted by SnipOverlay) so its
// namespace falls under the shell blur catch-all. Slides up with a spatial
// overshoot when the overlay opens.
PanelWindow {
    id: root

    // --- Public API ---
    property bool shown: false
    property int currentMode: 0

    // --- Local State ---
    property bool mapGate: false
    readonly property bool pillShown: root.mapGate && root.shown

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
    visible: root.mapGate && (root.shown || slideAnim.running)
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    exclusiveZone: 0
    WlrLayershell.namespace: "matushell:snippicker"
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
        if (root.shown) {
            mapGateTimer.restart();
        } else {
            mapGateTimer.stop();
        }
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

    // Short 1-2 frame delay (~20ms) so SnipOverlay maps before ModePicker.
    Timer {
        id: mapGateTimer

        interval: 20
        onTriggered: root.mapGate = true
    }

    // Mode pill container
    Item {
        id: pill

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.pillShown ? Theming.spacingLg : -pill.implicitHeight - Theming.spacingLg
        implicitWidth: root.pillPadding * 2 + root.tabWidth * 3 + root.tabSpacing * 2
        implicitHeight: root.pillPadding * 2 + root.tabHeight

        Behavior on anchors.bottomMargin {
            NumberAnimation {
                id: slideAnim

                duration: Theming.motionDurationFastSpatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theming.motionCurveFastSpatial
                onRunningChanged: {
                    if (!running && !root.shown) {
                        root.mapGate = false;
                    }
                }
            }
        }

        // Dedicated background rectangle for base transparency and shadows
        Rectangle {
            anchors.fill: parent
            radius: Theming.radiusPill
            color: Theming.surfaceContainer
            opacity: MatusConfig.baseTransparency

            layer.enabled: MatusConfig.shadowsEnabled
            layer.smooth: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: Theming.modalShadowColor
                shadowOpacity: Theming.modalShadowOpacity
                shadowBlur: Theming.modalShadowBlur
            }
        }

        // Hover trailing layer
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
                NumberAnimation {
                    duration: Theming.motionDurationFastEffects
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveFastEffects
                }
            }
        }

        // Active trailing highlight indicator
        Rectangle {
            id: activePill

            x: Math.round(root.pillX(root.activeLead, root.activeFollow))
            y: root.pillPadding
            width: Math.round(root.pillWidth(root.activeLead, root.activeFollow))
            height: root.tabHeight
            radius: height / 2
            color: Theming.primaryContainer
        }

        // Mode tabs row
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

            // Dedicated shape cookie behind icon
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
                        NumberAnimation {
                            duration: Theming.motionDurationFastSpatial
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theming.motionCurveFastSpatial
                        }
                    }

                    Behavior on opacity {
                        NumberAnimation {
                            duration: Theming.motionDurationFastEffects
                        }
                    }
                }

                MatusIcon {
                    anchors.centerIn: parent
                    text: tab.iconName
                    color: tab.activeTab ? Theming.primaryContainerOn : (tab.isHovered ? Theming.surfaceOn : Theming.surfaceVariantOn)
                    font.pixelSize: Theming.iconSizeMd

                    Behavior on color {
                        ColorAnimation {
                            duration: Theming.plainDurationShort2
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
                    ColorAnimation {
                        duration: Theming.plainDurationShort2
                    }
                }
            }

            // Key shortcut chip
            Rectangle {
                Layout.leftMargin: Math.round(2 * Theming.spacingMultiplier)
                implicitWidth: Math.round(20 * Theming.paddingMultiplier)
                implicitHeight: Math.round(20 * Theming.paddingMultiplier)
                radius: Theming.radiusSm
                color: tab.activeTab ? Theming.mix(Theming.primaryContainerOn, Theming.primaryContainer, 0.82) : Theming.surfaceContainerHighest

                Behavior on color {
                    ColorAnimation {
                        duration: Theming.plainDurationShort2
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
