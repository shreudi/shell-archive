pragma ComponentBehavior: Bound

import "QuickToggleCatalog.js" as QuickToggleCatalog
import QtQuick
import qs.Core
import qs.Services

// QuickToggle State Adapter: deep module mapping raw system service signals
// and properties into a unified, normalized TileState contract.
// Hides all service-specific quirks (e.g. rfkill soft-block echoes, muting renames).
Item {
    id: root

    // --- Inputs across the Seam ---
    property string toggleType: ""
    property var connectedBluetoothDev: null

    // --- Normalized State Properties ---
    readonly property string name: {
        switch (root.toggleType) {
        case "audio":
            return MatusAudioService.outputMuted ? "Output Mute" : "Output On"
        case "mic":
            return MatusAudioService.inputMuted ? "Mic Mute" : "Mic On"
        default:
            return QuickToggleCatalog.displayName(root.toggleType)
        }
    }

    readonly property string statusText: {
        switch (root.toggleType) {
        case "network":
            return MatusNetworkService.ethernetConnected ? "Ethernet" : (MatusNetworkService.wifiConnected ? (MatusNetworkService.currentWifiSSID || "Connected") : "Disconnected")
        case "bluetooth":
            return MatusBluetoothService.connected ? "Connected" : (MatusBluetoothService.btEnabled ? "On" : "Off")
        case "nightLight":
            return MatusNightLightService.nightLightEnabled ? "On" : "Off"
        case "idleInhibitor":
            return MatusIdleService.idleInhibited ? "Active" : "Off"
        case "dnd":
            return MatusNotificationService.dndEnabled ? "On" : "Off"
        case "gameMode":
            return MatusGamemodeService.active ? "Active" : "Off"
        case "powerProfile":
            const prof = MatusPowerProfileService.activeProfile || "balanced"
            return prof.charAt(0).toUpperCase() + prof.slice(1).replace("-", " ")
        case "screenRecord":
            return MatusRecorderService.isRecording ? (MatusRecorderService.formattedElapsed || "Recording") : "Ready"
        case "audio":
            return MatusAudioService.outputMuted ? "Muted" : (MatusAudioService.outputVolume + "%")
        case "mic":
            return MatusAudioService.inputMuted ? "Muted" : (MatusAudioService.inputVolume + "%")
        default:
            return ""
        }
    }

    readonly property string icon: {
        const fallback = QuickToggleCatalog.defaultIcon(root.toggleType)
        if (fallback !== "")
            return fallback
        switch (root.toggleType) {
        case "network":
            return MatusNetworkService.signalIcon || "wifi"
        case "bluetooth":
            return MatusBluetoothService.statusIcon || "bluetooth"
        case "powerProfile":
            switch (MatusPowerProfileService.activeProfile) {
            case "performance":
                return "rocket_launch"
            case "power-saver":
                return "energy_savings_leaf"
            default:
                return "airwave"
            }
        case "audio":
            const outVol = MatusAudioService.outputVolume || 0
            return (MatusAudioService.outputMuted || outVol === 0) ? "volume_off" : (outVol < 50 ? "volume_down" : "volume_up")
        case "mic":
            return (MatusAudioService.inputMuted || MatusAudioService.inputVolume === 0) ? "mic_off" : "mic"
        default:
            return "tune"
        }
    }

    readonly property bool toggled: {
        switch (root.toggleType) {
        case "network":
            return Boolean(MatusNetworkService.wifiEnabled || MatusNetworkService.ethernetConnected)
        case "bluetooth":
            return Boolean(MatusBluetoothService.btEnabled)
        case "nightLight":
            return Boolean(MatusNightLightService.nightLightEnabled)
        case "idleInhibitor":
            return Boolean(MatusIdleService.idleInhibited)
        case "dnd":
            return Boolean(MatusNotificationService.dndEnabled)
        case "gameMode":
            return Boolean(MatusGamemodeService.active)
        case "powerProfile":
            return true
        case "screenRecord":
            return Boolean(MatusRecorderService.isRecording)
        case "audio":
            return Boolean(!MatusAudioService.outputMuted && MatusAudioService.outputVolume > 0)
        case "mic":
            return Boolean(!MatusAudioService.inputMuted && MatusAudioService.inputVolume > 0)
        default:
            return false
        }
    }

    readonly property bool available: true

    readonly property string heroValue: {
        switch (root.toggleType) {
        case "audio":
            return String(MatusAudioService.outputVolume)
        case "mic":
            return String(MatusAudioService.inputVolume)
        case "network":
            if (MatusNetworkService.ethernetConnected)
                return "LAN"
            return MatusNetworkService.wifiConnected ? String(MatusNetworkService.wifiSignalStrength) : ""
        case "bluetooth":
            return (root.connectedBluetoothDev && root.connectedBluetoothDev.batteryAvailable) ? String(Math.round(root.connectedBluetoothDev.battery <= 1 ? root.connectedBluetoothDev.battery * 100 : root.connectedBluetoothDev.battery)) : ""
        default:
            return ""
        }
    }

    readonly property string heroUnit: {
        if (root.heroValue === "" || root.heroLevel < 0)
            return ""
        return "%"
    }

    readonly property real heroLevel: {
        switch (root.toggleType) {
        case "audio":
            return MatusAudioService.outputVolume / 100
        case "mic":
            return MatusAudioService.inputVolume / 100
        case "network":
            if (MatusNetworkService.ethernetConnected || !MatusNetworkService.wifiConnected)
                return -1
            return MatusNetworkService.wifiSignalStrength / 100
        case "bluetooth":
            return (root.connectedBluetoothDev && root.connectedBluetoothDev.batteryAvailable) ? Math.min(1, root.connectedBluetoothDev.battery <= 1 ? root.connectedBluetoothDev.battery : root.connectedBluetoothDev.battery / 100) : -1
        default:
            return -1
        }
    }

    readonly property string endpointType: QuickToggleCatalog.endpointType(root.toggleType)
    readonly property bool centerExpandedIcon: QuickToggleCatalog.centerExpandedIcon(root.toggleType)
    readonly property bool hasMenu: QuickToggleCatalog.hasMenu(root.toggleType)
    readonly property string menuDialog: QuickToggleCatalog.menuDialog(root.toggleType)

    // Telemetry fields for MetricFace
    readonly property bool connecting: {
        if (root.toggleType === "network")
            return MatusNetworkService.isConnecting
        if (root.toggleType === "bluetooth")
            return MatusBluetoothService.discovering
        return false
    }

    readonly property string caption: {
        if (root.toggleType === "network") {
            if (MatusNetworkService.ethernetConnected)
                return "Ethernet"
            if (root.connecting)
                return "Connecting"
            if (!MatusNetworkService.wifiEnabled)
                return "Wi-Fi off"
            if (!MatusNetworkService.wifiConnected)
                return "Disconnected"
            return "Wi-Fi"
        }
        if (root.toggleType === "bluetooth") {
            if (MatusBluetoothService.connected)
                return "Bluetooth · Connected"
            if (root.connecting)
                return "Bluetooth · Searching..."
            if (MatusBluetoothService.btEnabled)
                return "Bluetooth · No devices"
            return "Bluetooth off"
        }
        if (root.toggleType === "mic") {
            return MatusAudioService.inputMuted ? "Audio input · Muted" : "Audio input"
        }
        if (root.toggleType === "audio") {
            return MatusAudioService.outputMuted ? "Audio output · Muted" : "Audio output"
        }
        return root.name
    }

    readonly property string title: {
        if (root.toggleType === "network") {
            if (MatusNetworkService.ethernetConnected)
                return MatusNetworkService.ethernetName || "Ethernet"
            return MatusNetworkService.currentWifiSSID || "Wi-Fi"
        }
        if (root.toggleType === "bluetooth") {
            return root.connectedBluetoothDev !== null ? (root.connectedBluetoothDev.name || "Bluetooth") : (MatusBluetoothService.btEnabled ? "No devices" : "Bluetooth")
        }
        if (root.toggleType === "mic") {
            return MatusAudioService.defaultSourceDescription || "Input"
        }
        if (root.toggleType === "audio") {
            return MatusAudioService.defaultSinkDescription || "Output"
        }
        return root.statusText
    }

    readonly property bool isInput: root.toggleType === "mic"
    readonly property color accentColor: isInput ? Theming.tertiary : Theming.primary
    readonly property color accentContainerColor: isInput ? Theming.tertiaryContainer : Theming.primaryContainer
    readonly property color onAccentContainerColor: isInput ? Theming.tertiaryContainerOn : Theming.primaryContainerOn

    readonly property string shapeRest: {
        if (!root.toggled && root.toggleType !== "audio" && root.toggleType !== "mic")
            return "Circle"
        if (root.toggleType === "network" || root.toggleType === "bluetooth")
            return root.toggled ? "Cookie9Sided" : (root.connecting ? "SoftBurst" : "Circle")
        if (root.toggleType === "mic")
            return (!MatusAudioService.inputMuted && MatusAudioService.inputVolume > 0) ? "Clover4Leaf" : "Circle"
        if (root.toggleType === "audio")
            return (!MatusAudioService.outputMuted && MatusAudioService.outputVolume > 0) ? "Cookie9Sided" : "Circle"
        return root.toggled ? "Cookie9Sided" : "Circle"
    }

    readonly property string shapeHover: {
        if (!root.toggled && !root.connecting && root.toggleType !== "audio" && root.toggleType !== "mic")
            return "Circle"
        if (root.connecting)
            return "Sunny"
        if (root.toggleType === "mic")
            return "Sunny"
        return "Cookie12Sided"
    }

    // Consolidated TileState snapshot contract
    readonly property var state: ({
            "id": root.toggleType,
            "name": root.name,
            "statusText": root.statusText,
            "icon": root.icon,
            "toggled": root.toggled,
            "available": root.available,
            "hasMenu": root.hasMenu,
            "heroValue": root.heroValue,
            "heroUnit": root.heroUnit,
            "heroLevel": root.heroLevel,
            "endpointType": root.endpointType,
            "centerExpandedIcon": root.centerExpandedIcon,
            "connecting": root.connecting,
            "caption": root.caption,
            "title": root.title,
            "shapeRest": root.shapeRest,
            "shapeHover": root.shapeHover,
            "accentColor": root.accentColor,
            "accentContainerColor": root.accentContainerColor,
            "onAccentContainerColor": root.onAccentContainerColor
        })
}
