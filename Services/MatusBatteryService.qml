pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.UPower

Item {
    id: root

    property var _device: UPower.displayDevice

    property bool isPresent: _device != null && _device.ready && _device.isLaptopBattery

    // Multiply the float by 100 before rounding to get a 0-100 integer
    property int percentage: _device && _device.ready ? Math.round(_device.percentage * 100) : 0

    property bool isCharging: _device ? _device.state === UPowerDeviceState.Charging : false
    property bool isFull: _device ? _device.state === UPowerDeviceState.FullyCharged : false

    property string status: {
        if (!_device || !_device.ready)
            return "Unknown";

        switch (_device.state) {
        case UPowerDeviceState.Charging:
            return "Charging";
        case UPowerDeviceState.Discharging:
            return "Discharging";
        case UPowerDeviceState.FullyCharged:
            return "Full";
        case UPowerDeviceState.PendingCharge:
            return "Pending Charge";
        case UPowerDeviceState.PendingDischarge:
            return "Pending Discharge";
        default:
            return "Unknown";
        }
    }

    readonly property var _batteryDevice: {
        var devList = UPower.devices.values;
        for (var i = 0; i < devList.length; ++i) {
            var dev = devList[i];
            if (dev.isLaptopBattery)
                return dev;
        }
        return null;
    }

    property bool healthSupported: _batteryDevice != null && _batteryDevice.healthSupported

    property int healthPercentage: {
        if (!_batteryDevice || !_batteryDevice.healthSupported)
            return 0;

        var h = _batteryDevice.healthPercentage;
        if (h === 0)
            return 0;

        // UPower may return 0-1 or 0-100 depending on the system
        if (h < 1)
            return Math.round(h * 100);

        return Math.round(h);
    }

    property string timeRemaining: {
        if (!_device || !_device.ready)
            return "--";

        if (isFull)
            return "Charged";

        var seconds = isCharging ? _device.timeToFull : _device.timeToEmpty;
        if (seconds <= 0)
            return "--";

        var totalMinutes = Math.round(seconds / 60);
        var h = Math.floor(totalMinutes / 60);
        var m = totalMinutes % 60;

        if (h <= 0)
            return m + "m";

        if (m <= 0)
            return h + "h";

        return h + "h " + m + "m";
    }
}