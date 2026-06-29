import qs.Core
import qs.Modules.ControlCenter
import qs.Modules.ControlCenter.Components
import qs.Services as MatusServices
import QtQuick
import Quickshell.Services.Pipewire

AudioDeviceList {
    logTag: "AudOut"
    title: "Output Devices"
    deviceIcon: "volume_up"
    emptyIcon: "volume_off"
    emptyText: "No output devices found"
    defaultNode: Pipewire.defaultAudioSink
    filterNodes: function(nodes) {
        return nodes.filter((n) => {
            return n.audio !== null && n.isSink === true && !n.isStream;
        });
    }
    setDefault: function(node) {
        MatusServices.MatusAudioService.setDefaultSink(node);
    }
}
