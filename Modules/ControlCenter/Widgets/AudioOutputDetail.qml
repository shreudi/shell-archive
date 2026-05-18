import "../../../Services" as MatusServices
import QtQuick
import Quickshell.Services.Pipewire
import "../"
import qs.Core

AudioDeviceList {
    logTag: "AudOut"
    title: "Output Devices"
    deviceIcon: "volume_up"
    emptyIcon: "volume_off"
    emptyText: "No output devices found"
    defaultNode: Pipewire.defaultAudioSink
    filterNodes: function(nodes) {
        return nodes.filter((n) => n.audio !== null && n.isSink === true && !n.isStream);
    }
    setDefault: function(node) {
        MatusServices.MatusAudioService.setDefaultSink(node);
    }
}
