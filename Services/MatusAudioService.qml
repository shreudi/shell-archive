pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.Pipewire

QtObject {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource

    readonly property bool hasOutput: sink !== null && sink.audio !== null
    readonly property bool hasInput: source !== null && source.audio !== null

    readonly property int outputVolume: hasOutput ? Math.round(sink.audio.volume * 100) : 0
    readonly property bool outputMuted: hasOutput ? sink.audio.muted : true

    readonly property int inputVolume: hasInput ? Math.round(source.audio.volume * 100) : 0
    readonly property bool inputMuted: hasInput ? source.audio.muted : true

    function setOutputVolume(percent) {
        if (!hasOutput)
            return;
        const clamped = Math.max(0, Math.min(100, percent));
        sink.audio.volume = clamped / 100;
        if (clamped > 0 && sink.audio.muted)
            sink.audio.muted = false;
    }

    function toggleOutputMute() {
        if (!hasOutput)
            return;
        sink.audio.muted = !sink.audio.muted;
    }

    function setInputVolume(percent) {
        if (!hasInput)
            return;
        const clamped = Math.max(0, Math.min(100, percent));
        source.audio.volume = clamped / 100;
        if (clamped > 0 && source.audio.muted)
            source.audio.muted = false;
    }

    function toggleInputMute() {
        if (!hasInput)
            return;
        source.audio.muted = !source.audio.muted;
    }
}
