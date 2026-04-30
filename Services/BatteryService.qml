pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.Common

Singleton {
    id: root

    readonly property var batteries: UPower.devices.values.filter(dev => dev.isLaptopBattery)

    readonly property bool usePreferred: SettingsData.preferredBattery && SettingsData.preferredBattery.length > 0

    readonly property var device: {
        if (usePreferred) {
            const preferred = batteries.find(dev =>
                dev.nativePath.toLowerCase().includes(SettingsData.preferredBattery.toLowerCase())
            )
            if (preferred) return preferred
        }
        return batteries[0] || null
    }

    readonly property bool batteryAvailable: batteries.length > 0

    readonly property real scale: 100 / SettingsData.batteryChargeLimit

    readonly property int batteryLevel: {
        if (!batteryAvailable) return 0
        const validBatteries = batteries.filter(b => b.ready && b.percentage >= 0)
        if (validBatteries.length === 0) return 0
        const avg = validBatteries.reduce((sum, b) => sum + b.percentage, 0) / validBatteries.length
        return Math.round(avg * 100 * scale)
    }

    readonly property bool isCharging: batteryAvailable && batteries.some(b => b.state === UPowerDeviceState.Charging)
    readonly property bool isPluggedIn: !UPower.onBattery
    readonly property bool isLowBattery: batteryAvailable && batteryLevel <= 20

    readonly property real changeRate: {
        if (!batteryAvailable) return 0
        if (usePreferred && device?.ready) return device.changeRate
        return batteries.reduce((sum, b) => sum + b.changeRate, 0)
    }

    readonly property string batteryHealth: {
        if (!batteryAvailable) return "N/A"
        if (usePreferred && device?.ready && device.healthSupported)
            return Math.round(device.healthPercentage) + "%"
        const valid = batteries.filter(b => b.healthSupported && b.healthPercentage > 0)
        if (valid.length === 0) return "N/A"
        const avg = valid.reduce((sum, b) => sum + b.healthPercentage, 0) / valid.length
        return Math.round(avg) + "%"
    }

    readonly property string batteryStatus: {
        if (!batteryAvailable) return "No Battery"
        if (isCharging && !batteries.some(b => b.changeRate > 0)) return "Plugged In"
        const states = batteries.map(b => b.state)
        if (states.every(s => s === states[0])) return _translateState(states[0])
        return isCharging ? "Charging" : (isPluggedIn ? "Plugged In" : "Discharging")
    }

    function _translateState(state) {
        switch (state) {
        case UPowerDeviceState.Charging: return "Charging"
        case UPowerDeviceState.Discharging: return "Discharging"
        case UPowerDeviceState.Empty: return "Empty"
        case UPowerDeviceState.FullyCharged: return "Fully Charged"
        case UPowerDeviceState.PendingCharge: return "Pending Charge"
        case UPowerDeviceState.PendingDischarge: return "Pending Discharge"
        default: return "Unknown"
        }
    }

    function formatTimeRemaining() {
        if (!batteryAvailable || changeRate === 0) return "Unknown"
        const energy = batteries.reduce((sum, b) => sum + b.energy, 0)
        const capacity = batteries.reduce((sum, b) => sum + b.energyCapacity, 0)
        const totalTime = isCharging
            ? (capacity - energy) / changeRate
            : energy / changeRate
        const seconds = Math.abs(totalTime * 3600)
        if (!seconds || seconds <= 0 || seconds > 86400) return "Unknown"
        const hours = Math.floor(seconds / 3600)
        const minutes = Math.floor((seconds % 3600) / 60)
        return hours > 0 ? hours + "h " + minutes + "m" : minutes + "m"
    }

    function getBatteryIcon() {
        if (!batteryAvailable) return "power"
        if (isCharging || isPluggedIn) {
            if (batteryLevel >= 90) return "battery_charging_full"
            if (batteryLevel >= 80) return "battery_charging_90"
            if (batteryLevel >= 60) return "battery_charging_80"
            if (batteryLevel >= 50) return "battery_charging_60"
            if (batteryLevel >= 30) return "battery_charging_50"
            if (batteryLevel >= 20) return "battery_charging_30"
            return "battery_charging_20"
        }
        if (batteryLevel >= 95) return "battery_full"
        if (batteryLevel >= 85) return "battery_6_bar"
        if (batteryLevel >= 70) return "battery_5_bar"
        if (batteryLevel >= 55) return "battery_4_bar"
        if (batteryLevel >= 40) return "battery_3_bar"
        if (batteryLevel >= 25) return "battery_2_bar"
        return "battery_1_bar"
    }
}
