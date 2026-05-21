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
    property int _targetOutputVolume: -1
    property int _targetInputVolume: -1
    property int _lastOutputMuteToggle: 0
    property int _lastInputMuteToggle: 0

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
        const clamped = Math.max(0, Math.min(100, percent));
        MatusLogger.log("Aud", "Setting output volume to " + clamped + "%");
        root.outputVolume = clamped;
        root._targetOutputVolume = clamped;
        if (root.outputMuted)
            root.outputMuted = false;

        pollTimer.restart();
        setSinkDebounce.restart();
    }

    function toggleOutputMute() {
        root.outputMuted = !root.outputMuted;
        root._lastOutputMuteToggle = Date.now();
        MatusLogger.log("Aud", "Toggling output mute to " + root.outputMuted);
        pollTimer.restart();
        const muteArg = root.outputMuted ? "1" : "0";
        setSinkVolProc.command = ["sh", "-c", "wpctl set-mute @DEFAULT_AUDIO_SINK@ " + muteArg + " 2>/dev/null"];
        setSinkVolProc.running = true;
    }

    function setInputVolume(percent) {
        const clamped = Math.max(0, Math.min(100, percent));
        MatusLogger.log("Aud", "Setting input volume to " + clamped + "%");
        root.inputVolume = clamped;
        root._targetInputVolume = clamped;
        if (root.inputMuted)
            root.inputMuted = false;

        pollTimer.restart();
        setSourceDebounce.restart();
    }

    function toggleInputMute() {
        root.inputMuted = !root.inputMuted;
        root._lastInputMuteToggle = Date.now();
        MatusLogger.log("Aud", "Toggling input mute to " + root.inputMuted);
        pollTimer.restart();
        const muteArg = root.inputMuted ? "1" : "0";
        setSourceVolProc.command = ["sh", "-c", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ " + muteArg + " 2>/dev/null"];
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

    Component.onCompleted: refresh()

    Timer {
        id: refreshDelay

        interval: 500
        onTriggered: root.refresh()
    }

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
                if (Date.now() - root._lastOutputMuteToggle > 500)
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
                if (Date.now() - root._lastInputMuteToggle > 500)
                    root.inputMuted = out.indexOf("[MUTED]") !== -1;
            }
        }
    }

    MatusDebounce {
        id: setSinkDebounce

        interval: 50
        onTriggered: {
            const vol = (root._targetOutputVolume / 100).toFixed(2);
            setSinkVolProc.command = ["sh", "-c", "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0 2>/dev/null; wpctl set-volume @DEFAULT_AUDIO_SINK@ " + vol + " 2>/dev/null"];
            setSinkVolProc.running = true;
        }
    }

    MatusDebounce {
        id: setSourceDebounce

        interval: 50
        onTriggered: {
            const vol = (root._targetInputVolume / 100).toFixed(2);
            setSourceVolProc.command = ["sh", "-c", "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ 0 2>/dev/null; wpctl set-volume @DEFAULT_AUDIO_SOURCE@ " + vol + " 2>/dev/null"];
            setSourceVolProc.running = true;
        }
    }

    Process {
        id: setSinkVolProc

        onExited: pollTimer.restart()
    }

    Process {
        id: setSourceVolProc

        onExited: pollTimer.restart()
    }

    Timer {
        id: pollTimer

        interval: 2000
        running: true
        repeat: true
        onTriggered: root.refresh()
    }
}
