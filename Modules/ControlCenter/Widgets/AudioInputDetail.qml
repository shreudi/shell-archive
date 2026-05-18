import "../../../Services" as MatusServices
import QtQuick
import Quickshell.Services.Pipewire
import "../"
import qs.Core

AudioDeviceList {
    logTag: "AudIn"
    title: "Input Devices"
    deviceIcon: "mic"
    emptyIcon: "mic_off"
    emptyText: "No input devices found"
    defaultNode: Pipewire.defaultAudioSource
    filterNodes: function(nodes) {
        return nodes.filter((n) => n.audio !== null && !n.isSink && !n.isStream);
    }
    setDefault: function(node) {
        MatusServices.MatusAudioService.setDefaultSource(node);
    }
}
