pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services
import qs.Modules.Background.BackgroundWidgets.Clock
import qs.Modules.Background.BackgroundWidgets.Components
import qs.Modules.Background.BackgroundWidgets.Visualiser

// BackgroundWidgets — unified canvas for interactive desktop widgets and visualiser on WlrLayer.Bottom.
Variants {
    id: root

    model: Quickshell.screens

    PanelWindow {
        id: canvasWindow

        required property var modelData

        // --- Monitor & Screen State ---
        readonly property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
        readonly property bool isPrimary: modelData === Quickshell.screens[0]
        readonly property bool fullscreen: MatusOverlays.isMonitorFullscreen(Hyprland.workspaces.values, monitor ? monitor.name : "")

        visible: !fullscreen
        screen: modelData
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "matushell:bgwidgets"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        // No input mask on purpose (matches end4/notchshell): the fullscreen surface takes
        // input and each widget's MouseArea handles presses. The earlier Region-based mask
        // never delivered a pointer event to this surface (widget sat inert at 0,0). Windows
        // above this layer get clicks first; empty-desktop clicks are harmless.

        // Snapping grid lines, created only while a widget is being dragged (the
        // full grid is ~125-250 Rectangles — too much to keep alive permanently)
        Loader {
            anchors.fill: parent
            active: canvasWindow.isPrimary && gridCanvas.dragging
            sourceComponent: WidgetGridLines {
                centerXActive: gridCanvas.centerXActive
                centerYActive: gridCanvas.centerYActive
            }
        }

        // Bottom audio frequency visualiser
        Loader {
            id: visLoader

            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
            }
            // Destroyed in fullscreen like the old standalone window: the Loader's
            // onDestruction releases MatusCavaService, shedding the cava process and
            // per-frame painting while a fullscreen app covers the desktop.
            active: MatusConfig.configLoaded && MatusConfig.visualiser.enabled && MatusCavaService.enabled && !canvasWindow.fullscreen
            sourceComponent: BackgroundVisualiser {}
        }

        // Movable desktop widgets canvas (end4 WidgetCanvas-style: widgets report drag
        // state and center-snap proximity here via findCanvas)
        Item {
            id: gridCanvas

            readonly property bool isWidgetCanvas: true
            property bool dragging: false
            // Runtime-only lock (right-click a widget to toggle); not persisted
            property bool locked: false
            property bool centerXActive: false
            property bool centerYActive: false

            function setDragging(active) {
                gridCanvas.dragging = active;
            }

            function setCenterActive(xActive, yActive) {
                gridCanvas.centerXActive = xActive;
                gridCanvas.centerYActive = yActive;
            }

            anchors.fill: parent
            visible: canvasWindow.isPrimary

            // Clock widget — NOT anchored: an anchored Loader force-stretches its loaded
            // root (width -> 1920) and clobbers the wrapper's bindings; unanchored, the
            // Loader sizes to the widget and the wrapper's coords equal canvas coords.
            // Creation is gated on shellReady (like the bar) and primary-only (single shared
            // position config): nothing loads mid-boot, and the clock pops in via PopAnim
            // once the shell is up.
            Loader {
                id: clockWidget

                active: canvasWindow.isPrimary && MatusOverlays.shellReady && MatusConfig.backgroundWidgets.clock.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    initialX: MatusConfig.backgroundWidgets.clock.x > 0 ? MatusConfig.backgroundWidgets.clock.x : Math.round((canvasWindow.width - 230) / 2)
                    initialY: MatusConfig.backgroundWidgets.clock.y > 0 ? MatusConfig.backgroundWidgets.clock.y : Math.round((canvasWindow.height - 230) / 2)

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.clock.x = newX;
                        MatusConfig.backgroundWidgets.clock.y = newY;
                        MatusLogger.log("BgW", "Clock position committed: " + newX + ", " + newY);
                    }

                    BackgroundClock {}
                }
            }
        }
    }
}
