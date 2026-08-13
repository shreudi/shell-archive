//@ pragma Env QT_SCALE_FACTOR=1
//@ pragma DefaultEnv QSG_RENDER_LOOP=threaded
//@ pragma NativeTextRendering
//@ pragma DropExpensiveFonts
//@ pragma DefaultEnv QS_NO_RELOAD_POPUP=1
//@ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

import Quickshell
import qs.Core
import qs.Services
import qs.Modules.BackgroundWidgets
import qs.Modules.Lockscreen
import qs.Modules.Osd
import qs.Modules.Polkit
import qs.Modules.ScreenCorners
import qs.Modules.UnifiedShell
import qs.Modules.Wallpaper

ShellRoot {
    // --- Boot Anchors ---
    // Services are booted on boot
    property var bootNetwork: MatusNetworkService
    property var bootBluetooth: MatusBluetoothService
    property var bootMpris: MatusMprisService
    property var bootBattery: MatusBatteryService
    property var bootPowerProfile: MatusPowerProfileService
    property var bootIdle: MatusIdleService
    property var bootNightLight: MatusNightLightService

    Wallpaper {}

    BackgroundWidgets {}

    UnifiedShell {
        id: unifiedShell
    }

    ReservationWindows {}

    ScreenCorners {}

    Osd {
        id: osdModule

        barWindowRef: MatusOverlays.barContent
    }

    Lockscreen {}

    PolkitDialog {
        id: polkitDialog
    }
}
