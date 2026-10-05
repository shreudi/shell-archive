pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// Expanding floating quick tools menu for the lockscreen: starts as a single circle,
// morphs into a quick utility toggles row (DND, Night Light, Keep Awake, Audio Mute), with MultiEffect blurred shadow and clipped content.
Item {
    id: root

    // --- Local State ---
    property bool expanded: false
    readonly property real buttonSize: Math.round(44 * Theming.paddingMultiplier)
    readonly property real rowHeight: Math.round(52 * Theming.paddingMultiplier)

    // --- Signals ---
    signal focusRequested

    // --- Functions ---
    function toggle() {
        root.expanded = !root.expanded;
        root.focusRequested();
    }

    // --- Layout & Geometry ---
    implicitHeight: root.rowHeight
    implicitWidth: root.expanded ? contentRow.implicitWidth + Math.round(8 * Theming.paddingMultiplier) : root.rowHeight
    height: implicitHeight
    width: implicitWidth

    Behavior on implicitWidth {
        MatusAnim {
            type: MatusAnim.FastSpatial
        }
    }

    // Frosted glass background pill with MultiEffect blurred shadow (decoupled from buttons)
    Rectangle {
        id: bgRect

        readonly property real baseAlpha: (MatusConfig.configLoaded ? MatusConfig.lockscreen.elementTransparency : 88) / 100

        anchors.fill: parent
        radius: height / 2
        color: Theming.withAlpha(Theming.surfaceContainerHigh, hoverMA.containsMouse || root.expanded ? Math.min(1.0, bgRect.baseAlpha + 0.04) : bgRect.baseAlpha)
        border.width: 1
        border.color: Theming.withAlpha(Theming.outlineVariant, 0.35)

        layer.enabled: MatusConfig.appearance.shadowsEnabled
        layer.smooth: true
        layer.effect: MultiEffect {
            shadowEnabled: MatusConfig.appearance.shadowsEnabled
            blurMax: 20
            shadowBlur: 0.75
            shadowColor: Theming.shadow
            shadowOpacity: 0.4
            shadowVerticalOffset: 2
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
            anchors.left: parent.left
            anchors.leftMargin: Math.round(4 * Theming.paddingMultiplier)
            spacing: Math.round(6 * Theming.spacingMultiplier)

            // Main trigger button (Tune icon when closed, Close icon when open)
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
                    text: root.expanded ? "close" : "tune"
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

            // Expanded quick toggle actions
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

                // DND Toggle
                QuickToolButton {
                    iconText: MatusNotificationService.dndEnabled ? "notifications_off" : "notifications"
                    active: MatusNotificationService.dndEnabled
                    onClicked: {
                        MatusNotificationService.toggleDnd();
                        root.focusRequested();
                    }
                }

                // Night Light Toggle
                QuickToolButton {
                    iconText: "nightlight"
                    active: MatusNightLightService.nightLightEnabled
                    onClicked: {
                        MatusNightLightService.toggle();
                        root.focusRequested();
                    }
                }

                // Keep Awake (Idle Inhibitor) Toggle
                QuickToolButton {
                    iconText: "coffee"
                    active: MatusIdleService.idleInhibited
                    onClicked: {
                        MatusIdleService.toggle();
                        root.focusRequested();
                    }
                }

                // Audio Mute Toggle
                QuickToolButton {
                    iconText: MatusAudioService.outputMuted ? "volume_off" : "volume_up"
                    active: MatusAudioService.outputMuted
                    onClicked: {
                        MatusAudioService.toggleOutputMute();
                        root.focusRequested();
                    }
                }
            }
        }
    }

    // Inline delegate for quick utility buttons
    component QuickToolButton: Rectangle {
        id: btnRoot

        property string iconText: ""
        property bool active: false

        signal clicked

        implicitWidth: root.buttonSize
        implicitHeight: root.buttonSize
        radius: width / 2
        color: btnRoot.active ? Theming.primaryContainer : btnMA.containsMouse ? Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover) : "transparent"

        Behavior on color {
            MatusColorAnim {
                type: MatusAnim.FastEffects
            }
        }

        MatusIcon {
            anchors.centerIn: parent
            font.pixelSize: Theming.iconSize
            text: btnRoot.iconText
            fill: btnRoot.active ? 1 : 0
            color: btnRoot.active ? Theming.primaryContainerOn : Theming.surfaceOn

            Behavior on color {
                MatusColorAnim {
                    type: MatusAnim.FastEffects
                }
            }
        }

        MouseArea {
            id: btnMA

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: btnRoot.clicked()
        }
    }
}
