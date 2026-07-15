import QtQuick
import Quickshell.Services.Pipewire
import qs.Services as MatusServices
import qs.Modules.ControlCenter.Components

// Wraps AudioDeviceList to display input (microphone) devices
AudioDeviceList {
    logTag: "AudIn"
    title: "Input Devices"
    deviceIcon: "mic"
    emptyIcon: "mic_off"
    emptyText: "No input devices found"
    defaultNode: Pipewire.defaultAudioSource
    filterNodes: function(nodes) {
        return nodes.filter((n) => {
            return n.audio !== null && !n.isSink && !n.isStream;
        });
    }
    setDefault: function(node) {
        MatusServices.MatusAudioService.setDefaultSource(node);
    }
}
