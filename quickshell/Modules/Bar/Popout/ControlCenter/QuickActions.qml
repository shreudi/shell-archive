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
    signal recordRequested

    width: parent.width
    spacing: Theming.spacingSm

    // Ref held while the CC content tree is alive (warm loader flushes it on inactivity).
    MatusServiceRef {
        service: MatusNightLightService
    }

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
            opacity: MatusGamemodeService.isLocked("keepawake") ? Theming.opacityDisabled : 1.0
            onClicked: {
                if (MatusGamemodeService.checkOsdLock("keepawake"))
                    return;
                MatusIdleService.toggle();
            }
        }

        QuickActionButton {
            Layout.fillWidth: true
            Layout.preferredWidth: 1
            iconName: "notifications_paused"
            active: MatusNotificationService.dndEnabled
            opacity: MatusGamemodeService.isLocked("dnd") ? Theming.opacityDisabled : 1.0
            onClicked: {
                if (MatusGamemodeService.checkOsdLock("dnd"))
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
            active: MatusRecorderService.isRecording
            onClicked: {
                if (MatusRecorderService.isRecording) {
                    MatusRecorderService.stopRecording();
                } else {
                    root.recordRequested();
                }
            }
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
