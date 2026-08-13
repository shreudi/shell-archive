pragma ComponentBehavior: Bound

import QtQuick
import qs.Services

// Start Services on boot
Item {
    Component.onCompleted: {
        MatusNetworkService;
        MatusBluetoothService;
        MatusMprisService;
        MatusBatteryService;
        MatusPowerProfileService;
        MatusIdleService;
        MatusNightLightService;
    }
}
