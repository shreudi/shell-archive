pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.Core
import qs.Services

// IPC handler for Night Light mode (target: "nightlight").
// Controls the hyprsunset blue-light filter via the Go daemon.
IpcHandler {
    id: root

    function _unavailableError(): string {
        return MatusNightLightService.available ? "" : "error: night light unavailable (hyprsunset not available)"
    }

    function disable(): string {
        var err = MatusGamemodeService.checkIpcLock("nightlight", "Night Light")
        if (err !== "")
            return err
        err = _unavailableError()
        if (err !== "")
            return err
        MatusConfig.services.nightLight.enabled = false
        MatusNightLightService.nightLightEnabled = false
        MatusNightLightService.scheduleOverride = false
        MatusNightLightService.applySettings()
        MatusLogger.log("Ipc", "Night Light disabled via IPC")
        return "disabled"
    }

    function enable(): string {
        var err = MatusGamemodeService.checkIpcLock("nightlight", "Night Light")
        if (err !== "")
            return err
        err = _unavailableError()
        if (err !== "")
            return err
        MatusConfig.services.nightLight.enabled = true
        MatusNightLightService.nightLightEnabled = true
        MatusNightLightService.scheduleOverride = false
        MatusNightLightService.applySettings()
        MatusLogger.log("Ipc", "Night Light enabled via IPC")
        return "enabled"
    }

    function toggle(): string {
        var err = MatusGamemodeService.checkIpcLock("nightlight", "Night Light")
        if (err !== "")
            return err
        err = _unavailableError()
        if (err !== "")
            return err
        MatusNightLightService.toggle()
        MatusLogger.log("Ipc", "Night Light toggled to " + MatusNightLightService.nightLightEnabled + " via IPC")
        return status()
    }

    function setEnabled(enabled: bool): string {
        return enabled ? enable() : disable()
    }

    function status(): string {
        var err = _unavailableError()
        if (err !== "")
            return err
        return "enabled=" + MatusNightLightService.nightLightEnabled + " temp=" + MatusNightLightService.currentTemp + " mode=" + MatusNightLightService.currentMode
    }

    target: "nightlight"
}
