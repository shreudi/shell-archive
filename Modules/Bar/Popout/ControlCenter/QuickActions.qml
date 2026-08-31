import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Modules.Bar.Popout.ControlCenter.Components

// Quick action grid: two rows of end4-style icon-only tiles (pill-to-square
// morph + FILL icon flip). Top row carries the frequent audio, keep-awake,
// notification and display toggles; the second row mic, power profile and
// the settings shortcut.
ColumnLayout {
    id: root

    // --- Public API ---
    // Mirrors the Hub's open state so the settings tile reads as a toggle.
    property bool settingsOpen: false

    // --- Signals ---
    signal settingsRequested

    // --- Functions ---
    // Step through the backend's available profiles with wraparound,
    // matching the PowerProfile popout's icon set.
    function cyclePowerProfile() {
        const profiles = MatusPowerProfileService.availableProfiles;
        const index = profiles.indexOf(MatusPowerProfileService.activeProfile);
        const next = profiles[(index + 1) % profiles.length];
        MatusLogger.log("CC", "power profile -> " + next);
        MatusPowerProfileService.setProfile(next);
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
            onClicked: MatusIdleService.toggle()
        }

        QuickActionButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            iconName: "do_not_disturb_on"
            offIconName: "notifications"
            active: MatusNotificationService.dndEnabled
            onClicked: MatusNotificationService.toggleDnd()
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
