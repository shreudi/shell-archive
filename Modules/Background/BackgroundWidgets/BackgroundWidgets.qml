pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services
import qs.Modules.Background.BackgroundWidgets.AtAGlance as AtAGlanceWidgets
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

        // No input mask on purpose

        // Pure hover sink (gotchas §14) — keeps the delivery agent's
        // hoveredLeafItemFound true so hover-enabled items materializing under
        // a stationary cursor (At a Glance resize handle) never trigger the
        // hover-synthesis epoch-timestamp poison. NoButton: hover only, no clicks.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            hoverEnabled: true
        }

        // Snapping grid lines, created only while a widget is being dragged
        Loader {
            anchors.fill: parent
            active: canvasWindow.isPrimary && gridCanvas.dragging
            sourceComponent: WidgetGridLines {
                gridSize: gridCanvas.gridSize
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
            // Destroyed in fullscreen
            active: MatusConfig.configLoaded && MatusConfig.visualiser.enabled && MatusCavaService.enabled && !canvasWindow.fullscreen
            sourceComponent: BackgroundVisualiser {}
        }

        // Movable desktop widgets canvas (end4 WidgetCanvas-style: widgets report drag
        // state and center-snap proximity here via findCanvas)
        Item {
            id: gridCanvas

            readonly property bool isWidgetCanvas: true
            // Single source of truth for the arrange grid; the wrapper snaps
            // to it and the overlay renders it
            readonly property int gridSize: 24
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

            // Clock widget — NOT anchored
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

            // At a glance widget — NOT anchored
            Loader {
                id: atAGlanceWidget

                active: canvasWindow.isPrimary && MatusOverlays.shellReady && MatusConfig.backgroundWidgets.atAGlance.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    initialX: MatusConfig.backgroundWidgets.atAGlance.x
                    initialY: MatusConfig.backgroundWidgets.atAGlance.y
                    resizable: true

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.atAGlance.x = newX;
                        MatusConfig.backgroundWidgets.atAGlance.y = newY;
                        MatusLogger.log("BgW", "At a Glance position committed: " + newX + ", " + newY);
                    }

                    onWidthResized: newWidth => {
                        MatusConfig.backgroundWidgets.atAGlance.customWidth = newWidth;
                    }

                    AtAGlanceWidgets.AtAGlance {}
                }
            }
        }
    }
}
