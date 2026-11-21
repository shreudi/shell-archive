pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import qs.Core
import qs.Components.Animations

Item {
    id: root

    property real progress: 0
    readonly property bool isActive: progress > 0 || _gestureActive
    property bool _gestureActive: false
    property bool _gesturePrimed: false
    property real _gestureBase: 0

    function toggle() {
        if (root.progress > 0.5)
            root.close()
        else
            root.open()
    }

    function open() {
        MatusOverlays.flushOverlays()
        root.setProgress(1.0, MatusMotion.durationDefaultSpatial)
    }

    function close() {
        root.setProgress(0.0, MatusMotion.durationDefaultSpatial)
    }

    function setProgress(value, duration) {
        const target = Math.max(0.0, Math.min(1.0, value))
        if (duration > 0) {
            progressAnim.stop()
            progressAnim.duration = duration
            progressAnim.to = target
            progressAnim.start()
        } else {
            progressAnim.stop()
            root.progress = target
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
            root._gestureBase = root.progress
            MatusOverlays.flushOverlays()
            if (root.progress <= 0)
                root.progress = 0.0001
        }
        root.setProgress(root._gestureBase + value, 0)
    }

    function finishGesture(velocity) {
        if (!root._gestureActive)
            return
        root._gestureActive = false

        const projected = root.progress + velocity * 0.18
        const target = projected >= 0.5 ? 1.0 : 0.0
        const speed = Math.abs(velocity)
        const distance = Math.abs(target - root.progress)
        const animDuration = Math.max(140, Math.min(360, speed > 0 ? (distance / speed * 1000) : 250))
        root.setProgress(target, animDuration)
    }

    // Progress animation
    MatusAnim {
        id: progressAnim

        target: root
        property: "progress"
        type: MatusAnim.DefaultSpatial
    }

    // Gesture bridge: read streaming gesture events from POSIX shm
    FileView {
        id: gestureFile

        path: "/dev/shm/matus-overview"
        blockLoading: true
        watchChanges: true

        onFileChanged: reload()
        onTextChanged: {
            if (!root._gesturePrimed) {
                root._gesturePrimed = true
                return
            }
            root.applyGestureSample(gestureFile.text())
        }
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

    // Multi-monitor instances
    Variants {
        model: Quickshell.screens

        OverviewWindow {
            required property ShellScreen modelData

            overviewScreen: modelData
            progress: root.progress
            isActive: root.isActive

            onCloseRequested: root.close()
            onWindowActivated: root.close()
        }
    }
}
