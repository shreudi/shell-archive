pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import qs.Core
import qs.Services
import qs.Modules.Background
import qs.Modules.Background.EditMode as EditMode
import qs.Modules.Background.BackgroundWidgets.Calendar as CalendarWidgets
import qs.Modules.Background.BackgroundWidgets.Clock as ClockWidgets
import qs.Modules.Background.BackgroundWidgets.Components
import qs.Modules.Background.BackgroundWidgets.Images as ImageWidgets
import qs.Modules.Background.BackgroundWidgets.Media as MediaWidgets
import qs.Modules.Background.BackgroundWidgets.Personal as PersonalWidgets
import qs.Modules.Background.BackgroundWidgets.Productivity as ProductivityWidgets
import qs.Modules.Background.BackgroundWidgets.System as SystemWidgets
import qs.Modules.Background.BackgroundWidgets.Weather as WeatherWidgets

// BackgroundWidgets — unified canvas for interactive desktop widgets and visualiser on WlrLayer.Bottom.
Variants {
    id: root

    // Windows always exist once config loads so the canvas stays the desktop
    // right-click surface; per-widget Loaders gate on backgroundWidgets.enabled.
    model: MatusConfig.configLoaded ? Quickshell.screens : []

    PanelWindow {
        id: canvasWindow

        required property var modelData

        // --- Monitor & Screen State ---
        readonly property HyprlandMonitor monitor: Hyprland.monitorFor(modelData)
        readonly property bool isPrimary: modelData === Quickshell.screens[0]
        readonly property bool fullscreen: MatusHyprlandState.isMonitorFullscreen(monitor)
        // Edit-mode shrink applies only on the screen being edited
        readonly property bool _isEditScreen: isPrimary && MatusEditMode.monitor === modelData.name
        readonly property bool _editPresented: canvasWindow._isEditScreen && MatusEditMode.presented
        readonly property bool _shouldLoadWidgets: isPrimary && MatusOverlays.shellReady && MatusConfig.configLoaded && MatusConfig.backgroundWidgets.enabled && (!fullscreen || _editPresented)
        readonly property var _editTransform: _editPresented ? MatusEditMode.currentTransform : ({
                scale: 1.0,
                x: 0.0,
                y: 0.0
            })

        visible: (!fullscreen || canvasWindow._editPresented) && (isPrimary || visLoader.active)
        screen: modelData
        // Raise to Top while active in edit mode; drop immediately to Bottom on
        // exit so the expand/sweep animation finishes behind windows/overlays.
        WlrLayershell.layer: (canvasWindow._isEditScreen && MatusEditMode.active) ? WlrLayer.Top : WlrLayer.Bottom
        WlrLayershell.namespace: "matushell:bgwidgets"
        // OnDemand only while a widget edits text (todo/notes) on primary screen outside edit mode
        WlrLayershell.keyboardFocus: (canvasWindow.isPrimary && MatusState.desktopWidgetEditing && !MatusEditMode.active) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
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

        // Desktop right-click menu capture. Declared below the widget tree so
        // wrappers receive widget clicks first; empty canvas reaches this.
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.RightButton
            enabled: !MatusEditMode.active
            onClicked: mouse => MatusEditMode.openDesktopMenu(modelData.name, mouse.x, mouse.y)
        }

        // Edit mode: clicking empty canvas clears the selection and widget menu
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton
            enabled: MatusEditMode.active
            onClicked: {
                MatusEditMode.closeWidgetMenu()
                MatusEditMode.clearSelection()
            }
        }

        // Fullscreen frosted wallpaper backdrop covering open windows during edit mode
        Loader {
            anchors.fill: parent
            active: canvasWindow._editPresented

            sourceComponent: EditMode.EditModeBackdrop {
                anchors.fill: parent
            }
        }

        // Edit-mode card underlay: sharp wallpaper, clipped grid, and sweep band
        Loader {
            anchors.fill: parent
            active: canvasWindow._editPresented

            sourceComponent: EditMode.CardPoster {
                editTransform: canvasWindow._editTransform
                gridVisible: gridCanvas.dragging || MatusConfig.backgroundWidgets.alwaysShowGrid
                centerXActive: gridCanvas.centerXActive
                centerYActive: gridCanvas.centerYActive
            }
        }

        // Widgets + visualiser, captured by the frost overlay below
        Item {
            id: desktopStack

            // Explicit frame (not anchors) so the edit-mode shrink can move and
            // scale the whole stack into the card rect
            width: parent.width
            height: parent.height
            x: canvasWindow._editTransform.x
            y: canvasWindow._editTransform.y
            scale: canvasWindow._editTransform.scale
            transformOrigin: Item.TopLeft

            // Bottom audio frequency visualiser (single-FBO rounded clip during edit mode)
            ClippingRectangle {
                id: visClip

                readonly property real _editCornerRadius: (canvasWindow._editPresented && MatusEditMode.progress > 0.001) ? MatusEditMode.cardCornerRadiusForScale(canvasWindow._editTransform.scale) : 0

                anchors {
                    left: parent.left
                    right: parent.right
                    bottom: parent.bottom
                }
                height: visLoader.implicitHeight
                visible: visLoader.active && height > 0
                color: "transparent"
                topLeftRadius: height >= desktopStack.height - 1 ? visClip._editCornerRadius : 0
                topRightRadius: height >= desktopStack.height - 1 ? visClip._editCornerRadius : 0
                bottomLeftRadius: visClip._editCornerRadius
                bottomRightRadius: visClip._editCornerRadius

                Loader {
                    id: visLoader

                    anchors.fill: parent
                    // Destroyed in fullscreen unless edit mode presents the shrunken card
                    active: MatusConfig.configLoaded && MatusConfig.backgroundWidgets.enabled && MatusConfig.visualiser.enabled && MatusCavaService.enabled && (!canvasWindow.fullscreen || canvasWindow._editPresented)
                    sourceComponent: MediaWidgets.BackgroundVisualiser {}
                }
            }

            // Movable desktop widgets canvas (free-form manual positioning)
            Item {
                id: gridCanvas

                readonly property bool isWidgetCanvas: true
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

                // Array-backed entries (custom images / stickers) live in plain arrays —
                // rewrite the whole array so the config watcher persists every move, resize and drop
                function commitArrayEntry(node, key, id, patch) {
                    var arr = (node[key] || []).slice()
                    for (let i = 0; i < arr.length; i++) {
                        if (arr[i].id === id)
                            arr[i] = Object.assign({}, arr[i], patch)
                    }
                    node[key] = arr
                }

                function commitImageEntry(id, patch) {
                    gridCanvas.commitArrayEntry(MatusConfig.backgroundWidgets.customImage, "images", id, patch)
                }

                function commitStickerEntry(id, patch) {
                    gridCanvas.commitArrayEntry(MatusConfig.backgroundWidgets.sticker, "stickers", id, patch)
                }

                anchors.fill: parent
                visible: canvasWindow.isPrimary

                // Cookie clock widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.clock.cookie.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.clock.cookie
                        settingsSubPage: 1
                        logTag: "Cookie clock"
                        registryId: "clock.cookie"
                        defaultX: Math.round((canvasWindow.width - 230) / 2)
                        defaultY: Math.round((canvasWindow.height - 230) / 2)

                        ClockWidgets.CookieClock {}
                    }
                }

                // Pixel clock widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.clock.pixel.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.clock.pixel
                        settingsSubPage: 2
                        logTag: "Pixel clock"
                        registryId: "clock.pixel"
                        defaultX: Math.round((canvasWindow.width - 276) / 2)
                        defaultY: Math.round((canvasWindow.height - 252) / 2)

                        ClockWidgets.PixelClock {}
                    }
                }

                // Stacked clock widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.clock.stacked.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.clock.stacked
                        settingsSubPage: 3
                        logTag: "Stacked clock"
                        registryId: "clock.stacked"
                        defaultX: Math.round((canvasWindow.width - 230) / 2)
                        defaultY: Math.round((canvasWindow.height - 230) / 2)

                        ClockWidgets.StackedClock {}
                    }
                }

                // Smooth clock widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.clock.smooth.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.clock.smooth
                        settingsSubPage: 4
                        logTag: "Smooth clock"
                        registryId: "clock.smooth"
                        defaultX: Math.round((canvasWindow.width - 400) / 2)
                        defaultY: Math.round((canvasWindow.height - 150) / 2)

                        ClockWidgets.SmoothClock {}
                    }
                }

                // At a glance widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.atAGlance.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.atAGlance
                        settingsSubPage: 7
                        logTag: "At a Glance"
                        registryId: "atAGlance"
                        defaultX: 144
                        defaultY: 168

                        PersonalWidgets.AtAGlance {}
                    }
                }

                // Weather Card 1x1 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.weather.card.v1x1.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.weather.card.v1x1
                        settingsSubPage: 6
                        logTag: "Weather Card 1x1"
                        registryId: "weather.card.1x1"
                        defaultX: Math.round((canvasWindow.width - 420) / 2)
                        defaultY: 144

                        WeatherWidgets.WeatherCard {
                            sizeMode: "1x1"
                            style: MatusConfig.backgroundWidgets.weather.card.style
                            backgroundColorRole: MatusConfig.backgroundWidgets.weather.card.backgroundColor
                            accentColorRole: MatusConfig.backgroundWidgets.weather.card.accentColor
                            widgetScale: MatusConfig.backgroundWidgets.weather.card.v1x1.scale ?? 1.0
                        }
                    }
                }

                // Weather Card 1x2 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.weather.card.v1x2.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.weather.card.v1x2
                        settingsSubPage: 6
                        logTag: "Weather Card 1x2"
                        registryId: "weather.card.1x2"
                        defaultX: Math.round((canvasWindow.width - 420) / 2) + 36
                        defaultY: 180

                        WeatherWidgets.WeatherCard {
                            sizeMode: "1x2"
                            style: MatusConfig.backgroundWidgets.weather.card.style
                            backgroundColorRole: MatusConfig.backgroundWidgets.weather.card.backgroundColor
                            accentColorRole: MatusConfig.backgroundWidgets.weather.card.accentColor
                            widgetScale: MatusConfig.backgroundWidgets.weather.card.v1x2.scale ?? 1.0
                        }
                    }
                }

                // Weather Card 1x3 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.weather.card.v1x3.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.weather.card.v1x3
                        settingsSubPage: 6
                        logTag: "Weather Card 1x3"
                        registryId: "weather.card.1x3"
                        defaultX: Math.round((canvasWindow.width - 420) / 2) + 72
                        defaultY: 216

                        WeatherWidgets.WeatherCard {
                            sizeMode: "1x3"
                            style: MatusConfig.backgroundWidgets.weather.card.style
                            backgroundColorRole: MatusConfig.backgroundWidgets.weather.card.backgroundColor
                            accentColorRole: MatusConfig.backgroundWidgets.weather.card.accentColor
                            widgetScale: MatusConfig.backgroundWidgets.weather.card.v1x3.scale ?? 1.0
                        }
                    }
                }

                // Weather Card 2x3 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.weather.card.v2x3.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.weather.card.v2x3
                        settingsSubPage: 6
                        logTag: "Weather Card 2x3"
                        registryId: "weather.card.2x3"
                        defaultX: Math.round((canvasWindow.width - 420) / 2) + 108
                        defaultY: 252

                        WeatherWidgets.WeatherCard {
                            sizeMode: "2x3"
                            style: MatusConfig.backgroundWidgets.weather.card.style
                            backgroundColorRole: MatusConfig.backgroundWidgets.weather.card.backgroundColor
                            accentColorRole: MatusConfig.backgroundWidgets.weather.card.accentColor
                            widgetScale: MatusConfig.backgroundWidgets.weather.card.v2x3.scale ?? 1.0
                        }
                    }
                }

                // Weather pill widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.weather.pill.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.weather.pill
                        settingsSubPage: 5
                        logTag: "Weather pill"
                        registryId: "weather.pill"
                        defaultX: Math.round((canvasWindow.width - 240) / 2)
                        defaultY: 144

                        WeatherWidgets.WeatherPill {}
                    }
                }

                // Custom free-text widget (dragable, end4 port)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.customText.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.customText
                        settingsSubPage: 16
                        logTag: "Custom text"
                        registryId: "customText"
                        defaultX: 64
                        defaultY: 200

                        PersonalWidgets.CustomTextWidget {}
                    }
                }

                // Calendar 1x1 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.calendar.v1x1.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.calendar.v1x1
                        settingsSubPage: 8
                        logTag: "Calendar 1x1"
                        registryId: "calendar.1x1"
                        defaultX: Math.round((canvasWindow.width - 276) / 2)
                        defaultY: 144

                        CalendarWidgets.CalendarWidget {
                            sizeMode: "1x1"
                            style: MatusConfig.backgroundWidgets.calendar.style
                            widgetScale: MatusConfig.backgroundWidgets.calendar.v1x1.scale ?? 1.0
                        }
                    }
                }

                // Calendar 1x2 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.calendar.v1x2.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.calendar.v1x2
                        settingsSubPage: 8
                        logTag: "Calendar 1x2"
                        registryId: "calendar.1x2"
                        defaultX: Math.round((canvasWindow.width - 276) / 2) + 36
                        defaultY: 180

                        CalendarWidgets.CalendarWidget {
                            sizeMode: "1x2"
                            style: MatusConfig.backgroundWidgets.calendar.style
                            widgetScale: MatusConfig.backgroundWidgets.calendar.v1x2.scale ?? 1.0
                        }
                    }
                }

                // Calendar 2x2 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.calendar.v2x2.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.calendar.v2x2
                        settingsSubPage: 8
                        logTag: "Calendar 2x2"
                        registryId: "calendar.2x2"
                        defaultX: Math.round((canvasWindow.width - 276) / 2) + 72
                        defaultY: 216

                        CalendarWidgets.CalendarWidget {
                            sizeMode: "2x2"
                            style: MatusConfig.backgroundWidgets.calendar.style
                            widgetScale: MatusConfig.backgroundWidgets.calendar.v2x2.scale ?? 1.0
                        }
                    }
                }

                // Calendar 2x3 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.calendar.v2x3.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.calendar.v2x3
                        settingsSubPage: 8
                        logTag: "Calendar 2x3"
                        registryId: "calendar.2x3"
                        defaultX: Math.round((canvasWindow.width - 276) / 2) + 108
                        defaultY: 252

                        CalendarWidgets.CalendarWidget {
                            sizeMode: "2x3"
                            style: MatusConfig.backgroundWidgets.calendar.style
                            widgetScale: MatusConfig.backgroundWidgets.calendar.v2x3.scale ?? 1.0
                        }
                    }
                }

                // Todo 1x1 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.todo.v1x1.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.todo.v1x1
                        settingsSubPage: 9
                        logTag: "Todo 1x1"
                        registryId: "todo.1x1"
                        defaultX: Math.round((canvasWindow.width - 276) / 2)
                        defaultY: 300

                        ProductivityWidgets.TodoWidget {
                            sizeMode: "1x1"
                            style: MatusConfig.backgroundWidgets.todo.style
                            widgetScale: MatusConfig.backgroundWidgets.todo.v1x1.scale ?? 1.0
                        }
                    }
                }

                // Todo 1x2 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.todo.v1x2.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.todo.v1x2
                        settingsSubPage: 9
                        logTag: "Todo 1x2"
                        registryId: "todo.1x2"
                        defaultX: Math.round((canvasWindow.width - 276) / 2) + 36
                        defaultY: 336

                        ProductivityWidgets.TodoWidget {
                            sizeMode: "1x2"
                            style: MatusConfig.backgroundWidgets.todo.style
                            widgetScale: MatusConfig.backgroundWidgets.todo.v1x2.scale ?? 1.0
                        }
                    }
                }

                // Todo 2x2 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.todo.v2x2.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.todo.v2x2
                        settingsSubPage: 9
                        logTag: "Todo 2x2"
                        registryId: "todo.2x2"
                        defaultX: Math.round((canvasWindow.width - 276) / 2) + 72
                        defaultY: 372

                        ProductivityWidgets.TodoWidget {
                            sizeMode: "2x2"
                            style: MatusConfig.backgroundWidgets.todo.style
                            widgetScale: MatusConfig.backgroundWidgets.todo.v2x2.scale ?? 1.0
                        }
                    }
                }

                // Todo 2x3 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.todo.v2x3.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.todo.v2x3
                        settingsSubPage: 9
                        logTag: "Todo 2x3"
                        registryId: "todo.2x3"
                        defaultX: Math.round((canvasWindow.width - 276) / 2) + 108
                        defaultY: 408

                        ProductivityWidgets.TodoWidget {
                            sizeMode: "2x3"
                            style: MatusConfig.backgroundWidgets.todo.style
                            widgetScale: MatusConfig.backgroundWidgets.todo.v2x3.scale ?? 1.0
                        }
                    }
                }

                // Notes 1x1 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.notes.v1x1.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.notes.v1x1
                        settingsSubPage: 10
                        logTag: "Notes 1x1"
                        registryId: "notes.1x1"
                        defaultX: Math.round((canvasWindow.width - 276) / 2)
                        defaultY: 440

                        ProductivityWidgets.NotesWidget {
                            sizeMode: "1x1"
                            style: MatusConfig.backgroundWidgets.notes.style
                            widgetScale: MatusConfig.backgroundWidgets.notes.v1x1.scale ?? 1.0
                        }
                    }
                }

                // Notes 1x2 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.notes.v1x2.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.notes.v1x2
                        settingsSubPage: 10
                        logTag: "Notes 1x2"
                        registryId: "notes.1x2"
                        defaultX: Math.round((canvasWindow.width - 276) / 2) + 36
                        defaultY: 476

                        ProductivityWidgets.NotesWidget {
                            sizeMode: "1x2"
                            style: MatusConfig.backgroundWidgets.notes.style
                            widgetScale: MatusConfig.backgroundWidgets.notes.v1x2.scale ?? 1.0
                        }
                    }
                }

                // Notes 2x2 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.notes.v2x2.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.notes.v2x2
                        settingsSubPage: 10
                        logTag: "Notes 2x2"
                        registryId: "notes.2x2"
                        defaultX: Math.round((canvasWindow.width - 276) / 2) + 72
                        defaultY: 512

                        ProductivityWidgets.NotesWidget {
                            sizeMode: "2x2"
                            style: MatusConfig.backgroundWidgets.notes.style
                            widgetScale: MatusConfig.backgroundWidgets.notes.v2x2.scale ?? 1.0
                        }
                    }
                }

                // Productivity timers widget (dragable, end4 port)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.timers.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.timers
                        settingsSubPage: 11
                        logTag: "Timers"
                        registryId: "timers"
                        defaultX: Math.round((canvasWindow.width - 420) / 2)
                        defaultY: 560

                        ProductivityWidgets.TimersWidget {
                            vertical: MatusConfig.backgroundWidgets.timers.vertical
                        }
                    }
                }

                // System resources widget — Grouped / Inline mode
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.resources.enabled && !MatusConfig.backgroundWidgets.resources.freePositioning

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.resources
                        settingsSubPage: 12
                        logTag: "Resources"
                        registryId: "resources"
                        defaultX: Math.round((canvasWindow.width - 420) / 2)
                        defaultY: 700

                        SystemWidgets.ResourcesWidget {
                            vertical: MatusConfig.backgroundWidgets.resources.vertical
                        }
                    }
                }

                // CPU Resource Card — Free mode
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.resources.enabled && MatusConfig.backgroundWidgets.resources.freePositioning && MatusConfig.backgroundWidgets.resources.showCpu

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.resources
                        settingsSubPage: 12
                        logTag: "CPU card"
                        posXKey: "cpuX"
                        registryId: "resources"
                        posYKey: "cpuY"
                        defaultX: cfg.x >= 0 ? cfg.x : Math.round((canvasWindow.width - 420) / 2)
                        defaultY: cfg.y >= 0 ? cfg.y : 700

                        SystemWidgets.ResourcesWidget {
                            cardType: "cpu"
                        }
                    }
                }

                // RAM Resource Card — Free mode
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.resources.enabled && MatusConfig.backgroundWidgets.resources.freePositioning && MatusConfig.backgroundWidgets.resources.showRam

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.resources
                        settingsSubPage: 12
                        logTag: "RAM card"
                        posXKey: "ramX"
                        registryId: "resources"
                        posYKey: "ramY"
                        defaultX: (cfg.x >= 0 ? cfg.x : Math.round((canvasWindow.width - 420) / 2)) + 144
                        defaultY: cfg.y >= 0 ? cfg.y : 700

                        SystemWidgets.ResourcesWidget {
                            cardType: "ram"
                        }
                    }
                }

                // GPU Resource Card — Free mode
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.resources.enabled && MatusConfig.backgroundWidgets.resources.freePositioning && MatusConfig.backgroundWidgets.resources.showGpu

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.resources
                        settingsSubPage: 12
                        logTag: "GPU card"
                        posXKey: "gpuX"
                        registryId: "resources"
                        posYKey: "gpuY"
                        defaultX: (cfg.x >= 0 ? cfg.x : Math.round((canvasWindow.width - 420) / 2)) + 288
                        defaultY: cfg.y >= 0 ? cfg.y : 700

                        SystemWidgets.ResourcesWidget {
                            cardType: "gpu"
                        }
                    }
                }

                // Storage / Disk Resource Card — Free mode
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.resources.enabled && MatusConfig.backgroundWidgets.resources.freePositioning && MatusConfig.backgroundWidgets.resources.showDisk

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.resources
                        settingsSubPage: 12
                        logTag: "Disk card"
                        posXKey: "diskX"
                        registryId: "resources"
                        posYKey: "diskY"
                        defaultX: (cfg.x >= 0 ? cfg.x : Math.round((canvasWindow.width - 420) / 2)) + 432
                        defaultY: cfg.y >= 0 ? cfg.y : 700

                        SystemWidgets.ResourcesWidget {
                            cardType: "disk"
                        }
                    }
                }

                // Battery Resource Card — Free mode
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.resources.enabled && MatusConfig.backgroundWidgets.resources.freePositioning && MatusConfig.backgroundWidgets.resources.showBattery

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.resources
                        settingsSubPage: 12
                        logTag: "Battery card"
                        posXKey: "batteryX"
                        registryId: "resources"
                        posYKey: "batteryY"
                        defaultX: (cfg.x >= 0 ? cfg.x : Math.round((canvasWindow.width - 420) / 2)) + 576
                        defaultY: cfg.y >= 0 ? cfg.y : 700

                        SystemWidgets.ResourcesWidget {
                            cardType: "battery"
                        }
                    }
                }

                // User Card 1x1 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.usercard.v1x1.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.usercard.v1x1
                        settingsSubPage: 17
                        logTag: "User Card 1x1"
                        registryId: "usercard.1x1"
                        defaultX: Math.round((canvasWindow.width - 276) / 2)
                        defaultY: 560

                        PersonalWidgets.UserCardWidget {
                            sizeMode: "1x1"
                            style: MatusConfig.backgroundWidgets.usercard.style
                            widgetScale: MatusConfig.backgroundWidgets.usercard.v1x1.scale ?? 1.0
                        }
                    }
                }

                // User Card 1x2 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.usercard.v1x2.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.usercard.v1x2
                        settingsSubPage: 17
                        logTag: "User Card 1x2"
                        registryId: "usercard.1x2"
                        defaultX: Math.round((canvasWindow.width - 276) / 2) + 36
                        defaultY: 596

                        PersonalWidgets.UserCardWidget {
                            sizeMode: "1x2"
                            style: MatusConfig.backgroundWidgets.usercard.style
                            widgetScale: MatusConfig.backgroundWidgets.usercard.v1x2.scale ?? 1.0
                        }
                    }
                }

                // User Card 2x2 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.usercard.v2x2.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.usercard.v2x2
                        settingsSubPage: 17
                        logTag: "User Card 2x2"
                        registryId: "usercard.2x2"
                        defaultX: Math.round((canvasWindow.width - 276) / 2) + 72
                        defaultY: 632

                        PersonalWidgets.UserCardWidget {
                            sizeMode: "2x2"
                            style: MatusConfig.backgroundWidgets.usercard.style
                            widgetScale: MatusConfig.backgroundWidgets.usercard.v2x2.scale ?? 1.0
                        }
                    }
                }

                // User Card 2x3 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.usercard.v2x3.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.usercard.v2x3
                        settingsSubPage: 17
                        logTag: "User Card 2x3"
                        registryId: "usercard.2x3"
                        defaultX: Math.round((canvasWindow.width - 276) / 2) + 108
                        defaultY: 668

                        PersonalWidgets.UserCardWidget {
                            sizeMode: "2x3"
                            style: MatusConfig.backgroundWidgets.usercard.style
                            widgetScale: MatusConfig.backgroundWidgets.usercard.v2x3.scale ?? 1.0
                        }
                    }
                }

                // Media Player 1x1 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.media.v1x1.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.media.v1x1
                        settingsSubPage: 13
                        logTag: "Media Player 1x1"
                        registryId: "media.1x1"
                        defaultX: Math.round((canvasWindow.width - 420) / 2)
                        defaultY: 700

                        MediaWidgets.MediaWidget {
                            sizeMode: "1x1"
                            style: MatusConfig.backgroundWidgets.media.style
                            backgroundMode: MatusConfig.backgroundWidgets.media.backgroundMode || "art"
                            widgetScale: MatusConfig.backgroundWidgets.media.v1x1.scale ?? 1.0
                        }
                    }
                }

                // Media Player 1x2 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.media.v1x2.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.media.v1x2
                        settingsSubPage: 13
                        logTag: "Media Player 1x2"
                        registryId: "media.1x2"
                        defaultX: Math.round((canvasWindow.width - 420) / 2) + 36
                        defaultY: 736

                        MediaWidgets.MediaWidget {
                            sizeMode: "1x2"
                            style: MatusConfig.backgroundWidgets.media.style
                            backgroundMode: MatusConfig.backgroundWidgets.media.backgroundMode || "art"
                            widgetScale: MatusConfig.backgroundWidgets.media.v1x2.scale ?? 1.0
                        }
                    }
                }

                // Media Player 2x2 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.media.v2x2.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.media.v2x2
                        settingsSubPage: 13
                        logTag: "Media Player 2x2"
                        registryId: "media.2x2"
                        defaultX: Math.round((canvasWindow.width - 420) / 2) + 72
                        defaultY: 772

                        MediaWidgets.MediaWidget {
                            sizeMode: "2x2"
                            style: MatusConfig.backgroundWidgets.media.style
                            backgroundMode: MatusConfig.backgroundWidgets.media.backgroundMode || "art"
                            widgetScale: MatusConfig.backgroundWidgets.media.v2x2.scale ?? 1.0
                        }
                    }
                }

                // Media Player 1x3 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.media.v1x3.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.media.v1x3
                        settingsSubPage: 13
                        logTag: "Media Player 1x3"
                        registryId: "media.1x3"
                        defaultX: Math.round((canvasWindow.width - 420) / 2) + 108
                        defaultY: 808

                        MediaWidgets.MediaWidget {
                            sizeMode: "1x3"
                            style: MatusConfig.backgroundWidgets.media.style
                            backgroundMode: MatusConfig.backgroundWidgets.media.backgroundMode || "art"
                            widgetScale: MatusConfig.backgroundWidgets.media.v1x3.scale ?? 1.0
                        }
                    }
                }

                // Media Player 2x3 widget (dragable)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.media.v2x3.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        cfg: MatusConfig.backgroundWidgets.media.v2x3
                        settingsSubPage: 13
                        logTag: "Media Player 2x3"
                        registryId: "media.2x3"
                        defaultX: Math.round((canvasWindow.width - 420) / 2) + 144
                        defaultY: 844

                        MediaWidgets.MediaWidget {
                            sizeMode: "2x3"
                            style: MatusConfig.backgroundWidgets.media.style
                            backgroundMode: MatusConfig.backgroundWidgets.media.backgroundMode || "art"
                            widgetScale: MatusConfig.backgroundWidgets.media.v2x3.scale ?? 1.0
                        }
                    }
                }

                // Lyrics widget (dragable, native font sizing exception to GPU scaling)
                Loader {
                    active: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.lyrics.enabled

                    sourceComponent: BackgroundWidgetEntry {
                        id: lyricsEntry

                        cfg: MatusConfig.backgroundWidgets.lyrics
                        settingsSubPage: 19
                        logTag: "Lyrics"
                        registryId: "lyrics"
                        modeKey: "size"
                        defaultMode: "medium"
                        availableModes: ["small", "medium", "large"]
                        resizable: false
                        defaultX: Math.round((canvasWindow.width - 420) / 2)
                        defaultY: Math.round((canvasWindow.height - 330) / 2)

                        MediaWidgets.LyricsWidget {
                            locked: lyricsEntry.locked && !MatusEditMode.active
                        }
                    }
                }

                // Custom images (dragable, end4 port): one wrapper per pinned entry
                Repeater {
                    model: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.customImage.enabled ? (MatusConfig.backgroundWidgets.customImage.images || []) : []

                    delegate: BackgroundWidgetEntry {
                        id: imageWrapper

                        required property var modelData

                        cfg: imageWrapper.modelData
                        logTag: "Custom image"
                        registryId: imageWrapper.modelData.id ? ("customImage:" + imageWrapper.modelData.id) : ""
                        settingsSubPage: 15
                        defaultX: Math.round((gridCanvas.width - 200) / 2)
                        defaultY: 200
                        resizable: true
                        resizeMode: "2x3"

                        onPositionCommitted: (newX, newY) => {
                            if (MatusEditMode.active && imageWrapper.registryId !== "")
                                MatusEditMode.patchWidget(imageWrapper.registryId, {
                                    x: newX,
                                    y: newY
                                }, {
                                    x: imageWrapper.dragStartX,
                                    y: imageWrapper.dragStartY
                                })
                            else
                                gridCanvas.commitImageEntry(imageWrapper.modelData.id, {
                                    x: newX,
                                    y: newY
                                })
                        }

                        onResizeCommitted: (newScale, newX, newY, posChanged) => {
                            var patch = {
                                scale: newScale
                            }
                            var undoPatch = {
                                scale: imageWrapper.resizeStartScale
                            }
                            if (posChanged) {
                                patch.x = newX
                                patch.y = newY
                                undoPatch.x = imageWrapper.dragStartX
                                undoPatch.y = imageWrapper.dragStartY
                            }
                            if (MatusEditMode.active && imageWrapper.registryId !== "")
                                MatusEditMode.patchWidget(imageWrapper.registryId, patch, undoPatch)
                            else
                                gridCanvas.commitImageEntry(imageWrapper.modelData.id, patch)
                        }

                        ImageWidgets.CustomImageWidget {
                            id: imageComp

                            widgetScale: imageWrapper.widgetScale
                            imagePath: imageWrapper.modelData.path || ""
                            widgetSize: imageWrapper.modelData.size || 200
                            shapeName: imageWrapper.modelData.shape || "Rounded"
                            cornerRadius: imageWrapper.modelData.cornerRadius !== undefined ? imageWrapper.modelData.cornerRadius : 24
                            editMode: !gridCanvas.locked || MatusEditMode.active
                            onPathDropped: cleanPath => {
                                gridCanvas.commitImageEntry(imageWrapper.modelData.id, {
                                    path: cleanPath
                                })
                            }
                        }
                    }
                }

                // Sticker widgets (dragable, end4 port): one wrapper per sticker entry
                Repeater {
                    model: canvasWindow._shouldLoadWidgets && MatusConfig.backgroundWidgets.sticker.enabled ? (MatusConfig.backgroundWidgets.sticker.stickers || []) : []

                    delegate: BackgroundWidgetEntry {
                        id: stickerWrapper

                        required property var modelData

                        cfg: stickerWrapper.modelData
                        logTag: "Sticker"
                        registryId: stickerWrapper.modelData.id ? ("sticker:" + stickerWrapper.modelData.id) : ""
                        settingsSubPage: 18
                        defaultX: Math.round((gridCanvas.width - 200) / 2)
                        defaultY: 300
                        resizable: true
                        resizeMode: "2x3"

                        onPositionCommitted: (newX, newY) => {
                            if (MatusEditMode.active && stickerWrapper.registryId !== "")
                                MatusEditMode.patchWidget(stickerWrapper.registryId, {
                                    x: newX,
                                    y: newY
                                }, {
                                    x: stickerWrapper.dragStartX,
                                    y: stickerWrapper.dragStartY
                                })
                            else
                                gridCanvas.commitStickerEntry(stickerWrapper.modelData.id, {
                                    x: newX,
                                    y: newY
                                })
                        }

                        onResizeCommitted: (newScale, newX, newY, posChanged) => {
                            var patch = {
                                scale: newScale
                            }
                            var undoPatch = {
                                scale: stickerWrapper.resizeStartScale
                            }
                            if (posChanged) {
                                patch.x = newX
                                patch.y = newY
                                undoPatch.x = stickerWrapper.dragStartX
                                undoPatch.y = stickerWrapper.dragStartY
                            }
                            if (MatusEditMode.active && stickerWrapper.registryId !== "")
                                MatusEditMode.patchWidget(stickerWrapper.registryId, patch, undoPatch)
                            else
                                gridCanvas.commitStickerEntry(stickerWrapper.modelData.id, patch)
                        }

                        PersonalWidgets.StickerWidget {
                            id: stickerComp

                            widgetScale: stickerWrapper.widgetScale
                            imagePath: stickerWrapper.modelData.path || ""
                            widgetSize: stickerWrapper.modelData.size || 200
                            outlineWidth: stickerWrapper.modelData.outlineWidth !== undefined ? stickerWrapper.modelData.outlineWidth : 8
                            glowColor: stickerWrapper.modelData.glowColor || "white"
                            editMode: !gridCanvas.locked || MatusEditMode.active
                            onPathDropped: cleanPath => {
                                gridCanvas.commitStickerEntry(stickerWrapper.modelData.id, {
                                    path: cleanPath
                                })
                            }
                        }
                    }
                }

                // Alignment tile grid lines for normal non-edit dragging (edit mode
                // renders its swept grid clipped inside CardPoster).
                Loader {
                    anchors.fill: parent
                    z: -1
                    active: canvasWindow.isPrimary && !MatusEditMode.presented && gridCanvas.dragging
                    sourceComponent: WidgetGridLines {
                        centerXActive: gridCanvas.centerXActive
                        centerYActive: gridCanvas.centerYActive
                    }
                }
            }
        }

        // Frost overlay: blurs widgets + visualiser while windows are open on this monitor.
        // Skipped in walld mode (matushell:frost handles it) and during edit mode/exit
        // (desktopStack is transformed into CardPoster, so an unscaled capture would duplicate it).
        WindowBlur {
            anchors.fill: parent
            sourceItem: desktopStack
            blurActive: !canvasWindow._editPresented && (canvasWindow.isPrimary || visLoader.active) && MatusHyprlandState.windowBlurActive(canvasWindow.monitor, canvasWindow.fullscreen)
        }
    }
}
