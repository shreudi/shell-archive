pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.Core
import qs.Services
import qs.Modules.Background.BackgroundWidgets.AtAGlance as AtAGlanceWidgets
import qs.Modules.Background.BackgroundWidgets.Clock as ClockWidgets
import qs.Modules.Background.BackgroundWidgets.Components
import qs.Modules.Background.BackgroundWidgets.Misc as MiscWidgets
import qs.Modules.Background.BackgroundWidgets.System as SystemWidgets
import qs.Modules.Background.BackgroundWidgets.Visualiser
import qs.Modules.Background.BackgroundWidgets.Weather as WeatherWidgets

// BackgroundWidgets — unified canvas for interactive desktop widgets and visualiser on WlrLayer.Bottom.
Variants {
    id: root

    // Skip the per-screen canvas windows entirely until config loads and any
    // widget is enabled.
    readonly property bool anyWidgetEnabled: MatusConfig.backgroundWidgets.enabled && (MatusConfig.visualiser.enabled || MatusConfig.backgroundWidgets.clock.cookie.enabled || MatusConfig.backgroundWidgets.clock.pixel.enabled || MatusConfig.backgroundWidgets.clock.stacked.enabled || MatusConfig.backgroundWidgets.clock.smooth.enabled || MatusConfig.backgroundWidgets.atAGlance.enabled || MatusConfig.backgroundWidgets.weather.card.enabled || MatusConfig.backgroundWidgets.weather.pill.enabled || MatusConfig.backgroundWidgets.calendar.enabled || MatusConfig.backgroundWidgets.todo.enabled || MatusConfig.backgroundWidgets.notes.enabled || MatusConfig.backgroundWidgets.timers.enabled || MatusConfig.backgroundWidgets.resources.enabled || MatusConfig.backgroundWidgets.usercard.enabled || MatusConfig.backgroundWidgets.media.enabled || MatusConfig.backgroundWidgets.lyrics.enabled || MatusConfig.backgroundWidgets.customImage.enabled || MatusConfig.backgroundWidgets.sticker.enabled || MatusConfig.backgroundWidgets.customText.enabled || MatusConfig.backgroundWidgets.imageConverter.enabled)

    model: root.anyWidgetEnabled && MatusConfig.configLoaded ? Quickshell.screens : []

    PanelWindow {
        id: canvasWindow

        required property var modelData

        // --- Monitor & Screen State ---
        readonly property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
        readonly property bool isPrimary: modelData === Quickshell.screens[0]
        readonly property bool fullscreen: MatusHyprlandState.isMonitorFullscreen(monitor)
        readonly property bool shouldLoadWidgets: isPrimary && MatusOverlays.shellReady && MatusConfig.configLoaded && !fullscreen

        visible: !fullscreen && (isPrimary || visLoader.active)
        screen: modelData
        WlrLayershell.layer: WlrLayer.Bottom
        WlrLayershell.namespace: "matushell:bgwidgets"
        // OnDemand only while a widget edits text (todo/notes) on primary screen
        WlrLayershell.keyboardFocus: (canvasWindow.isPrimary && MatusState.desktopWidgetEditing) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        // Pure hover sink
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.NoButton
            hoverEnabled: true
        }

        // Alignment tile grid lines, created only while a widget is being dragged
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

        // Movable desktop widgets canvas (free-form manual positioning)
        Item {
            id: gridCanvas

            readonly property bool isWidgetCanvas: true
            readonly property int gridSize: 24
            property bool dragging: false
            property bool locked: true
            property bool centerXActive: false
            property bool centerYActive: false

            function setDragging(active) {
                gridCanvas.dragging = active
            }

            function setCenterActive(xActive, yActive) {
                gridCanvas.centerXActive = xActive
                gridCanvas.centerYActive = yActive
            }

            // Custom image entries live in a plain array — rewrite it whole so
            // the config watcher persists every move, resize and drop
            function commitImageEntry(id, patch) {
                var arr = (MatusConfig.backgroundWidgets.customImage.images || []).slice()
                for (let i = 0; i < arr.length; i++) {
                    if (arr[i].id === id)
                        arr[i] = Object.assign({}, arr[i], patch)
                }
                MatusConfig.backgroundWidgets.customImage.images = arr
            }

            // Sticker entries live in a plain array — rewrite it whole so
            // the config watcher persists every move, resize and drop
            function commitStickerEntry(id, patch) {
                var arr = (MatusConfig.backgroundWidgets.sticker.stickers || []).slice()
                for (let i = 0; i < arr.length; i++) {
                    if (arr[i].id === id)
                        arr[i] = Object.assign({}, arr[i], patch)
                }
                MatusConfig.backgroundWidgets.sticker.stickers = arr
            }

            anchors.fill: parent
            visible: canvasWindow.isPrimary

            // Cookie clock widget (dragable)
            Loader {
                id: cookieClockWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.clock.cookie.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 1
                    widgetScale: MatusConfig.backgroundWidgets.clock.cookie.scale ?? 1.0
                    initialX: MatusConfig.backgroundWidgets.clock.cookie.x >= 0 ? MatusConfig.backgroundWidgets.clock.cookie.x : Math.round((canvasWindow.width - 230) / 2)
                    initialY: MatusConfig.backgroundWidgets.clock.cookie.y >= 0 ? MatusConfig.backgroundWidgets.clock.cookie.y : Math.round((canvasWindow.height - 230) / 2)

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.clock.cookie.x = newX
                        MatusConfig.backgroundWidgets.clock.cookie.y = newY
                        MatusLogger.log("BgW", "Cookie clock position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.clock.cookie.scale = newScale
                        MatusLogger.log("BgW", "Cookie clock scale committed: " + newScale)
                    }

                    ClockWidgets.CookieClock {}
                }
            }

            // Pixel clock widget (dragable)
            Loader {
                id: pixelClockWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.clock.pixel.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 2
                    widgetScale: MatusConfig.backgroundWidgets.clock.pixel.scale ?? 1.0
                    initialX: MatusConfig.backgroundWidgets.clock.pixel.x >= 0 ? MatusConfig.backgroundWidgets.clock.pixel.x : Math.round((canvasWindow.width - 276) / 2)
                    initialY: MatusConfig.backgroundWidgets.clock.pixel.y >= 0 ? MatusConfig.backgroundWidgets.clock.pixel.y : Math.round((canvasWindow.height - 252) / 2)

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.clock.pixel.x = newX
                        MatusConfig.backgroundWidgets.clock.pixel.y = newY
                        MatusLogger.log("BgW", "Pixel clock position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.clock.pixel.scale = newScale
                        MatusLogger.log("BgW", "Pixel clock scale committed: " + newScale)
                    }

                    ClockWidgets.PixelClock {}
                }
            }

            // Stacked clock widget (dragable)
            Loader {
                id: stackedClockWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.clock.stacked.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 3
                    widgetScale: MatusConfig.backgroundWidgets.clock.stacked.scale ?? 1.0
                    initialX: MatusConfig.backgroundWidgets.clock.stacked.x >= 0 ? MatusConfig.backgroundWidgets.clock.stacked.x : Math.round((canvasWindow.width - 230) / 2)
                    initialY: MatusConfig.backgroundWidgets.clock.stacked.y >= 0 ? MatusConfig.backgroundWidgets.clock.stacked.y : Math.round((canvasWindow.height - 230) / 2)

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.clock.stacked.x = newX
                        MatusConfig.backgroundWidgets.clock.stacked.y = newY
                        MatusLogger.log("BgW", "Stacked clock position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.clock.stacked.scale = newScale
                        MatusLogger.log("BgW", "Stacked clock scale committed: " + newScale)
                    }

                    ClockWidgets.StackedClock {}
                }
            }

            // Smooth clock widget (dragable)
            Loader {
                id: smoothClockWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.clock.smooth.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 19
                    widgetScale: MatusConfig.backgroundWidgets.clock.smooth.scale ?? 1.0
                    initialX: MatusConfig.backgroundWidgets.clock.smooth.x >= 0 ? MatusConfig.backgroundWidgets.clock.smooth.x : Math.round((canvasWindow.width - 400) / 2)
                    initialY: MatusConfig.backgroundWidgets.clock.smooth.y >= 0 ? MatusConfig.backgroundWidgets.clock.smooth.y : Math.round((canvasWindow.height - 150) / 2)

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.clock.smooth.x = newX
                        MatusConfig.backgroundWidgets.clock.smooth.y = newY
                        MatusLogger.log("BgW", "Smooth clock position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.clock.smooth.scale = newScale
                        MatusLogger.log("BgW", "Smooth clock scale committed: " + newScale)
                    }

                    ClockWidgets.SmoothClock {}
                }
            }

            // At a glance widget (dragable)
            Loader {
                id: atAGlanceWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.atAGlance.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 6
                    widgetScale: MatusConfig.backgroundWidgets.atAGlance.scale ?? 1.0
                    initialX: MatusConfig.backgroundWidgets.atAGlance.x >= 0 ? MatusConfig.backgroundWidgets.atAGlance.x : 144
                    initialY: MatusConfig.backgroundWidgets.atAGlance.y >= 0 ? MatusConfig.backgroundWidgets.atAGlance.y : 168

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.atAGlance.x = newX
                        MatusConfig.backgroundWidgets.atAGlance.y = newY
                        MatusLogger.log("BgW", "At a Glance position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.atAGlance.scale = newScale
                        MatusLogger.log("BgW", "At a Glance scale committed: " + newScale)
                    }

                    AtAGlanceWidgets.AtAGlance {}
                }
            }

            // Weather card widget (dragable)
            Loader {
                id: weatherWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.weather.card.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 5
                    widgetScale: MatusConfig.backgroundWidgets.weather.card.scale ?? 1.0
                    availableModes: ["1x1", "1x2", "1x3", "2x3"]
                    currentMode: MatusConfig.backgroundWidgets.weather.card.sizeMode || "1x3"
                    initialX: MatusConfig.backgroundWidgets.weather.card.x >= 0 ? MatusConfig.backgroundWidgets.weather.card.x : Math.round((canvasWindow.width - 420) / 2)
                    initialY: MatusConfig.backgroundWidgets.weather.card.y >= 0 ? MatusConfig.backgroundWidgets.weather.card.y : 144

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.weather.card.x = newX
                        MatusConfig.backgroundWidgets.weather.card.y = newY
                        MatusLogger.log("BgW", "Weather position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.weather.card.scale = newScale
                        MatusLogger.log("BgW", "Weather scale committed: " + newScale)
                    }

                    onModeChanged: newMode => {
                        MatusConfig.backgroundWidgets.weather.card.sizeMode = newMode
                        MatusLogger.log("BgW", "Weather mode changed: " + newMode)
                    }

                    WeatherWidgets.WeatherCard {}
                }
            }

            // Weather pill widget (dragable)
            Loader {
                id: weatherPillWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.weather.pill.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 4
                    widgetScale: MatusConfig.backgroundWidgets.weather.pill.scale ?? 1.0
                    initialX: MatusConfig.backgroundWidgets.weather.pill.x >= 0 ? MatusConfig.backgroundWidgets.weather.pill.x : Math.round((canvasWindow.width - 240) / 2)
                    initialY: MatusConfig.backgroundWidgets.weather.pill.y >= 0 ? MatusConfig.backgroundWidgets.weather.pill.y : 144

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.weather.pill.x = newX
                        MatusConfig.backgroundWidgets.weather.pill.y = newY
                        MatusLogger.log("BgW", "Weather pill position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.weather.pill.scale = newScale
                        MatusLogger.log("BgW", "Weather pill scale committed: " + newScale)
                    }

                    WeatherWidgets.WeatherPill {}
                }
            }

            // Custom free-text widget (dragable, end4 port)
            Loader {
                id: customTextWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.customText.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 15
                    widgetScale: MatusConfig.backgroundWidgets.customText.scale ?? 1.0
                    initialX: MatusConfig.backgroundWidgets.customText.x >= 0 ? MatusConfig.backgroundWidgets.customText.x : 64
                    initialY: MatusConfig.backgroundWidgets.customText.y >= 0 ? MatusConfig.backgroundWidgets.customText.y : 200

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.customText.x = newX
                        MatusConfig.backgroundWidgets.customText.y = newY
                        MatusLogger.log("BgW", "Custom text position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.customText.scale = newScale
                        MatusLogger.log("BgW", "Custom text scale committed: " + newScale)
                    }

                    MiscWidgets.CustomTextWidget {}
                }
            }

            // Calendar widget (dragable, end4 port)
            Loader {
                id: calendarWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.calendar.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 7
                    widgetScale: MatusConfig.backgroundWidgets.calendar.scale ?? 1.0
                    availableModes: ["1x1", "1x2", "2x2", "2x3"]
                    currentMode: MatusConfig.backgroundWidgets.calendar.sizeMode || "2x2"
                    initialX: MatusConfig.backgroundWidgets.calendar.x >= 0 ? MatusConfig.backgroundWidgets.calendar.x : Math.round((canvasWindow.width - 276) / 2)
                    initialY: MatusConfig.backgroundWidgets.calendar.y >= 0 ? MatusConfig.backgroundWidgets.calendar.y : 144

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.calendar.x = newX
                        MatusConfig.backgroundWidgets.calendar.y = newY
                        MatusLogger.log("BgW", "Calendar position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.calendar.scale = newScale
                        MatusLogger.log("BgW", "Calendar scale committed: " + newScale)
                    }

                    onModeChanged: newMode => {
                        MatusConfig.backgroundWidgets.calendar.sizeMode = newMode
                        MatusLogger.log("BgW", "Calendar mode changed: " + newMode)
                    }

                    MiscWidgets.CalendarWidget {
                        sizeMode: MatusConfig.backgroundWidgets.calendar.sizeMode
                    }
                }
            }

            // Todo checklist widget (dragable, Material 3 expressive checklist)
            Loader {
                id: todoWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.todo.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 8
                    widgetScale: MatusConfig.backgroundWidgets.todo.scale ?? 1.0
                    availableModes: ["1x1", "1x2", "2x2", "2x3"]
                    currentMode: MatusConfig.backgroundWidgets.todo.sizeMode || "2x2"
                    initialX: MatusConfig.backgroundWidgets.todo.x >= 0 ? MatusConfig.backgroundWidgets.todo.x : Math.round((canvasWindow.width - 276) / 2)
                    initialY: MatusConfig.backgroundWidgets.todo.y >= 0 ? MatusConfig.backgroundWidgets.todo.y : 300

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.todo.x = newX
                        MatusConfig.backgroundWidgets.todo.y = newY
                        MatusLogger.log("BgW", "Todo position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.todo.scale = newScale
                        MatusLogger.log("BgW", "Todo scale committed: " + newScale)
                    }

                    onModeChanged: newMode => {
                        MatusConfig.backgroundWidgets.todo.sizeMode = newMode
                        MatusLogger.log("BgW", "Todo mode changed: " + newMode)
                    }

                    MiscWidgets.TodoWidget {
                        sizeMode: MatusConfig.backgroundWidgets.todo.sizeMode
                        style: MatusConfig.backgroundWidgets.todo.style
                    }
                }
            }

            // Sticky notes widget (dragable, Material 3 expressive deck)
            Loader {
                id: notesWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.notes.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 9
                    widgetScale: MatusConfig.backgroundWidgets.notes.scale ?? 1.0
                    availableModes: ["1x1", "1x2", "2x2"]
                    currentMode: MatusConfig.backgroundWidgets.notes.sizeMode || "2x2"
                    initialX: MatusConfig.backgroundWidgets.notes.x >= 0 ? MatusConfig.backgroundWidgets.notes.x : Math.round((canvasWindow.width - 276) / 2)
                    initialY: MatusConfig.backgroundWidgets.notes.y >= 0 ? MatusConfig.backgroundWidgets.notes.y : 440

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.notes.x = newX
                        MatusConfig.backgroundWidgets.notes.y = newY
                        MatusLogger.log("BgW", "Notes position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.notes.scale = newScale
                        MatusLogger.log("BgW", "Notes scale committed: " + newScale)
                    }

                    onModeChanged: newMode => {
                        MatusConfig.backgroundWidgets.notes.sizeMode = newMode
                        MatusLogger.log("BgW", "Notes mode changed: " + newMode)
                    }

                    MiscWidgets.NotesWidget {
                        sizeMode: MatusConfig.backgroundWidgets.notes.sizeMode
                    }
                }
            }

            // Productivity timers widget (dragable, end4 port)
            Loader {
                id: timersWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.timers.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 10
                    widgetScale: MatusConfig.backgroundWidgets.timers.scale ?? 1.0
                    initialX: MatusConfig.backgroundWidgets.timers.x >= 0 ? MatusConfig.backgroundWidgets.timers.x : Math.round((canvasWindow.width - 420) / 2)
                    initialY: MatusConfig.backgroundWidgets.timers.y >= 0 ? MatusConfig.backgroundWidgets.timers.y : 560

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.timers.x = newX
                        MatusConfig.backgroundWidgets.timers.y = newY
                        MatusLogger.log("BgW", "Timers position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.timers.scale = newScale
                        MatusLogger.log("BgW", "Timers scale committed: " + newScale)
                    }

                    MiscWidgets.TimersWidget {
                        vertical: MatusConfig.backgroundWidgets.timers.vertical
                    }
                }
            }

            // System resources widget — Grouped / Inline mode
            Loader {
                id: resourcesWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.resources.enabled && !MatusConfig.backgroundWidgets.resources.freePositioning

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 11
                    widgetScale: MatusConfig.backgroundWidgets.resources.scale ?? 1.0
                    initialX: MatusConfig.backgroundWidgets.resources.x >= 0 ? MatusConfig.backgroundWidgets.resources.x : Math.round((canvasWindow.width - 420) / 2)
                    initialY: MatusConfig.backgroundWidgets.resources.y >= 0 ? MatusConfig.backgroundWidgets.resources.y : 700

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.resources.x = newX
                        MatusConfig.backgroundWidgets.resources.y = newY
                        MatusLogger.log("BgW", "Resources position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.resources.scale = newScale
                        MatusLogger.log("BgW", "Resources scale committed: " + newScale)
                    }

                    SystemWidgets.ResourcesWidget {
                        vertical: MatusConfig.backgroundWidgets.resources.vertical
                    }
                }
            }

            // CPU Resource Card — Free mode
            Loader {
                id: cpuResourceWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.resources.enabled && MatusConfig.backgroundWidgets.resources.freePositioning && MatusConfig.backgroundWidgets.resources.showCpu

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 11
                    widgetScale: MatusConfig.backgroundWidgets.resources.scale ?? 1.0
                    initialX: MatusConfig.backgroundWidgets.resources.cpuX >= 0 ? MatusConfig.backgroundWidgets.resources.cpuX : (MatusConfig.backgroundWidgets.resources.x >= 0 ? MatusConfig.backgroundWidgets.resources.x : Math.round((canvasWindow.width - 420) / 2))
                    initialY: MatusConfig.backgroundWidgets.resources.cpuY >= 0 ? MatusConfig.backgroundWidgets.resources.cpuY : (MatusConfig.backgroundWidgets.resources.y >= 0 ? MatusConfig.backgroundWidgets.resources.y : 700)

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.resources.cpuX = newX
                        MatusConfig.backgroundWidgets.resources.cpuY = newY
                        MatusLogger.log("BgW", "CPU card position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.resources.scale = newScale
                        MatusLogger.log("BgW", "CPU card scale committed: " + newScale)
                    }

                    SystemWidgets.ResourcesWidget {
                        cardType: "cpu"
                    }
                }
            }

            // RAM Resource Card — Free mode
            Loader {
                id: ramResourceWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.resources.enabled && MatusConfig.backgroundWidgets.resources.freePositioning && MatusConfig.backgroundWidgets.resources.showRam

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 11
                    widgetScale: MatusConfig.backgroundWidgets.resources.scale ?? 1.0
                    initialX: MatusConfig.backgroundWidgets.resources.ramX >= 0 ? MatusConfig.backgroundWidgets.resources.ramX : (MatusConfig.backgroundWidgets.resources.x >= 0 ? MatusConfig.backgroundWidgets.resources.x : Math.round((canvasWindow.width - 420) / 2)) + 144
                    initialY: MatusConfig.backgroundWidgets.resources.ramY >= 0 ? MatusConfig.backgroundWidgets.resources.ramY : (MatusConfig.backgroundWidgets.resources.y >= 0 ? MatusConfig.backgroundWidgets.resources.y : 700)

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.resources.ramX = newX
                        MatusConfig.backgroundWidgets.resources.ramY = newY
                        MatusLogger.log("BgW", "RAM card position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.resources.scale = newScale
                        MatusLogger.log("BgW", "RAM card scale committed: " + newScale)
                    }

                    SystemWidgets.ResourcesWidget {
                        cardType: "ram"
                    }
                }
            }

            // GPU Resource Card — Free mode
            Loader {
                id: gpuResourceWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.resources.enabled && MatusConfig.backgroundWidgets.resources.freePositioning && MatusConfig.backgroundWidgets.resources.showGpu

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 11
                    widgetScale: MatusConfig.backgroundWidgets.resources.scale ?? 1.0
                    initialX: MatusConfig.backgroundWidgets.resources.gpuX >= 0 ? MatusConfig.backgroundWidgets.resources.gpuX : (MatusConfig.backgroundWidgets.resources.x >= 0 ? MatusConfig.backgroundWidgets.resources.x : Math.round((canvasWindow.width - 420) / 2)) + 288
                    initialY: MatusConfig.backgroundWidgets.resources.gpuY >= 0 ? MatusConfig.backgroundWidgets.resources.gpuY : (MatusConfig.backgroundWidgets.resources.y >= 0 ? MatusConfig.backgroundWidgets.resources.y : 700)

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.resources.gpuX = newX
                        MatusConfig.backgroundWidgets.resources.gpuY = newY
                        MatusLogger.log("BgW", "GPU card position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.resources.scale = newScale
                        MatusLogger.log("BgW", "GPU card scale committed: " + newScale)
                    }

                    SystemWidgets.ResourcesWidget {
                        cardType: "gpu"
                    }
                }
            }

            // Storage / Disk Resource Card — Free mode
            Loader {
                id: diskResourceWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.resources.enabled && MatusConfig.backgroundWidgets.resources.freePositioning && MatusConfig.backgroundWidgets.resources.showDisk

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 11
                    widgetScale: MatusConfig.backgroundWidgets.resources.scale ?? 1.0
                    initialX: MatusConfig.backgroundWidgets.resources.diskX >= 0 ? MatusConfig.backgroundWidgets.resources.diskX : (MatusConfig.backgroundWidgets.resources.x >= 0 ? MatusConfig.backgroundWidgets.resources.x : Math.round((canvasWindow.width - 420) / 2)) + 432
                    initialY: MatusConfig.backgroundWidgets.resources.diskY >= 0 ? MatusConfig.backgroundWidgets.resources.diskY : (MatusConfig.backgroundWidgets.resources.y >= 0 ? MatusConfig.backgroundWidgets.resources.y : 700)

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.resources.diskX = newX
                        MatusConfig.backgroundWidgets.resources.diskY = newY
                        MatusLogger.log("BgW", "Disk card position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.resources.scale = newScale
                        MatusLogger.log("BgW", "Disk card scale committed: " + newScale)
                    }

                    SystemWidgets.ResourcesWidget {
                        cardType: "disk"
                    }
                }
            }

            // Battery Resource Card — Free mode
            Loader {
                id: batteryResourceWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.resources.enabled && MatusConfig.backgroundWidgets.resources.freePositioning && MatusConfig.backgroundWidgets.resources.showBattery

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 11
                    widgetScale: MatusConfig.backgroundWidgets.resources.scale ?? 1.0
                    initialX: MatusConfig.backgroundWidgets.resources.batteryX >= 0 ? MatusConfig.backgroundWidgets.resources.batteryX : (MatusConfig.backgroundWidgets.resources.x >= 0 ? MatusConfig.backgroundWidgets.resources.x : Math.round((canvasWindow.width - 420) / 2)) + 576
                    initialY: MatusConfig.backgroundWidgets.resources.batteryY >= 0 ? MatusConfig.backgroundWidgets.resources.batteryY : (MatusConfig.backgroundWidgets.resources.y >= 0 ? MatusConfig.backgroundWidgets.resources.y : 700)

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.resources.batteryX = newX
                        MatusConfig.backgroundWidgets.resources.batteryY = newY
                        MatusLogger.log("BgW", "Battery card position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.resources.scale = newScale
                        MatusLogger.log("BgW", "Battery card scale committed: " + newScale)
                    }

                    SystemWidgets.ResourcesWidget {
                        cardType: "battery"
                    }
                }
            }

            // User profile card widget (dragable, end4 port)
            Loader {
                id: usercardWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.usercard.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 16
                    widgetScale: MatusConfig.backgroundWidgets.usercard.scale ?? 1.0
                    availableModes: ["1x1", "1x2", "2x2", "2x3"]
                    currentMode: MatusConfig.backgroundWidgets.usercard.sizeMode || "2x2"
                    initialX: MatusConfig.backgroundWidgets.usercard.x >= 0 ? MatusConfig.backgroundWidgets.usercard.x : Math.round((canvasWindow.width - 276) / 2)
                    initialY: MatusConfig.backgroundWidgets.usercard.y >= 0 ? MatusConfig.backgroundWidgets.usercard.y : 560
                    resizable: true

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.usercard.x = newX
                        MatusConfig.backgroundWidgets.usercard.y = newY
                        MatusLogger.log("BgW", "Usercard position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.usercard.scale = newScale
                        MatusLogger.log("BgW", "Usercard scale committed: " + newScale)
                    }

                    onModeChanged: newMode => {
                        MatusConfig.backgroundWidgets.usercard.sizeMode = newMode
                        MatusLogger.log("BgW", "Usercard mode changed: " + newMode)
                    }

                    MiscWidgets.UserCardWidget {
                        sizeMode: MatusConfig.backgroundWidgets.usercard.sizeMode
                    }
                }
            }

            // Music player widget (dragable, end4 port)
            Loader {
                id: mediaWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.media.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 12
                    widgetScale: MatusConfig.backgroundWidgets.media.scale ?? 1.0
                    availableModes: ["1x1", "1x2", "2x2", "1x3", "2x3"]
                    currentMode: MatusConfig.backgroundWidgets.media.sizeMode || "1x3"
                    initialX: MatusConfig.backgroundWidgets.media.x >= 0 ? MatusConfig.backgroundWidgets.media.x : Math.round((canvasWindow.width - 420) / 2)
                    initialY: MatusConfig.backgroundWidgets.media.y >= 0 ? MatusConfig.backgroundWidgets.media.y : 700
                    resizable: true

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.media.x = newX
                        MatusConfig.backgroundWidgets.media.y = newY
                        MatusLogger.log("BgW", "Media position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.media.scale = newScale
                        MatusLogger.log("BgW", "Media scale committed: " + newScale)
                    }

                    onModeChanged: newMode => {
                        MatusConfig.backgroundWidgets.media.sizeMode = newMode
                        MatusLogger.log("BgW", "Media mode changed: " + newMode)
                    }

                    MiscWidgets.MediaWidget {
                        sizeMode: MatusConfig.backgroundWidgets.media.sizeMode
                        backgroundMode: MatusConfig.backgroundWidgets.media.backgroundMode || "art"
                    }
                }
            }

            // Lyrics widget (dragable, native font sizing exception to GPU scaling)
            Loader {
                id: lyricsWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.lyrics.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    id: lyricsWrapper

                    settingsSubPage: 20
                    resizable: false
                    initialX: MatusConfig.backgroundWidgets.lyrics.x >= 0 ? MatusConfig.backgroundWidgets.lyrics.x : Math.round((canvasWindow.width - 420) / 2)
                    initialY: MatusConfig.backgroundWidgets.lyrics.y >= 0 ? MatusConfig.backgroundWidgets.lyrics.y : Math.round((canvasWindow.height - 330) / 2)

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.lyrics.x = newX
                        MatusConfig.backgroundWidgets.lyrics.y = newY
                        MatusLogger.log("BgW", "Lyrics position committed: " + newX + ", " + newY)
                    }

                    MiscWidgets.LyricsWidget {
                        fontSize: MatusConfig.backgroundWidgets.lyrics.fontSize || 20
                        size: (MatusConfig.backgroundWidgets.lyrics.size || MatusConfig.backgroundWidgets.lyrics.maxLines || "medium").toString()
                        showBackground: MatusConfig.backgroundWidgets.lyrics.showBackground ?? true
                        backgroundType: MatusConfig.backgroundWidgets.lyrics.backgroundType || "art"
                        alignment: MatusConfig.backgroundWidgets.lyrics.alignment || "center"
                        locked: lyricsWrapper.locked
                    }
                }
            }

            // Custom images (dragable, end4 port): one wrapper per pinned entry
            Repeater {
                model: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.customImage.enabled ? (MatusConfig.backgroundWidgets.customImage.images || []) : []

                delegate: BackgroundWidgetWrapper {
                    id: imageWrapper

                    required property var modelData

                    settingsSubPage: 14
                    widgetScale: (modelData.scale !== undefined && modelData.scale > 0) ? modelData.scale : 1.0
                    initialX: (modelData.x !== undefined && modelData.x >= 0) ? modelData.x : Math.round((gridCanvas.width - 200) / 2)
                    initialY: (modelData.y !== undefined && modelData.y >= 0) ? modelData.y : 200
                    resizable: true
                    resizeMode: "diagonal"

                    onPositionCommitted: (newX, newY) => {
                        gridCanvas.commitImageEntry(modelData.id, {
                            x: newX,
                            y: newY
                        })
                    }

                    onScaleCommitted: newScale => {
                        gridCanvas.commitImageEntry(modelData.id, {
                            scale: newScale
                        })
                    }

                    MiscWidgets.CustomImageWidget {
                        id: imageComp

                        widgetScale: imageWrapper.widgetScale
                        imagePath: modelData.path || ""
                        widgetSize: modelData.size || 200
                        shapeName: modelData.shape || "Rounded"
                        cornerRadius: modelData.cornerRadius !== undefined ? modelData.cornerRadius : 24
                        onPathDropped: cleanPath => {
                            gridCanvas.commitImageEntry(modelData.id, {
                                path: cleanPath
                            })
                        }
                    }
                }
            }

            // Sticker widgets (dragable, end4 port): one wrapper per sticker entry
            Repeater {
                model: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.sticker.enabled ? (MatusConfig.backgroundWidgets.sticker.stickers || []) : []

                delegate: BackgroundWidgetWrapper {
                    id: stickerWrapper

                    required property var modelData

                    settingsSubPage: 17
                    widgetScale: (modelData.scale !== undefined && modelData.scale > 0) ? modelData.scale : 1.0
                    initialX: (modelData.x !== undefined && modelData.x >= 0) ? modelData.x : Math.round((gridCanvas.width - 200) / 2)
                    initialY: (modelData.y !== undefined && modelData.y >= 0) ? modelData.y : 300
                    resizable: true
                    resizeMode: "diagonal"

                    onPositionCommitted: (newX, newY) => {
                        gridCanvas.commitStickerEntry(modelData.id, {
                            x: newX,
                            y: newY
                        })
                    }

                    onScaleCommitted: newScale => {
                        gridCanvas.commitStickerEntry(modelData.id, {
                            scale: newScale
                        })
                    }

                    MiscWidgets.StickerWidget {
                        id: stickerComp

                        widgetScale: stickerWrapper.widgetScale
                        imagePath: modelData.path || ""
                        widgetSize: modelData.size || 200
                        outlineWidth: modelData.outlineWidth !== undefined ? modelData.outlineWidth : 8
                        glowColor: modelData.glowColor || "white"
                        onPathDropped: cleanPath => {
                            gridCanvas.commitStickerEntry(modelData.id, {
                                path: cleanPath
                            })
                        }
                    }
                }
            }

            // Image converter widget (dragable, end4 port)
            Loader {
                id: imageConverterWidget

                active: canvasWindow.shouldLoadWidgets && MatusConfig.backgroundWidgets.imageConverter.enabled

                sourceComponent: BackgroundWidgetWrapper {
                    settingsSubPage: 18
                    widgetScale: MatusConfig.backgroundWidgets.imageConverter.scale ?? 1.0
                    initialX: MatusConfig.backgroundWidgets.imageConverter.x >= 0 ? MatusConfig.backgroundWidgets.imageConverter.x : Math.round((canvasWindow.width - 276) / 2)
                    initialY: MatusConfig.backgroundWidgets.imageConverter.y >= 0 ? MatusConfig.backgroundWidgets.imageConverter.y : 300

                    onPositionCommitted: (newX, newY) => {
                        MatusConfig.backgroundWidgets.imageConverter.x = newX
                        MatusConfig.backgroundWidgets.imageConverter.y = newY
                        MatusLogger.log("BgW", "Image converter position committed: " + newX + ", " + newY)
                    }

                    onScaleCommitted: newScale => {
                        MatusConfig.backgroundWidgets.imageConverter.scale = newScale
                        MatusLogger.log("BgW", "Image converter scale committed: " + newScale)
                    }

                    MiscWidgets.ImageConverterWidget {}
                }
            }
        }
    }
}
