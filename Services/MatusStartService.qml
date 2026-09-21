pragma ComponentBehavior: Bound

import QtQuick
import qs.Services

// Start Services on boot
QtObject {
    readonly property var daemon: MatusDaemonService
    readonly property var matugen: MatusMatugenService
    readonly property var network: MatusNetworkService
    readonly property var bluetooth: MatusBluetoothService
    readonly property var mpris: MatusMprisService
    readonly property var battery: MatusBatteryService
    readonly property var powerProfile: MatusPowerProfileService
    readonly property var idle: MatusIdleService
    readonly property var nightLight: MatusNightLightService
    readonly property var display: MatusDisplayService
    readonly property var face: MatusFaceService
    readonly property var system: MatusSystemService
    readonly property var gpu: MatusGpuService
    readonly property var clipboard: MatusClipboardService
    readonly property var gamemode: MatusGamemodeService
    readonly property var wallpaper: MatusWallpaperService
    readonly property var recorder: MatusRecorderService
}
