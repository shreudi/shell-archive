import qs.Core
import qs.Modules.ControlCenter
import qs.Modules.ControlCenter.Components
import qs.Services as MatusServices
import QtQuick
import Quickshell.Services.Pipewire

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
