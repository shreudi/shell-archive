pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import Quickshell.Services.Pipewire
import qs.Core

Item {
    id: root

    property bool hasOutput: false
    property bool hasInput: false
    property int outputVolume: 0
    property bool outputMuted: false
    property int inputVolume: 0
    property bool inputMuted: false
    property bool updating: false

    readonly property string defaultSinkDescription: Pipewire.defaultAudioSink ? (Pipewire.defaultAudioSink.description || Pipewire.defaultAudioSink.name || "") : ""
    readonly property string defaultSourceDescription: Pipewire.defaultAudioSource ? (Pipewire.defaultAudioSource.description || Pipewire.defaultAudioSource.name || "") : ""

    function refresh() {
        if (updating)
            return;
        updating = true;
        sinkVolProc.running = true;
        sourceVolProc.running = true;
        Qt.callLater(() => {
            updating = false;
        });
    }

    function setOutputVolume(percent) {
        const clamped = Math.max(0, Math.min(150, percent));
        MatusLogger.log("Aud", "Setting output volume to " + clamped + "%");
        const vol = (clamped / 100).toFixed(2);
        setSinkVolProc.command = ["sh", "-c", "wpctl set-volume @DEFAULT_AUDIO_SINK@ " + vol + " 2>/dev/null"];
        setSinkVolProc.running = true;
    }

    function toggleOutputMute() {
        MatusLogger.log("Aud", "Toggling output mute");
        setSinkVolProc.command = ["sh", "-c", "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle 2>/dev/null"];
        setSinkVolProc.running = true;
    }

    function setInputVolume(percent) {
        const clamped = Math.max(0, Math.min(100, percent));
        MatusLogger.log("Aud", "Setting input volume to " + clamped + "%");
        const vol = (clamped / 100).toFixed(2);
        setSourceVolProc.command = ["sh", "-c", "wpctl set-volume @DEFAULT_AUDIO_SOURCE@ " + vol + " 2>/dev/null"];
        setSourceVolProc.running = true;
    }

    function toggleInputMute() {
        MatusLogger.log("Aud", "Toggling input mute");
        setSourceVolProc.command = ["sh", "-c", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle 2>/dev/null"];
        setSourceVolProc.running = true;
    }

    function setDefaultSink(node) {
        if (!node)
            return;

        MatusLogger.log("Aud", "Setting default sink to: " + (node.description || node.name));
        Pipewire.preferredDefaultAudioSink = node;
        refreshDelay.start();
    }

    function setDefaultSource(node) {
        if (!node)
            return;

        MatusLogger.log("Aud", "Setting default source to: " + (node.description || node.name));
        Pipewire.preferredDefaultAudioSource = node;
        refreshDelay.start();
    }

    Timer {
        id: refreshDelay
        interval: 500
        onTriggered: root.refresh()
    }

    Component.onCompleted: refresh()

    Process {
        id: sinkVolProc

        command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = this.text.trim();
                const match = out.match(/Volume:\s*([\d.]+)/);
                if (match) {
                    root.outputVolume = Math.round(parseFloat(match[1]) * 100);
                    root.hasOutput = true;
                }
                root.outputMuted = out.indexOf("[MUTED]") !== -1;
            }
        }
    }

    Process {
        id: sourceVolProc

        command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SOURCE@ 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = this.text.trim();
                const match = out.match(/Volume:\s*([\d.]+)/);
                if (match) {
                    root.inputVolume = Math.round(parseFloat(match[1]) * 100);
                    root.hasInput = true;
                }
                root.inputMuted = out.indexOf("[MUTED]") !== -1;
            }
        }
    }

    Process {
        id: setSinkVolProc

        stdout: StdioCollector {
            onStreamFinished: root.refresh()
        }
        onExited: root.refresh()
    }

    Process {
        id: setSourceVolProc

        stdout: StdioCollector {
            onStreamFinished: root.refresh()
        }
        onExited: root.refresh()
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
}
