import "../../../Services" as MatusServices
import "../"
import QtQuick
import Quickshell.Services.Pipewire
import qs.Core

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
