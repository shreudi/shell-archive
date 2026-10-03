pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Hyprland
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Overlays
import qs.Modules.Osd.Components

// Standalone OSD window host: progress (volume/brightness/battery) and text
// OSD surfaces anchored to the top bar, plus the volume/brightness
// GlobalShortcuts. Reactive OSD detection lives in MatusOsdModel (shared with
// the DynamicIsland rest state) — this file renders its state. The windows are
// suppressed when the island's OSD add-on owns display (island bar mode +
// bar.island.osd); disabling the add-on falls back to this standalone surface.
Item {
    id: root

    property var barRef: null
    readonly property bool isIslandMode: MatusConfig.bar.mode === "island" && MatusConfig.bar.island.osd
    readonly property bool showProgressOsd: !isIslandMode && MatusOsdModel.progressActive
    readonly property bool showTextOsd: !isIslandMode && MatusOsdModel.textActive

    onShowProgressOsdChanged: {
        if (showProgressOsd && !osdProgressLoader.active)
            osdProgressLoader.active = true;
    }

    onShowTextOsdChanged: {
        if (showTextOsd && !osdTextLoader.active)
            osdTextLoader.active = true;
    }

    // Volume/brightness GlobalShortcuts — volume binds are the PC fallback
    // (Super+up/down/m). XF86Audio binds are intentionally NOT registered in
    // Hyprland config to avoid double-stepping on laptops where wireplumber
    // also handles those keys. See binds-matus.conf and .agents/docs/system-integration.md 5.8.
    GlobalShortcut {
        appid: "matushell"
        name: "volumeUp"
        description: "Volume up"
        onPressed: {
            const newVol = Math.max(0, Math.min(100, MatusAudioService.outputVolume + 5));
            MatusAudioService.setOutputVolume(newVol);
            MatusLogger.log("OSD", "Volume up: " + newVol);
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "volumeDown"
        description: "Volume down"
        onPressed: {
            const newVol = Math.max(0, Math.min(100, MatusAudioService.outputVolume - 5));
            MatusAudioService.setOutputVolume(newVol);
            MatusLogger.log("OSD", "Volume down: " + newVol);
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "volumeMute"
        description: "Toggle mute"
        onPressed: {
            MatusAudioService.toggleOutputMute();
            MatusLogger.log("OSD", "Mute toggled: " + MatusAudioService.outputMuted);
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "brightnessUp"
        description: "Brightness up"
        onPressed: {
            const newBri = Math.max(1, Math.min(100, MatusDisplayService.brightness + 5));
            MatusDisplayService.setBrightness(newBri);
            MatusLogger.log("OSD", "Brightness up: " + newBri);
        }
    }

    GlobalShortcut {
        appid: "matushell"
        name: "brightnessDown"
        description: "Brightness down"
        onPressed: {
            const newBri = Math.max(1, Math.min(100, MatusDisplayService.brightness - 5));
            MatusDisplayService.setBrightness(newBri);
            MatusLogger.log("OSD", "Brightness down: " + newBri);
        }
    }

    // Progress OSD window (volume, brightness, battery)
    // Destroyable loader, destroyed on closeFinished
    MatusDestroyableLoader {
        id: osdProgressLoader

        active: false
        visible: active
        initInterval: 0

        sourceComponent: OsdPanelWindow {
            barRef: root.barRef
            implicitWidth: osdBar.implicitWidth
            implicitHeight: osdBar.implicitHeight + Theming.spacingMd
            visible: root.showProgressOsd || osdBar.showProgress > 0

            OsdProgress {
                id: osdBar

                property bool ready: false
                property real showProgress: (ready && root.showProgressOsd) ? 1 : 0

                iconName: MatusOsdModel.progressIcon
                value: MatusOsdModel.progressMuted ? 0 : MatusOsdModel.progressValue / 100
                label: MatusOsdModel.progressMuted ? "Mute" : Math.round(MatusOsdModel.progressValue) + "%"
                opacity: root.showProgressOsd ? 1 : showProgress
                transformOrigin: Item.Top
                scale: showProgress * 0.08 + 0.92
                y: Theming.spacingMd + (1 - showProgress) * -Theming.spacingMd
                layer.enabled: showProgress > 0 && showProgress < 1
                layer.smooth: true
                Component.onCompleted: ready = true

                Behavior on showProgress {
                    MatusAnim {
                        type: MatusAnim.StandardSmall
                    }
                }
            }
        }
    }

    // Text OSD window (network, bluetooth, keyboard, low battery)
    // Destroyable loader, destroyed on closeFinished
    MatusDestroyableLoader {
        id: osdTextLoader

        active: false
        visible: active
        initInterval: 0

        sourceComponent: OsdPanelWindow {
            barRef: root.barRef
            implicitWidth: textOsdInner.implicitWidth
            implicitHeight: textOsdInner.implicitHeight + Theming.spacingMd
            visible: root.showTextOsd || textOsdInner.showProgress > 0

            OsdText {
                id: textOsdInner

                property bool ready: false
                property real showProgress: (ready && root.showTextOsd) ? 1 : 0

                iconName: MatusOsdModel.textIcon
                text: MatusOsdModel.textText
                opacity: root.showTextOsd ? 1 : showProgress
                transformOrigin: Item.Top
                scale: showProgress * 0.08 + 0.92
                y: Theming.spacingMd + (1 - showProgress) * -Theming.spacingMd
                layer.enabled: showProgress > 0 && showProgress < 1
                layer.smooth: true
                Component.onCompleted: ready = true

                Behavior on showProgress {
                    MatusAnim {
                        type: MatusAnim.StandardSmall
                    }
                }
            }
        }
    }
}
