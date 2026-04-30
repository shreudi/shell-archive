pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property int brightness: 0
    property int maxBrightness: 100
    property string deviceName: ""

    signal brightnessChanged(int value)

    Component.onCompleted: {
        _detectDevice()
    }

    function _detectDevice() {
        detectProc.running = true
    }

    Process {
        id: detectProc
        command: ["brightnessctl", "-m", "info"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                if (lines.length > 0) {
                    const parts = lines[0].split(",")
                    if (parts.length >= 4) {
                        root.deviceName = parts[0].trim()
                        const maxVal = parseInt(parts[3].trim())
                        if (!isNaN(maxVal))
                            root.maxBrightness = maxVal
                    }
                    if (parts.length >= 3) {
                        const current = parseInt(parts[2].trim())
                        if (!isNaN(current)) {
                            root.brightness = Math.round(current / root.maxBrightness * 100)
                            root.brightnessChanged(root.brightness)
                        }
                    }
                }
            }
        }
    }

    Process {
        id: getProc
        command: ["brightnessctl", "info", "-m"]
        running: false

        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n")
                if (lines.length > 0) {
                    const parts = lines[0].split(",")
                    if (parts.length >= 3) {
                        const current = parseInt(parts[2].trim())
                        if (!isNaN(current)) {
                            root.brightness = Math.round(current / root.maxBrightness * 100)
                            root.brightnessChanged(root.brightness)
                        }
                    }
                }
            }
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: getProc.running = true
    }

    function setBrightness(value) {
        const clamped = Math.max(0, Math.min(100, value))
        setProc.command = ["brightnessctl", "set", clamped + "%"]
        setProc.running = true
    }

    function incrementBrightness(delta) {
        incProc.command = ["brightnessctl", "set", delta + "%+"]
        incProc.running = true
    }

    function decrementBrightness(delta) {
        decProc.command = ["brightnessctl", "set", delta + "%-"]
        decProc.running = true
    }

    Process {
        id: setProc
        running: false
        onExited: getProc.running = true
    }

    Process {
        id: incProc
        running: false
        onExited: getProc.running = true
    }

    Process {
        id: decProc
        running: false
        onExited: getProc.running = true
    }
}
