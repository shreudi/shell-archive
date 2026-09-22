pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Components.Animations
import qs.Components.Visual

// Per-screen color picker overlay window.
// Displays a freeze-frame background with a real-time GPU-accelerated magnifier loupe.
// Clicking samples the exact pixel at cursor location and sends it to the Go daemon.
PanelWindow {
    id: root

    // --- Public API ---
    property var host: null

    // --- Local State ---
    readonly property var monitor: Hyprland.monitorFor(root.screen)
    readonly property string monitorName: root.monitor ? root.monitor.name : ""
    readonly property real monitorScale: root.monitor ? root.monitor.scale : 1
    readonly property real loupeSize: 130 * Theming.paddingMultiplier
    readonly property real zoomFactor: 8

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
        if (root.visible)
            fadeRoot.forceActiveFocus();
    }

    Region {
        id: emptyRegion
    }

    // Fade wrapper for smooth open/close animation
    Item {
        id: fadeRoot

        anchors.fill: parent
        focus: true
        opacity: root.host !== null && root.host.closing ? 0 : 1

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
        }

        // Dim overlay to make the loupe pop
        Rectangle {
            anchors.fill: parent
            color: Theming.withAlpha(Theming.background, 0.25)
        }

        // Vertical crosshair aim line
        Rectangle {
            z: 9990
            visible: inputArea.containsMouse && (root.host === null || !root.host.closing)
            opacity: 0.3
            x: inputArea.mouseX
            width: 1
            color: Theming.primary
            anchors.top: parent.top
            anchors.bottom: parent.bottom
        }

        // Horizontal crosshair aim line
        Rectangle {
            z: 9990
            visible: inputArea.containsMouse && (root.host === null || !root.host.closing)
            opacity: 0.3
            y: inputArea.mouseY
            height: 1
            color: Theming.primary
            anchors.left: parent.left
            anchors.right: parent.right
        }

        // Magnifier Loupe Container
        Item {
            id: loupeContainer

            z: 9995
            visible: inputArea.containsMouse && (root.host === null || !root.host.closing)
            width: root.loupeSize
            height: root.loupeSize + badge.height + 8

            // Position loupe offset from cursor, flipping if near screen edges
            x: Math.min(root.width - width - 16, Math.max(16, inputArea.mouseX - width / 2))
            y: (inputArea.mouseY - height - 20 < 16) ? Math.min(root.height - height - 16, inputArea.mouseY + 28) : (inputArea.mouseY - height - 20)

            // Circular Magnifier Glass
            Rectangle {
                id: loupeCircle

                width: root.loupeSize
                height: root.loupeSize
                radius: width / 2
                color: Theming.surfaceContainerLowest
                border.width: Math.round(3 * Theming.paddingMultiplier)
                border.color: Theming.primary
                clip: true

                // Scaled ScreencopyView centered on cursor
                ScreencopyView {
                    id: zoomView

                    captureSource: (root.host !== null && root.host.isOpen) ? root.screen : null
                    live: false
                    width: root.width * root.zoomFactor
                    height: root.height * root.zoomFactor
                    x: loupeCircle.width / 2 - inputArea.mouseX * root.zoomFactor
                    y: loupeCircle.height / 2 - inputArea.mouseY * root.zoomFactor
                }

                // Crosshair Guide Inside Loupe (horizontal)
                Rectangle {
                    anchors.centerIn: parent
                    width: parent.width
                    height: 1
                    color: Theming.withAlpha(Theming.primary, 0.5)
                }

                // Crosshair Guide Inside Loupe (vertical)
                Rectangle {
                    anchors.centerIn: parent
                    width: 1
                    height: parent.height
                    color: Theming.withAlpha(Theming.primary, 0.5)
                }

                // Center Pixel Reticle Box
                Rectangle {
                    anchors.centerIn: parent
                    width: root.zoomFactor
                    height: root.zoomFactor
                    color: "transparent"
                    border.width: 1
                    border.color: "#ffffff"

                    Rectangle {
                        anchors.fill: parent
                        anchors.margins: -1
                        color: "transparent"
                        border.width: 1
                        border.color: "#000000"
                    }
                }
            }

            // Click hint badge below the loupe
            Rectangle {
                id: badge

                anchors.top: loupeCircle.bottom
                anchors.topMargin: 8
                anchors.horizontalCenter: loupeCircle.horizontalCenter
                height: 24 * Theming.paddingMultiplier
                width: badgeContent.implicitWidth + 16 * Theming.paddingMultiplier
                radius: height / 2
                color: Theming.primary
                border.width: 1
                border.color: Theming.outline

                Row {
                    id: badgeContent

                    anchors.centerIn: parent
                    spacing: 4 * Theming.spacingMultiplier

                    MatusIcon {
                        text: "colorize"
                        font.pixelSize: Theming.iconSizeSm
                        color: Theming.onPrimary
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Text {
                        text: "Click to copy"
                        font.pixelSize: 11 * Theming.fontMultiplier
                        font.weight: Font.DemiBold
                        color: Theming.onPrimary
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }
        }

        // Fullscreen Mouse Input Area
        MouseArea {
            id: inputArea

            anchors.fill: parent
            hoverEnabled: true
            enabled: root.host === null || !root.host.closing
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
