pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Per-screen color picker overlay window.
// Displays a freeze-frame background with a real-time GPU shader magnifier loupe.
// Clicking samples the exact pixel at cursor location and sends it to the Go daemon.
PanelWindow {
    id: root

    // --- Public API ---
    property var host: null

    // --- Local State ---
    readonly property var monitor: Hyprland.monitorFor(root.screen)
    readonly property string monitorName: root.monitor ? root.monitor.name : ""
    readonly property real monitorScale: root.monitor ? root.monitor.scale : 1
    readonly property real loupeSize: Math.round(152 * Theming.paddingMultiplier)
    readonly property real zoomFactor: 10
    readonly property real loupeHalf: root.loupeSize / 2
    readonly property real edgeMargin: 16 * Theming.paddingMultiplier
    readonly property real badgeTotalHeight: badge.implicitHeight + 10 * Theming.spacingMultiplier
    readonly property real totalClusterHeight: root.loupeSize + root.badgeTotalHeight
    readonly property bool flipBelow: (inputArea.mouseY - root.totalClusterHeight - root.edgeMargin) < 0
    readonly property real clusterX: Math.max(root.edgeMargin, Math.min(root.width - root.loupeSize - root.edgeMargin, inputArea.mouseX - root.loupeHalf))
    readonly property real clusterY: root.flipBelow ? Math.min(root.height - root.totalClusterHeight - root.edgeMargin, inputArea.mouseY + 28 * Theming.paddingMultiplier) : Math.max(root.edgeMargin, inputArea.mouseY - root.totalClusterHeight - 12 * Theming.paddingMultiplier)

    // --- Signals ---
    signal confirmed(var screenItem, string monitorName, int pixelX, int pixelY)
    signal cancelled

    // --- Window Settings ---
    visible: root.host !== null && root.host.isOpen
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.namespace: "matushell:colorpicker"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: root.visible && !(root.host !== null && root.host.closing) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    mask: root.host !== null && root.host.closing ? emptyRegion : null

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    onVisibleChanged: {
        if (root.visible) {
            fadeRoot.forceActiveFocus();
            if (freezeFrameItem.hasContent)
                screenTexSource.scheduleUpdate();
        }
    }

    Region {
        id: emptyRegion
    }

    // Fade wrapper for smooth open/close animation
    Item {
        id: fadeRoot

        anchors.fill: parent
        focus: true
        opacity: (root.host !== null && root.host.isOpen && freezeFrameItem.hasContent && !root.host.closing) ? 1 : 0

        Keys.onPressed: function (event) {
            if (event.key === Qt.Key_Escape) {
                root.cancelled();
                event.accepted = true;
            }
        }

        Behavior on opacity {
            MatusAnim {
                type: MatusAnim.FastEffects
            }
        }

        // Frozen frame background
        ScreencopyView {
            id: freezeFrameItem

            anchors.fill: parent
            captureSource: (root.host !== null && root.host.isOpen) ? root.screen : null
            live: false

            onHasContentChanged: {
                if (hasContent)
                    screenTexSource.scheduleUpdate();
            }
        }

        // Texture grab for loupe fragment shader pass
        ShaderEffectSource {
            id: screenTexSource

            sourceItem: freezeFrameItem
            recursive: false
            live: false
            smooth: false
        }

        // Dim overlay to make the loupe pop
        Rectangle {
            anchors.fill: parent
            color: Theming.withAlpha(Theming.scrim, 0.3)
        }

        // Vertical crosshair aim line
        Rectangle {
            z: 9990
            visible: inputArea.containsMouse && (root.host === null || !root.host.closing)
            opacity: 0.3
            x: inputArea.mouseX
            y: 0
            width: 1
            height: root.height
            color: Theming.primary
        }

        // Horizontal crosshair aim line
        Rectangle {
            z: 9990
            visible: inputArea.containsMouse && (root.host === null || !root.host.closing)
            opacity: 0.3
            x: 0
            y: inputArea.mouseY
            width: root.width
            height: 1
            color: Theming.primary
        }

        // Magnifier Loupe Container (GPU Loupe Shader + M3 Info Badge)
        Item {
            id: loupeContainer

            z: 9995
            visible: inputArea.containsMouse && (root.host === null || !root.host.closing)
            width: root.loupeSize
            height: root.totalClusterHeight
            x: root.clusterX
            y: root.clusterY

            // Circular Magnifier Loupe Shader
            Item {
                id: loupeItem

                width: root.loupeSize
                height: root.loupeSize
                anchors.horizontalCenter: parent.horizontalCenter

                ShaderEffect {
                    id: loupeShader

                    property variant sourceTex: screenTexSource
                    property real loupeRadius: root.loupeHalf
                    property real zoomFactor: root.zoomFactor
                    property real ringWidth: 2 * Theming.paddingMultiplier
                    property vector2d screenResolution: Qt.vector2d(root.width, root.height)
                    property vector2d cursorPos: Qt.vector2d(inputArea.mouseX, inputArea.mouseY)
                    property color primaryColor: Theming.primary
                    property color reticleColor: "#ffffff"
                    property color outlineColor: Theming.outline

                    anchors.fill: parent
                    blending: true
                    fragmentShader: Qt.resolvedUrl("../../../Shaders/qsb/loupe.frag.qsb")

                    onStatusChanged: {
                        if (status === ShaderEffect.Error)
                            MatusLogger.error("Pick", "Loupe shader error: " + log);
                    }
                }
            }

            // Material 3 Floating Info Pill below (or above) the loupe
            Rectangle {
                id: badge

                anchors.top: loupeItem.bottom
                anchors.topMargin: 10 * Theming.spacingMultiplier
                anchors.horizontalCenter: loupeItem.horizontalCenter
                implicitWidth: badgeContent.implicitWidth + 24 * Theming.paddingMultiplier
                implicitHeight: Math.max(34 * Theming.paddingMultiplier, badgeContent.implicitHeight + 10 * Theming.paddingMultiplier)
                radius: Theming.radiusPill
                color: Theming.primaryContainer

                RowLayout {
                    id: badgeContent

                    anchors.centerIn: parent
                    spacing: 8 * Theming.spacingMultiplier

                    // Leading colorize icon in primary container circle
                    Rectangle {
                        implicitWidth: 22 * Theming.paddingMultiplier
                        implicitHeight: 22 * Theming.paddingMultiplier
                        radius: width / 2
                        color: Theming.primary

                        MatusIcon {
                            anchors.centerIn: parent
                            text: "colorize"
                            font.pixelSize: 13 * Theming.fontMultiplier
                            color: Theming.primaryOn
                        }
                    }

                    // Coordinates display
                    Text {
                        text: Math.round(inputArea.mouseX * root.monitorScale) + ", " + Math.round(inputArea.mouseY * root.monitorScale)
                        font.family: Theming.fontFamilyMono
                        font.pixelSize: 12 * Theming.fontMultiplier
                        font.weight: Font.DemiBold
                        color: Theming.primaryContainerOn
                    }

                    // Subtle separator dot
                    Rectangle {
                        implicitWidth: 3
                        implicitHeight: 3
                        radius: 1.5
                        color: Theming.primaryContainerOn
                        Layout.alignment: Qt.AlignVCenter
                    }

                    // Action hint
                    Text {
                        text: "Click to copy"
                        font.family: Theming.fontFamily
                        font.pixelSize: 11 * Theming.fontMultiplier
                        font.weight: Font.Medium
                        color: Theming.primaryContainerOn
                    }
                }
            }
        }

        // Fullscreen Mouse Input Area
        MouseArea {
            id: inputArea

            anchors.fill: parent
            hoverEnabled: true
            enabled: root.host !== null && !root.host.closing && freezeFrameItem.hasContent
            cursorShape: Qt.CrossCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton

            onPressed: function (mouse) {
                if (mouse.button === Qt.RightButton) {
                    root.cancelled();
                    return;
                }

                if (mouse.button === Qt.LeftButton) {
                    const scale = root.monitorScale;
                    const pixelX = Math.max(0, Math.round(mouse.x * scale));
                    const pixelY = Math.max(0, Math.round(mouse.y * scale));
                    root.confirmed(root.screen, root.monitorName, pixelX, pixelY);
                }
            }
        }
    }
}
