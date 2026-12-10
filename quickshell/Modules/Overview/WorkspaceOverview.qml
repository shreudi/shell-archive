pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.Core
import qs.Services
import qs.Components.Animations

Item {
    id: root

    property real progress: 0
    property real surfaceOpacity: 1.0
    property bool isClosing: false
    property int hyprRounding: Theming.radiusLg
    readonly property bool isActive: progress > 0 || _gestureActive
    readonly property bool isFading: fadeAnim.running
    property bool _windowsLoaded: false
    property bool _windowsActive: false
    property bool _gestureActive: false
    property bool _gesturePrimed: false
    property bool _needsWorkspaceSettle: false
    property real _gestureBase: 0

    function toggle() {
        if (root.progress > 0.5)
            root.close(false)
        else
            root.open()
    }

    function open() {
        root.isClosing = false
        root._needsWorkspaceSettle = false
        root._windowsLoaded = true
        settleTimer.stop()
        fadeAnim.stop()
        root.surfaceOpacity = 1.0
        MatusOverlays.flushOverlays()
        root._windowsActive = true
        root.setProgress(1.0, MatusMotion.durationDefaultSpatial, false)
    }

    function close(needsSettle) {
        root._needsWorkspaceSettle = !!needsSettle
        root.isClosing = true
        root.setProgress(0.0, MatusMotion.durationNormal, true)
    }

    function setProgress(value, duration, isClosing) {
        const target = Math.max(0.0, Math.min(1.0, value))
        if (target > 0) {
            root.isClosing = false
            settleTimer.stop()
            fadeAnim.stop()
            root.surfaceOpacity = 1.0
            root._windowsActive = true
        } else if (isClosing) {
            root.isClosing = true
        }

        if (duration > 0) {
            settleTimer.stop()
            fadeAnim.stop()
            if (target > 0)
                root.surfaceOpacity = 1.0
            progressAnim.stop()
            progressAnim.duration = duration
            progressAnim.to = target
            progressAnim.easing.bezierCurve = isClosing ? MatusMotion.curveStandardDecel : MatusMotion.curveDefaultSpatial
            progressAnim.start()
        } else {
            progressAnim.stop()
            root.progress = target
            if (target <= 0 && !root._gestureActive)
                settleTimer.restart()
        }
    }

    function applyGestureSample(text) {
        const parts = String(text).trim().split(/\s+/)
        if (parts.length < 2)
            return
        const value = parseFloat(parts[1])
        if (isNaN(value))
            return

        // Release: value is velocity
        if (parts[0] !== "1") {
            root.finishGesture(value)
            return
        }

        // Gesture active: follow finger displacement
        if (!root._gestureActive) {
            root._gestureActive = true
            root._windowsLoaded = true
            root._windowsActive = true
            root.isClosing = false
            settleTimer.stop()
            fadeAnim.stop()
            root.surfaceOpacity = 1.0
            root._gestureBase = root.progress
            MatusOverlays.flushOverlays()
            if (root.progress <= 0)
                root.progress = 0.0001
        }
        root.setProgress(root._gestureBase + value, 0, false)
    }

    function finishGesture(velocity) {
        if (!root._gestureActive)
            return
        root._gestureActive = false

        const projected = root.progress + velocity * 0.18
        const target = projected >= 0.5 ? 1.0 : 0.0
        const isClosing = target <= 0.0
        root.isClosing = isClosing
        const speed = Math.abs(velocity)
        const distance = Math.abs(target - root.progress)
        const animDuration = Math.max(140, Math.min(360, speed > 0 ? (distance / speed * 1000) : (isClosing ? MatusMotion.durationNormal : 250)))
        root.setProgress(target, animDuration, isClosing)
    }

    function requestHyprRounding() {
        MatusDaemonService.hyprGetOption("decoration:rounding")
    }

    Component.onCompleted: {
        if (MatusDaemonService.isConnected)
            root.requestHyprRounding()
    }

    // Progress animation
    NumberAnimation {
        id: progressAnim

        target: root
        property: "progress"
        duration: MatusMotion.durationDefaultSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: MatusMotion.curveDefaultSpatial

        onFinished: {
            if (root.progress <= 0.001 && !root._gestureActive) {
                root.progress = 0
                if (root._needsWorkspaceSettle) {
                    settleTimer.restart()
                } else {
                    root._windowsActive = false
                    root._windowsLoaded = false
                    root.isClosing = false
                    root._needsWorkspaceSettle = false
                }
            }
        }
    }

    // Settle timer: holds the fully-settled window and wallpaper surface before unmapping,
    // guaranteeing compositor workspace-switching animations are 100% complete underneath.
    Timer {
        id: settleTimer

        interval: MatusMotion.durationMedium1
        repeat: false
        onTriggered: {
            if (root.progress <= 0.001 && !root._gestureActive)
                fadeAnim.start()
        }
    }

    // Fade animation: dissolves the overview screencopy and wallpaper backing to reveal the live desktop
    NumberAnimation {
        id: fadeAnim

        target: root
        property: "surfaceOpacity"
        to: 0.0
        duration: MatusMotion.durationDefaultEffects
        easing.type: Easing.BezierSpline
        easing.bezierCurve: MatusMotion.curveDefaultEffects

        onFinished: {
            if (root.progress <= 0.001 && !root._gestureActive) {
                root._windowsActive = false
                root._windowsLoaded = false
                root.isClosing = false
                root._needsWorkspaceSettle = false
                Qt.callLater(() => {
                    if (!root._windowsActive)
                        root.surfaceOpacity = 1.0
                })
            }
        }
    }

    // Gesture bridge: read streaming gesture events from POSIX shm non-blockingly
    FileView {
        id: gestureFile

        path: "/dev/shm/matus-overview"
        blockLoading: false
        watchChanges: true

        onTextChanged: {
            if (!root._gesturePrimed) {
                root._gesturePrimed = true
                return
            }
            root.applyGestureSample(gestureFile.text())
        }
    }

    // Query Hyprland window rounding via daemon socket (cached at boot and on config reload)
    Connections {
        function onIsConnectedChanged() {
            if (MatusDaemonService.isConnected)
                root.requestHyprRounding()
        }

        function onHyprOptionReceived(option, data) {
            if (option === "decoration:rounding" && data && typeof data.int === "number")
                root.hyprRounding = data.int
        }

        target: MatusDaemonService
    }

    // Refresh rounding when Hyprland config reloads
    Connections {
        function onRawEvent(event) {
            if (event.name === "configreloaded")
                root.requestHyprRounding()
        }

        target: Hyprland
    }

    // Flush fullscreen overview windows on sleep/lock to release RAM/VRAM
    Connections {
        function onSleepRequested() {
            root._windowsActive = false
            root._windowsLoaded = false
        }

        target: MatusIdleService
    }

    Connections {
        function onLockedChanged() {
            if (MatusLockService.locked) {
                root._windowsActive = false
                root._windowsLoaded = false
            }
        }

        target: MatusLockService
    }

    // Listen to global toggle requests
    Connections {
        function onToggleOverview() {
            root.toggle()
        }

        function onOpenOverview() {
            root.open()
        }

        function onCloseOverview() {
            root.close()
        }

        target: MatusOverlays
    }

    // Multi-monitor instances gated by LazyLoader
    LazyLoader {
        id: overviewLoader

        active: root._windowsLoaded

        Item {
            Variants {
                model: Quickshell.screens

                OverviewWindow {
                    required property ShellScreen modelData

                    overviewScreen: modelData
                    progress: root.progress
                    surfaceOpacity: root.surfaceOpacity
                    isFading: root.isFading
                    isClosing: root.isClosing
                    gestureActive: root._gestureActive
                    isActive: root._windowsActive
                    windowRounding: root.hyprRounding

                    onCloseRequested: root.close(false)
                    onWindowActivated: function (switchedWorkspace) {
                        root.close(switchedWorkspace)
                    }
                }
            }
        }
    }
}
