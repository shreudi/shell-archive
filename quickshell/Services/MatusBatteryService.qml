pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Services.UPower
import qs.Core

Item {
    id: root

    // --- Test Mode ---
    // Fake battery states so the UI can be tweaked on machines without one.
    enum TestMode {
        Off,
        Low,
        Normal,
        Charging
    }
    property int testMode: MatusBatteryService.TestMode.Charging

    // Fixture readings served while test mode is active; percentages chosen to
    // exercise specific UI branches (icon bars, error color, bolt overlay).
    readonly property bool testActive: testMode !== MatusBatteryService.TestMode.Off
    readonly property bool testCharging: testMode === MatusBatteryService.TestMode.Charging
    readonly property int testPercentage: testMode === MatusBatteryService.TestMode.Low ? 15 : testMode === MatusBatteryService.TestMode.Normal ? 85 : 50
    readonly property int testHealth: testMode === MatusBatteryService.TestMode.Low ? 82 : 92
    readonly property string testStatus: testCharging ? "Charging" : "Discharging"
    readonly property string testTime: testMode === MatusBatteryService.TestMode.Low ? "18m" : testCharging ? "32m" : "3h 46m"

    property var _device: UPower.displayDevice

    property bool isPresent: testActive || (_device != null && _device.ready && _device.isLaptopBattery)

    // Multiply the float by 100 before rounding to get a 0-100 integer
    property int percentage: {
        if (testActive)
            return testPercentage;

        return _device && _device.ready ? Math.round(_device.percentage * 100) : 0;
    }

    // Reported model string of the laptop battery, with a generic fallback
    property string modelName: {
        if (testActive)
            return "Matushell Test Cell";
        var model = _device ? _device.model : "";
        return model !== "" ? model : "System Battery";
    }

    property bool isCharging: testActive ? testCharging : (_device ? _device.state === UPowerDeviceState.Charging : false)

    // Never fake "full" — no test mode targets that state today.
    property bool isFull: testActive ? false : (_device ? _device.state === UPowerDeviceState.FullyCharged : false)

    property string status: {
        if (testActive)
            return testStatus;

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

    property bool healthSupported: testActive || (_batteryDevice != null && _batteryDevice.healthSupported)

    property int healthPercentage: {
        if (testActive)
            return testHealth;

        if (!_batteryDevice || !_batteryDevice.healthSupported)
            return 0;

        var h = _batteryDevice.healthPercentage;
        if (h === 0)
            return 0;

        return Math.round(h);
    }

    property string timeRemaining: {
        if (testActive)
            return testTime;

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

    // Startup warning so a test mode left on is obvious
    Component.onCompleted: {
        if (testActive)
            MatusLogger.warn("Bat", "Test mode active — battery data is fake");
    }
}
