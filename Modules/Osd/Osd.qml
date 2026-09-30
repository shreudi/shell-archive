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
// the DynamicIsland rest state) — this file renders its state and suppresses
// the windows in island mode, where the island shows OSD instead.
Item {
    id: root

    property var barRef: null
    property bool shouldShow: false
    property string osdIcon: "volume_up"
    property real osdValue: 0
    property bool osdMuted: false
    property bool shouldShowText: false
    property string textOsdIcon: ""
    property string textOsdText: ""
    readonly property bool isIslandMode: MatusConfig.bar.isIsland

    function showOsd(icon, value, muted) {
        if (root.isIslandMode)
            return;

        root.osdIcon = icon;
        root.osdValue = value;
        root.osdMuted = muted;
        root.shouldShow = true;
        if (!osdProgressLoader.active)
            osdProgressLoader.active = true;

        hideTimer.restart();
    }

    function showTextOsd(icon, text) {
        if (root.isIslandMode)
            return;

        root.textOsdIcon = icon;
        root.textOsdText = text;
        root.shouldShowText = true;
        if (!osdTextLoader.active)
            osdTextLoader.active = true;

        textHideTimer.restart();
    }

    // Auto-hide countdowns for each OSD kind
    Timer {
        id: hideTimer

        interval: 1500
        onTriggered: root.shouldShow = false
    }

    Timer {
        id: textHideTimer

        interval: 1500
        onTriggered: root.shouldShowText = false
    }

    // Model-fed rendering: MatusOsdModel is the single reactive watcher; in
    // island mode the DynamicIsland rest state renders its state instead, so
    // the windows here stay down.
    Connections {
        function onProgressActiveChanged() {
            if (MatusOsdModel.progressActive)
                root.showOsd(MatusOsdModel.progressIcon, MatusOsdModel.progressValue, MatusOsdModel.progressMuted);
        }

        function onTextActiveChanged() {
            if (MatusOsdModel.textActive)
                root.showTextOsd(MatusOsdModel.textIcon, MatusOsdModel.textText);
        }

        target: MatusOsdModel
    }

    // Volume/brightness GlobalShortcuts — volume binds are the PC fallback
    // (Super+up/down/m). XF86Audio binds are intentionally NOT registered in
    // Hyprland config to avoid double-stepping on laptops where wireplumber
    // also handles those keys. See binds-matus.conf and docs/system-integration.md 5.8.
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
            visible: root.shouldShow || osdBar.showProgress > 0

            OsdProgress {
                id: osdBar

                property bool ready: false
                property real showProgress: (ready && root.shouldShow) ? 1 : 0

                iconName: root.osdMuted ? "volume_off" : root.osdIcon
                value: root.osdMuted ? 0 : root.osdValue / 100
                label: root.osdMuted ? "Mute" : Math.round(root.osdValue) + "%"
                opacity: root.shouldShow ? 1 : showProgress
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
            visible: root.shouldShowText || textOsdInner.showProgress > 0

            OsdText {
                id: textOsdInner

                property bool ready: false
                property real showProgress: (ready && root.shouldShowText) ? 1 : 0

                iconName: root.textOsdIcon
                text: root.textOsdText
                opacity: root.shouldShowText ? 1 : showProgress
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
