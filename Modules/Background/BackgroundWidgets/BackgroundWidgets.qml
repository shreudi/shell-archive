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
import qs.Modules.Background.BackgroundWidgets.Weather as WeatherWidgets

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

            // Analog clock widget — NOT anchored
            Loader {
                id: analogClockWidget

                active: canvasWindow.isPrimary && MatusOverlays.shellReady && MatusConfig.backgroundWidgets.clock.analog.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    initialX: MatusConfig.backgroundWidgets.clock.analog.x > 0 ? MatusConfig.backgroundWidgets.clock.analog.x : Math.round((canvasWindow.width - 230) / 2)
                    initialY: MatusConfig.backgroundWidgets.clock.analog.y > 0 ? MatusConfig.backgroundWidgets.clock.analog.y : Math.round((canvasWindow.height - 230) / 2)

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.clock.analog.x = newX;
                        MatusConfig.backgroundWidgets.clock.analog.y = newY;
                        MatusLogger.log("BgW", "Analog clock position committed: " + newX + ", " + newY);
                    }

                    AnalogClock {}
                }
            }

            // Digital clock widget — NOT anchored
            Loader {
                id: digitalClockWidget

                active: canvasWindow.isPrimary && MatusOverlays.shellReady && MatusConfig.backgroundWidgets.clock.digital.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    initialX: MatusConfig.backgroundWidgets.clock.digital.x > 0 ? MatusConfig.backgroundWidgets.clock.digital.x : Math.round((canvasWindow.width - 230) / 2)
                    initialY: MatusConfig.backgroundWidgets.clock.digital.y > 0 ? MatusConfig.backgroundWidgets.clock.digital.y : Math.round((canvasWindow.height - 230) / 2)

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.clock.digital.x = newX;
                        MatusConfig.backgroundWidgets.clock.digital.y = newY;
                        MatusLogger.log("BgW", "Digital clock position committed: " + newX + ", " + newY);
                    }

                    DigitalClock {}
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

            // Weather card widget — NOT anchored
            Loader {
                id: weatherWidget

                active: canvasWindow.isPrimary && MatusOverlays.shellReady && MatusConfig.backgroundWidgets.weather.enabled && MatusConfig.backgroundWidgets.weather.style === "card"

                sourceComponent: BackgroundWidgetWrapper {
                    initialX: MatusConfig.backgroundWidgets.weather.card.x > 0 ? MatusConfig.backgroundWidgets.weather.card.x : Math.round((canvasWindow.width - 420) / 2)
                    initialY: MatusConfig.backgroundWidgets.weather.card.y > 0 ? MatusConfig.backgroundWidgets.weather.card.y : 144
                    resizable: true

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.weather.card.x = newX;
                        MatusConfig.backgroundWidgets.weather.card.y = newY;
                        MatusLogger.log("BgW", "Weather position committed: " + newX + ", " + newY);
                    }

                    onWidthResized: newWidth => {
                        // Snap drag width to nearest card mode (132/276/420 + 12 gaps → midpoints 204/348)
                        MatusConfig.backgroundWidgets.weather.card.sizeMode = newWidth < 204 ? "1x1" : (newWidth < 348 ? "1x2" : "1x3");
                    }

                    WeatherWidgets.Weather {}
                }
            }

            // Weather pill widget — NOT anchored
            Loader {
                id: weatherPillWidget

                active: canvasWindow.isPrimary && MatusOverlays.shellReady && MatusConfig.backgroundWidgets.weather.enabled && MatusConfig.backgroundWidgets.weather.style === "pill"

                sourceComponent: BackgroundWidgetWrapper {
                    initialX: MatusConfig.backgroundWidgets.weather.pill.x > 0 ? MatusConfig.backgroundWidgets.weather.pill.x : Math.round((canvasWindow.width - 240) / 2)
                    initialY: MatusConfig.backgroundWidgets.weather.pill.y > 0 ? MatusConfig.backgroundWidgets.weather.pill.y : 144

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.weather.pill.x = newX;
                        MatusConfig.backgroundWidgets.weather.pill.y = newY;
                        MatusLogger.log("BgW", "Weather pill position committed: " + newX + ", " + newY);
                    }

                    WeatherWidgets.WeatherPill {}
                }
            }
        }
    }
}
