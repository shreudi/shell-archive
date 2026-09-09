import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Modules.Bar.Popout.ControlCenter.Components

// Quick action grid: two rows of icon-only tiles (pill-to-square
// morph + FILL icon flip).
ColumnLayout {
    id: root

    // --- Public API ---
    property bool settingsOpen: false

    // --- Signals ---
    signal settingsRequested
    signal snipRequested

    // --- Local Functions ---
    // Returns true when Game Mode owns the shell-state toggles, showing why.
    function lockedByGamemode(): bool {
        if (!MatusGamemodeService.active)
            return false;
        MatusOverlays.showTextOsd("sports_esports", "Locked by Game Mode");
        return true;
    }

    width: parent.width
    spacing: Theming.spacingSm

    // Top row of quick actions
    RowLayout {
        Layout.fillWidth: true
        spacing: Theming.spacingSm

        QuickActionButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            iconName: "settings"
            onClicked: root.settingsRequested()
            active: root.settingsOpen
        }

        QuickActionButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            iconName: "bedtime"
            active: MatusNightLightService.nightLightEnabled
            onClicked: MatusNightLightService.toggle()
        }

        QuickActionButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            iconName: "coffee"
            active: MatusIdleService.idleInhibited
            onClicked: {
                if (root.lockedByGamemode())
                    return;
                MatusIdleService.toggle();
            }
        }

        QuickActionButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            iconName: "notifications_paused"
            active: MatusNotificationService.dndEnabled
            onClicked: {
                if (root.lockedByGamemode())
                    return;
                MatusNotificationService.toggleDnd();
            }
        }
    }

    // Bottom row of quick actions
    RowLayout {
        Layout.fillWidth: true
        spacing: Theming.spacingSm

        QuickActionButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            iconName: "screenshot_region"
            onClicked: root.snipRequested()
        }

        QuickActionButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            iconName: "screen_record"
        }

        QuickActionButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            iconName: "volume_up"
            offIconName: "volume_off"
            active: MatusAudioService.hasOutput === true && MatusAudioService.outputMuted !== true && MatusAudioService.outputVolume !== 0
            enabled: MatusAudioService.hasOutput === true
            onClicked: MatusAudioService.toggleOutputMute()
        }

        QuickActionButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            iconName: "mic"
            offIconName: "mic_off"
            active: MatusAudioService.hasInput === true && MatusAudioService.inputMuted !== true
            enabled: MatusAudioService.hasInput === true
            onClicked: MatusAudioService.toggleInputMute()
        }
    }
}
