pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// Expanding floating power menu for the lockscreen: starts as a single circle,
// morphs into a full power options row on click, with MultiEffect blurred shadow and clipped content.
Item {
    id: root

    // --- Public API ---
    property bool anyHolding: false

    // --- Local State ---
    property bool expanded: false
    readonly property real buttonSize: Math.round(44 * Theming.paddingMultiplier)
    readonly property real rowHeight: Math.round(52 * Theming.paddingMultiplier)

    // --- Signals ---
    signal focusRequested

    // --- Functions ---
    function toggle() {
        root.expanded = !root.expanded
        root.focusRequested()
    }

    // --- Layout & Geometry ---
    implicitHeight: root.rowHeight
    implicitWidth: root.expanded ? contentRow.implicitWidth + Math.round(8 * Theming.paddingMultiplier) : root.rowHeight
    height: implicitHeight
    width: implicitWidth

    Behavior on implicitWidth {
        MatusAnim {
            id: menuWidthAnim

            type: MatusAnim.FastSpatial
        }
    }

    // Frosted glass background pill with MultiEffect shadow (RectangularShadow fills behind translucent glass and darkens it)
    Rectangle {
        id: bgRect

        readonly property real baseAlpha: (MatusConfig.configLoaded ? MatusConfig.lockscreen.elementTransparency : 88) / 100

        anchors.fill: parent
        radius: height / 2
        color: Theming.withAlpha(Theming.surfaceContainerHigh, hoverMA.containsMouse || root.expanded ? Math.min(1.0, bgRect.baseAlpha + 0.04) : bgRect.baseAlpha)

        layer.enabled: root.visible && MatusConfig.appearance.shadowsEnabled
        layer.smooth: true
        layer.effect: MultiEffect {
            shadowEnabled: MatusConfig.appearance.shadowsEnabled
            blurMax: Theming.shellShadowBlurMax
            shadowColor: Theming.shellShadowColor
            shadowOpacity: Theming.shellShadowOpacity
        }

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }
    }

    MouseArea {
        id: hoverMA

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    // Content container clipped to the animated pill geometry
    Item {
        id: contentWrapper

        anchors.fill: parent
        clip: true

        RowLayout {
            id: contentRow

            anchors.verticalCenter: parent.verticalCenter
            anchors.right: parent.right
            anchors.rightMargin: Math.round(4 * Theming.paddingMultiplier)
            spacing: Math.round(6 * Theming.spacingMultiplier)

            // Expanded actions (Suspend, Reboot, Poweroff)
            RowLayout {
                spacing: Math.round(6 * Theming.spacingMultiplier)
                visible: opacity > 0
                opacity: root.expanded ? 1 : 0
                scale: root.expanded ? 1 : 0.8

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

                // Poweroff (Hold to confirm)
                LockPowerButton {
                    implicitWidth: root.buttonSize
                    implicitHeight: root.buttonSize
                    iconText: "power_settings_new"
                    hoverColor: Theming.error
                    requireHold: true
                    onTriggered: {
                        MatusLogger.log("Lock", "Executing poweroff")
                        MatusDaemonService.send("session_action", {
                            "sessionAction": "poweroff"
                        })
                    }
                    onFocusRequested: root.focusRequested()
                    onHoldStarted: root.anyHolding = true
                    onHoldCancelled: root.anyHolding = false
                }

                // Reboot (Hold to confirm)
                LockPowerButton {
                    implicitWidth: root.buttonSize
                    implicitHeight: root.buttonSize
                    iconText: "restart_alt"
                    hoverColor: Theming.error
                    requireHold: true
                    onTriggered: {
                        MatusLogger.log("Lock", "Executing reboot")
                        MatusDaemonService.send("session_action", {
                            "sessionAction": "reboot"
                        })
                    }
                    onFocusRequested: root.focusRequested()
                    onHoldStarted: root.anyHolding = true
                    onHoldCancelled: root.anyHolding = false
                }

                // Suspend (Instant)
                LockPowerButton {
                    implicitWidth: root.buttonSize
                    implicitHeight: root.buttonSize
                    iconText: "bedtime"
                    hoverColor: Theming.primary
                    requireHold: false
                    onTriggered: {
                        MatusLogger.log("Lock", "Executing suspend")
                        MatusIdleService.sleepRequested()
                        MatusDaemonService.send("session_action", {
                            "sessionAction": "suspend"
                        })
                    }
                    onFocusRequested: root.focusRequested()
                }
            }

            // Main trigger button (Power icon when closed, Close icon when open)
            Rectangle {
                implicitWidth: root.buttonSize
                implicitHeight: root.buttonSize
                radius: width / 2
                color: triggerMA.containsMouse ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover) : "transparent"

                Behavior on color {
                    MatusColorAnim {
                        type: MatusAnim.FastEffects
                    }
                }

                MatusIcon {
                    anchors.centerIn: parent
                    font.pixelSize: Theming.iconSizeLg
                    text: root.expanded ? "close" : "power_settings_new"
                    color: root.expanded ? Theming.surfaceOn : Theming.primary
                    rotation: root.expanded ? 90 : 0
                    renderType: Text.QtRendering

                    Behavior on rotation {
                        MatusAnim {
                            type: MatusAnim.FastSpatial
                        }
                    }

                    Behavior on color {
                        MatusColorAnim {
                            type: MatusAnim.FastEffects
                        }
                    }
                }

                MouseArea {
                    id: triggerMA

                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.toggle()
                }
            }
        }
    }
}
