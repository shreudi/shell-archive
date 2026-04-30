pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.Common
import qs.Services

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property int volumePercent: Math.round(volume * 100)
    readonly property bool isMuted: sink?.audio?.muted ?? false

    readonly property real sourceVolume: source?.audio?.volume ?? 0
    readonly property int sourceVolumePercent: Math.round(sourceVolume * 100)
    readonly property bool sourceMuted: source?.audio?.muted ?? false

    readonly property bool ready: Pipewire.ready

    PwObjectTracker {
        objects: [sink, source].filter(n => n !== null)
    }

    readonly property var availableSinks: {
        if (!Pipewire.nodes) return []
        const hidden = SessionData.hiddenOutputDeviceNames || []
        return Pipewire.nodes.values.filter(node =>
            node.audio && node.isSink && !node.isStream && !hidden.includes(node.name)
        )
    }

    readonly property var availableSources: {
        if (!Pipewire.nodes) return []
        return Pipewire.nodes.values.filter(node =>
            node.audio && !node.isSink && !node.isStream
        )
    }

    signal audioOutputCycled(string deviceName)

    function setVolume(percent) {
        if (!sink?.audio) return
        const maxVol = (SessionData.deviceMaxVolumes[sink.name] ?? 100) / 100
        sink.audio.volume = Math.min(Math.max(percent, 0) / 100, maxVol)
    }

    function incrementVolume(delta) {
        setVolume(volumePercent + delta)
    }

    function toggleMute() {
        if (!sink?.audio) return
        sink.audio.muted = !sink.audio.muted
    }

    function setSourceVolume(percent) {
        if (!source?.audio) return
        source.audio.volume = Math.max(percent, 0) / 100
    }

    function toggleSourceMute() {
        if (!source?.audio) return
        source.audio.muted = !source.audio.muted
    }

    function cycleAudioOutput() {
        if (availableSinks.length < 2) return
        const currentName = sink?.name ?? ""
        const currentIndex = availableSinks.findIndex(s => s.name === currentName)
        const nextIndex = (currentIndex + 1) % availableSinks.length
        const nextSink = availableSinks[nextIndex]
        Pipewire.preferredDefaultAudioSink = nextSink
        audioOutputCycled(nextSink.name || "")
    }

    function getSinkDisplayName(node) {
        if (!node) return "Unknown"
        return node.description || node.name || "Unknown"
    }

    function sinkIcon(node) {
        if (!node) return "volume_up"
        if (node.audio?.muted) return "volume_off"
        const vol = node.audio?.volume ?? 0
        if (vol <= 0) return "volume_mute"
        if (vol < 0.5) return "volume_down"
        return "volume_up"
    }
}
