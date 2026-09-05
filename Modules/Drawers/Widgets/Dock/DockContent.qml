pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Effects
import Quickshell
import qs.Core
import qs.Services

// Dock content entry: app icon with an expressive hover lift and running-instance dots.
// The separator variant (appId "SEPARATOR") renders as a thin divider.
Button {
    id: root

    // --- Public API ---
    required property var appToplevel
    property real iconSize: Theming.dockIconSize

    // --- Local State ---
    property int lastFocused: -1
    property real countDotWidth: 10
    property real countDotHeight: 4

    // --- Derived Entry State ---
    readonly property bool isSeparator: appToplevel?.appId === "SEPARATOR"
    readonly property var desktopEntry: (isSeparator || !appToplevel) ? null : DesktopEntries.heuristicLookup(appToplevel.appId)
    readonly property bool appIsActive: !isSeparator && (appToplevel?.toplevels?.some(t => t.activated === true) || false)
    readonly property bool appIsRunning: !isSeparator && (appToplevel?.toplevelCount ?? 0) > 0
    readonly property bool showIndicators: !isSeparator && appIsRunning
    readonly property int instanceCount: (isSeparator || !appToplevel) ? 0 : appToplevel.toplevelCount
    readonly property string iconSource: {
        if (root.desktopEntry && root.desktopEntry.icon)
            return Quickshell.iconPath(root.desktopEntry.icon, true);
        if (root.appToplevel && root.appToplevel.appId)
            return Quickshell.iconPath(root.appToplevel.appId, true);
        return "";
    }

    signal unpinRequested(string appId)
    // Fires on both edges of the icon hover; drives the Dock's preview state machine.
    signal previewHoverChanged(bool hovered)

    implicitWidth: isSeparator ? Theming.spacing : iconSize + Theming.spacingMd
    implicitHeight: iconSize + Theming.spacingMd
    padding: 0
    topInset: Theming.dockConnectedYOffset
    bottomInset: -Theming.dockConnectedYOffset

    // Hover / press tint background.
    background: Rectangle {
        radius: Theming.radiusSm
        color: {
            if (root.pressed)
                return Theming.withAlpha(Theming.surfaceOn, Theming.opacityPress);
            if (btnHover.hovered && !root.isSeparator)
                return Theming.withAlpha(Theming.surfaceOn, Theming.opacityHover);
            return "transparent";
        }

        Behavior on color {
            ColorAnimation {
                duration: Theming.motionDurationFastEffects
            }
        }
    }

    contentItem: Item {
        id: container

        anchors.fill: parent

        // Vertical divider between pinned and running app sections.
        Rectangle {
            visible: root.isSeparator
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: Theming.dockConnectedYOffset
            width: 2
            height: root.iconSize * 0.6
            color: Theming.withAlpha(Theming.surfaceOn, 0.15)
        }

        // Decoupled dock content — icon + running indicators isolated as a
        // transform-able node (shell owns the background tint + clicks; this
        // node owns the expressive hover reaction). Rest geometry is identical
        // to the button footprint, so nothing shifts until hovered.
        Item {
            visible: !root.isSeparator
            anchors.fill: parent
            // Grow upward from the base: the icon lifts/scales while the running
            // dots stay anchored at the bottom. Visual-only transform — the Row
            // layout never reflows, so neighbors don't jitter.
            scale: btnHover.hovered ? 1.10 : 1.0
            transformOrigin: Item.Bottom

            Behavior on scale {
                NumberAnimation {
                    duration: Theming.motionDurationDefaultSpatial
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: Theming.motionCurveDefaultSpatial
                }
            }

            // Application icon image. Optional primary-color tint matches the
            // SystemTray tint pattern (see SystemTrayItemWidget.qml).
            Image {
                id: appIcon

                anchors.horizontalCenter: parent.horizontalCenter
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: Theming.dockConnectedYOffset
                width: root.iconSize
                height: root.iconSize
                source: root.iconSource
                fillMode: Image.PreserveAspectFit
                mipmap: true
                asynchronous: true
                layer.enabled: MatusConfig.dockIconStyle !== 0
                layer.effect: MultiEffect {
                    colorization: MatusConfig.dockIconStyle === 2 ? 1.0 : 0.40
                    colorizationColor: Theming.primary
                    saturation: MatusConfig.dockIconStyle === 2 ? -1.0 : -0.25
                    contrast: MatusConfig.dockIconStyle === 2 ? 0.25 : 0.0
                    brightness: MatusConfig.dockIconStyle === 2 ? -0.25 : 0.0
                }
            }

            // Running instance dots — up to 3, collapses to pill on overflow.
            Row {
                id: instanceDots

                visible: root.showIndicators
                anchors.bottom: parent.bottom
                anchors.bottomMargin: -Theming.dockConnectedYOffset
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 3

                Repeater {
                    model: Math.min(root.instanceCount, 3)

                    delegate: Rectangle {
                        required property int index

                        width: root.instanceCount <= 3 ? root.countDotWidth : root.countDotHeight
                        height: root.countDotHeight
                        radius: height / 2
                        color: root.appIsActive ? Theming.primary : Theming.withAlpha(Theming.surfaceOn, 0.4)

                        Behavior on color {
                            ColorAnimation {
                                duration: Theming.motionDurationFastEffects
                            }
                        }
                    }
                }
            }
        }
    }

    onClicked: {
        if (isSeparator || !appToplevel)
            return;

        if (appToplevel.toplevelCount === 0) {
            MatusTaskbarService.launchApp(appToplevel.appId);
            return;
        }

        // Cycle through the app's windows, round-robin.
        lastFocused = (lastFocused + 1) % appToplevel.toplevelCount;
        const toplevel = appToplevel.toplevels[lastFocused];
        if (toplevel)
            toplevel.activate();
    }

    // Hover source: Controls Button.hovered does not fire in this masked
    // WlrLayershell surface, so hover is driven by an explicit HoverHandler
    // (same mechanism as the dock's contentHoverZone). Safe here — the
    // MouseArea below is middle/right-click only and never reads containsMouse.
    HoverHandler {
        id: btnHover

        onHoveredChanged: root.previewHoverChanged(btnHover.hovered)
    }

    // Middle-click launches app, right-click toggles pin.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.MiddleButton | Qt.RightButton

        onClicked: function (mouse) {
            if (root.isSeparator || !root.appToplevel)
                return;

            if (mouse.button === Qt.MiddleButton) {
                MatusTaskbarService.launchApp(root.appToplevel.appId);
            } else if (mouse.button === Qt.RightButton) {
                // ponytail: confirm before unpinning, pin instantly
                if (root.appToplevel.pinned) {
                    root.unpinRequested(root.appToplevel.appId);
                } else {
                    MatusTaskbarService.togglePin(root.appToplevel.appId);
                }
            }
        }
    }
}
